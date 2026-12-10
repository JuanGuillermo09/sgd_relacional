import uuid

from sqlalchemy.exc import IntegrityError

from app.modules.configuracion.models.permisos import IamRolPermiso
from app.modules.configuracion.models.rol import IamRol
from app.modules.configuracion.repositories import rol as repositories


class RolDuplicado(Exception):
    """Ya existe un rol con ese nombre."""

class RolNoEncontrado(Exception):
    """No existe un rol con ese identificador."""

class RolNombreReservado(Exception):
    """El nombre de rol está reservado."""

class RolAsignacionesInvalidas(Exception):
    """Alguna asignación seleccionada no existe."""

class RolTICReservado(Exception):
    """El rol TIC no se puede desactivar ni dejar sin administradores."""

def _etiqueta_accion(accion):
    """Traduce las convenciones de endpoint a acciones legibles en el formulario."""
    if accion == "*":
        return "Acceso total al módulo"
    if accion in {"list", "listar"} or accion.startswith(("list_", "lista_")):
        return "Listar"
    if accion in {"create", "insert", "insertar"} or accion.startswith(
        ("create_", "crear_", "insert_", "insertar_")
    ):
        return "Insertar"
    if accion in {"edit", "editar", "update", "actualizar"} or accion.startswith(
        ("edit_", "editar_", "update_", "actualizar_")
    ):
        return "Editar"
    return accion

def _opcional(valor):
    """Convierte cadenas vacías en None para guardar campos opcionales."""
    return valor.strip() or None if valor else None

def listar_roles_paginado(requested_page, records_per_page, search_text=""):
    """Entrega una página de roles filtrada por el repositorio."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )

def preparar_formulario(form):
    """Construye las opciones de permisos con etiquetas de módulo, acción y estado."""
    permission_choices = []
    for permiso in repositories.listar_permisos():
        module_blueprint = (
            permiso.modulo.endpoint.rsplit(".", 1)[0]
            if "." in (permiso.modulo.endpoint or "")
            else permiso.modulo.nombre
        )
        # La gestión IAM queda reservada a TIC y no se delega como permiso normal.
        if module_blueprint in {"roles", "modulos", "asignacion_roles"}:
            continue
        action_label = _etiqueta_accion(permiso.accion)
        if action_label != permiso.accion:
            action_label = f"{action_label} ({permiso.accion})"
        if permiso.modulo.nombre == "*":
            scope_label = (
                "Acceso total a todos los módulos (*)"
                if permiso.accion == "*"
                else f"Cualquier módulo: {action_label}"
            )
            label = scope_label
        else:
            label = f"{permiso.modulo.nombre}: {action_label}"
        if not permiso.activo or not permiso.modulo.activo:
            label += " (inactivo)"
        permission_choices.append((permiso.id_permiso, label))

    form.permisos.choices = permission_choices
    return form

def obtener_asignaciones(roles):
    """Prepara los IDs activos para que la interfaz marque permisos ya asignados."""
    return {
        rol.id_rol: {
            "permisos": [
                asignacion.permiso_id
                for asignacion in rol.rol_permisos
                if asignacion.activo
            ],
        }
        for rol in roles
    }

def obtener_rol(rol_id):
    """Busca un rol y convierte la ausencia del registro en una excepción de dominio."""
    rol = repositories.get_by_id(rol_id)
    if not rol:
        raise RolNoEncontrado()
    return rol

def _guardar_cambios():
    """Confirma la transacción y convierte la restricción de nombre en error de dominio."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name in {"iam_roles_nombre_key", "iam_rol_nombre_key"}:
            raise RolDuplicado() from error
        raise
    except Exception:
        repositories.rollback()
        raise

def _actualizar_asignaciones(rol, permission_ids, usuario_id):
    """Activa selecciones nuevas y desactiva las anteriores sin borrar historial."""
    permission_ids = set(permission_ids or [])
    available_permissions = {
        permiso.id_permiso for permiso in repositories.listar_permisos()
    }
    if not permission_ids.issubset(available_permissions):
        raise RolAsignacionesInvalidas()

    # Se indexan las relaciones actuales para actualizar en vez de duplicar filas.
    existing_permissions = {
        asignacion.permiso_id: asignacion
        for asignacion in rol.rol_permisos
    }

    for permission_id, asignacion in existing_permissions.items():
        asignacion.activo = permission_id in permission_ids
        asignacion.updated_user = usuario_id
    for permission_id in permission_ids - existing_permissions.keys():
        rol.rol_permisos.append(
            IamRolPermiso(
                permiso_id=permission_id,
                activo=True,
                created_user=usuario_id,
                updated_user=usuario_id,
            )
        )

def crear_rol(
    nombre,
    descripcion,
    activo,
    usuario_id,
    permission_ids=None,
):
    """Crea un nuevo rol y lo guarda en la base de datos."""
    # Los nombres reservados previenen colisiones con comodines y administración.
    nombre = nombre.strip()
    if nombre == "*":
        raise RolNombreReservado()
    if nombre.upper() == "TIC":
        raise RolTICReservado()
    if repositories.get_by_nombre(nombre):
        raise RolDuplicado()

    usuario = uuid.UUID(str(usuario_id))
    rol = IamRol(
        nombre=nombre,
        descripcion=_opcional(descripcion),
        activo=activo,
        created_user=usuario,
        updated_user=usuario,
    )
    repositories.agregar(rol)
    try:
        # Hace falta el ID del rol antes de insertar sus relaciones de permisos.
        if permission_ids is not None:
            repositories.flush()
            _actualizar_asignaciones(
                rol,
                permission_ids,
                usuario,
            )
        _guardar_cambios()
    except Exception:
        repositories.rollback()
        raise
    return rol

def editar_rol(
    rol_id,
    nombre,
    descripcion,
    activo,
    usuario_id,
    permission_ids=None,
):
    """Edita un rol existente y guarda los cambios en la base de datos."""
    rol = obtener_rol(rol_id)
    nombre = nombre.strip()
    # El rol TIC debe seguir existiendo, activo y con su nombre protegido.
    if nombre == "*":
        raise RolNombreReservado()
    if nombre.upper() == "TIC" and rol.nombre.strip().upper() != "TIC":
        raise RolTICReservado()
    if rol.nombre.strip().upper() == "TIC":
        if nombre.upper() != "TIC" or not activo:
            raise RolTICReservado()
    otro_rol = repositories.get_by_nombre(nombre)
    if otro_rol and otro_rol.id_rol != rol_id:
        raise RolDuplicado()

    rol.nombre = nombre
    rol.descripcion = _opcional(descripcion)
    rol.activo = activo
    usuario = uuid.UUID(str(usuario_id))
    rol.updated_user = usuario
    try:
        # permission_ids=None permite editar datos sin modificar asignaciones.
        if permission_ids is not None:
            _actualizar_asignaciones(
                rol,
                permission_ids,
                usuario,
            )
        _guardar_cambios()
    except Exception:
        repositories.rollback()
        raise
    return rol
