import uuid

from flask import current_app
from sqlalchemy.exc import IntegrityError

from app.modules.configuracion.models.modulos import IamModulos
from app.modules.configuracion.models.permisos import IamPermisos
from app.modules.configuracion.repositories import modules as repositories


class ModuloDuplicado(Exception):
    """Ya existe un módulo con ese nombre."""

class ModuloNoEncontrado(Exception):
    """No existe un módulo con ese identificador."""    

def _opcional(valor):
    """Normaliza campos opcionales antes de persistirlos."""
    return valor.strip() or None if valor else None

def listar_modulos_paginado(requested_page, records_per_page, search_text=""):
    """Obtiene una página de módulos filtrada por nombre o estado."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )

def _blueprint_name(modulo):
    """Relaciona el registro de BD con un Blueprint actualmente registrado."""
    if modulo.nombre == "*":
        return "*"
    endpoint = modulo.endpoint or ""
    if "." in endpoint:
        blueprint = endpoint.rsplit(".", 1)[0]
        if blueprint.startswith("configuracion."):
            blueprint = blueprint.split(".", 1)[1]
        if _flask_blueprint_name(blueprint):
            return blueprint
    if _flask_blueprint_name(modulo.nombre):
        return modulo.nombre
    return None


def _flask_blueprint_name(blueprint):
    """Obtiene el nombre real del blueprint, incluyendo el anidado de configuración."""
    if blueprint in current_app.blueprints:
        return blueprint
    nested_name = f"configuracion.{blueprint}"
    if nested_name in current_app.blueprints:
        return nested_name
    return None

def _acciones_registradas(blueprint):
    """Devuelve los endpoints del Blueprint, excluyendo el endpoint static."""
    flask_blueprint = _flask_blueprint_name(blueprint) or blueprint
    prefix = f"{flask_blueprint}."
    return sorted(
        {
            rule.endpoint[len(prefix):]
            for rule in current_app.url_map.iter_rules()
            if rule.endpoint.startswith(prefix)
            and rule.endpoint[len(prefix):] != "static"
        }
    )

def _accion_inicial(acciones):
    """Elige una acción de listado para enlazar el módulo recién detectado."""
    return next(
        (accion for accion in acciones if accion.startswith("list_")),
        acciones[0] if acciones else "",
    )

# prefijo del endpoint -> acción genérica global
# ALIAS_ACCIONES = {
#     # crear
#     "create": "create", "crear": "create", "nuevo": "create",
#     "insertar": "create", "agregar": "create", "add": "create",
#     # editar
#     "edit": "edit", "editar": "edit", "update": "edit", "actualizar": "edit",
#     # listar
#     "list": "list", "lista": "list", "listar": "list", "index": "list",
#     # eliminar
#     "delete": "delete", "eliminar": "delete", "borrar": "delete",
#     # ver
#     "view": "view", "ver": "view", "detalle": "view", "show": "view",
# }

# def _accion_generica(action):
#     """create_pais -> create | editar_valor -> edit | lista_valores -> list."""
#     prefijo = action.split("_", 1)[0]
#     return ALIAS_ACCIONES.get(prefijo, action)

# def _acciones_globales():
#     """Reúne acciones de negocio genéricas asignables desde el módulo global."""
#     excluded = {
#         "*", "static", "home", "inicio", "auth", "panel",
#         "roles", "modulos", "asignacion_roles",
#     }
#     actions = set()
#     for rule in current_app.url_map.iter_rules():
#         if "." not in rule.endpoint:
#             continue
#         blueprint, action = rule.endpoint.split(".", 1)
#         if blueprint not in excluded and action != "static":
#             actions.add(_accion_generica(action))   # <-- aquí el cambio
#     return actions


def _asegurar_modulo_global(usuario_id):
    """Busca o crea el módulo especial '*' y registra quién lo modificó."""
    actor = uuid.UUID(str(usuario_id))
    modulo = repositories.get_by_nombre("*")
    if modulo:
        if modulo.endpoint != "*" or not modulo.activo:
            modulo.endpoint = "*"
            modulo.activo = True
            modulo.updated_user = actor
        return modulo

    modulo = IamModulos(
        nombre="*",
        descripcion="Permisos globales",
        icono="public",
        endpoint="*",
        activo=True,
        created_user=actor,
        updated_user=actor,
    )
    repositories.agregar(modulo)
    return modulo

def sincronizar_modulos(usuario_id):
    """Alinea módulos y permisos de BD con los Blueprints instalados en Flask."""
    actor = uuid.UUID(str(usuario_id))
    excluded = {
        "*",
        "static",
        "home",
        "inicio",
        "auth",
        "panel",
        "asignacion_roles",
    }
    modules_by_blueprint = {}
    for modulo in repositories.listar():
        blueprint = _blueprint_name(modulo)
        if blueprint:
            modules_by_blueprint.setdefault(blueprint, modulo)

    # Un Blueprint cuenta como módulo solo si tiene rutas registradas.
    registered_blueprints = {
        nombre.split(".", 1)[1] if nombre.startswith("configuracion.") else nombre
        for nombre in current_app.blueprints
        if nombre not in excluded
        and nombre != "configuracion"
        and _acciones_registradas(nombre)
    }
    created = 0
    removed = 0

    # Los módulos nuevos se crean inactivos y requieren activación explícita.
    for nombre in sorted(registered_blueprints):
        if nombre in modules_by_blueprint:
            continue
        actions = _acciones_registradas(nombre)
        modulo = IamModulos(
            nombre=nombre,
            descripcion=nombre.replace("_", " ").title(),
            icono="extension",
            endpoint=_accion_inicial(actions),
            activo=False,
            created_user=actor,
            updated_user=actor,
        )
        repositories.agregar(modulo)
        modules_by_blueprint[nombre] = modulo
        created += 1

    # Los registros sin Blueprint se eliminan junto con sus permisos y asignaciones.
    for modulo in repositories.listar():
        blueprint = _blueprint_name(modulo)
        if (
            modulo.nombre != "*"
            and blueprint not in registered_blueprints
        ):
            repositories.eliminar_modulo(modulo)
            removed += 1

    # También se sincronizan acciones para módulos que ya existían.
    for blueprint in sorted(registered_blueprints):
        sincronizar_acciones(
            modules_by_blueprint[blueprint],
            usuario_id,
        )

    global_module = _asegurar_modulo_global(usuario_id)
    sincronizar_acciones(global_module, usuario_id)
    _guardar_cambios()
    return created, removed

def sincronizar_acciones(modulo, usuario_id):
    """Crea permisos de endpoints nuevos y elimina acciones obsoletas."""
    if modulo.nombre == "*":
        actions = set()
    else:
        blueprint = _blueprint_name(modulo)
        if not blueprint:
            return 0, 0
        actions = set(_acciones_registradas(blueprint))
        if not actions:
            return 0, 0
    # El comodín local concede cualquier acción solo en este módulo.
    actions.add("*")
    actor = uuid.UUID(str(usuario_id))
    existing = {permiso.accion: permiso for permiso in modulo.permisos}
    created = 0
    removed = 0

    # Inserta únicamente acciones aún no registradas para evitar duplicados.
    for action in sorted(actions - existing.keys()):
        repositories.agregar_permiso(
            IamPermisos(
                modulo=modulo,
                accion=action,
                activo=True,
                created_user=actor,
                updated_user=actor,
            )
        )
        created += 1

    # No se borra el comodín aunque no sea un endpoint Flask real.
    for action, permiso in existing.items():
        if action not in actions and action != "*":
            repositories.eliminar_permiso(permiso)
            removed += 1

    return created, removed

def obtener_modulo(modulo_id):
    """Busca un módulo y reporta explícitamente si no existe."""
    modulo = repositories.get_by_id(modulo_id)
    if not modulo:
        raise ModuloNoEncontrado()
    return modulo

def _guardar_cambios():
    """Confirma los cambios y traduce la colisión de módulo a error de dominio."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name == "uq_modulos_nombre_endpoint":
            raise ModuloDuplicado() from error
        raise
    except Exception:
        repositories.rollback()
        raise

def editar_modulo(
    modulo_id,
    nombre,
    descripcion,
    icono,
    endpoint,
    activo,
    usuario_id,
):
    """Edita un módulo existente y guarda los cambios en la base de datos."""
    modulo = obtener_modulo(modulo_id)
    nombre = nombre.strip()
    endpoint = endpoint.strip()
    otro_modulo = repositories.get_by_nombre_y_endpoint(nombre, endpoint)
    if otro_modulo and otro_modulo.id_modulo != modulo_id:
        raise ModuloDuplicado()

    # Al guardar se vuelven a alinear los permisos con los endpoints del Blueprint.
    modulo.nombre = nombre
    modulo.descripcion = _opcional(descripcion)
    modulo.icono = _opcional(icono)
    modulo.endpoint = endpoint
    modulo.activo = activo
    modulo.updated_user = uuid.UUID(str(usuario_id))
    sincronizar_acciones(modulo, usuario_id)
    _guardar_cambios()
    return modulo

    

ETIQUETAS_ACCIONES = {
    "create": "Insertar", "crear": "Insertar", "nuevo": "Insertar",
    "edit": "Editar", "editar": "Editar", "update": "Editar",
    "list": "Listar", "lista": "Listar", "listar": "Listar",
    "delete": "Eliminar", "eliminar": "Eliminar",
    "view": "Ver", "ver": "Ver",
}

def acciones_modulo(modulo):
    """Devuelve las acciones del módulo con una etiqueta legible."""
    resultado = []
    for permiso in sorted(modulo.permisos, key=lambda p: p.accion):
        if permiso.accion == "*":
            etiqueta = "Acceso total"
        else:
            prefijo = permiso.accion.split("_", 1)[0]
            etiqueta = ETIQUETAS_ACCIONES.get(prefijo, permiso.accion)
        resultado.append({"accion": permiso.accion, "etiqueta": etiqueta})
    return resultado
