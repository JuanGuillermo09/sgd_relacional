from uuid import UUID

from flask import abort, current_app, g, redirect, request, session, url_for

from app.extensions import db
from app.modules.configuracion.models.modulos import IamModulos
from app.modules.configuracion.models.permisos import IamPermisos, IamRolPermiso
from app.modules.configuracion.models.rol import IamRol, IamUsuarioRol
from app.models.usuarios import IamUsuarios

from app.core.constants import (
    ADMIN_BLUEPRINTS,
    ADMIN_ROLE_NAME,
    PUBLIC_BLUEPRINTS,
    SIDEBAR_STATIC_BLUEPRINTS,
)



def _normalize_blueprint(blueprint):
    """Convierte nombres anidados de Flask al nombre IAM almacenado en BD."""
    if blueprint and blueprint.startswith("configuracion."):
        return blueprint.split(".", 1)[1]
    return blueprint


def _session_user_id():
    """Convierte el identificador de sesión a UUID; devuelve None si no es válido."""
    try:
        return UUID(str(session.get("user_id")))
    except (TypeError, ValueError):
        return None


def _module_blueprint(module):
    """Resuelve el Blueprint de un módulo usando su endpoint o su nombre."""
    if module.nombre == "*":
        return "*"
    endpoint = module.endpoint or ""
    if "." in endpoint:
        blueprint = _normalize_blueprint(endpoint.rsplit(".", 1)[0])
        if _registered_blueprint_name(blueprint):
            return blueprint
    if _registered_blueprint_name(module.nombre):
        return module.nombre
    return None


def _registered_blueprint_name(blueprint):
    """Comprueba blueprints normales y los anidados bajo configuración."""
    if blueprint in current_app.blueprints:
        return blueprint
    nested_name = f"configuracion.{blueprint}"
    if nested_name in current_app.blueprints:
        return nested_name
    return None


def _load_access_state():
    """Carga usuario, módulos activos y permisos efectivos desde la base de datos."""
    # El bypass solo existe para pruebas configuradas explícitamente.
    if current_app.testing and current_app.config.get(
        "TEST_ACCESS_CONTROL_BYPASS", False
    ):
        return {"active_modules": set(), "permissions": set(), "is_tic": True}

    # Sin usuario autenticado no se conceden permisos ni módulos.
    user_id = _session_user_id()
    if user_id is None:
        return {"active_modules": set(), "permissions": set(), "is_tic": False}

    # Una cuenta inactiva se trata como si no tuviera permisos asignados.
    active_user = (
        db.session.query(IamUsuarios.id_usuario)
        .filter(
            IamUsuarios.id_usuario == user_id,
            IamUsuarios.activo.is_(True),
        )
        .first()
    )
    if not active_user:
        return {"active_modules": set(), "permissions": set(), "is_tic": False}

    # Se guardan los Blueprints activos para bloquear rutas de módulos apagados.
    active_modules = set()
    for module in IamModulos.query.filter(IamModulos.activo.is_(True)).all():
        blueprint = _module_blueprint(module)
        if blueprint:
            active_modules.add(blueprint)

    # Los JOIN exigen que cada relación y entidad de la cadena esté activa.
    permission_rows = (
        db.session.query(IamModulos, IamPermisos.accion)
        .join(IamPermisos, IamPermisos.modulo_id == IamModulos.id_modulo)
        .join(IamRolPermiso, IamRolPermiso.permiso_id == IamPermisos.id_permiso)
        .join(IamRol, IamRol.id_rol == IamRolPermiso.rol_id)
        .join(IamUsuarioRol, IamUsuarioRol.id_rol == IamRol.id_rol)
        .filter(
            IamUsuarioRol.id_usuario == user_id,
            IamUsuarioRol.activo.is_(True),
            IamRol.activo.is_(True),
            IamRolPermiso.activo.is_(True),
            IamPermisos.activo.is_(True),
            IamModulos.activo.is_(True),
        )
        .all()
    )
    # Se normalizan los permisos al formato blueprint:accion usado por el guard.
    permissions = set()
    for module, action in permission_rows:
        blueprint = _module_blueprint(module)
        if blueprint:
            permissions.add(f"{blueprint}:{action}")

    # TIC administra las pantallas IAM aunque esos módulos estén inactivos.
    tic_assignment = (
        db.session.query(IamUsuarioRol.id_usuario_rol)
        .join(IamRol, IamRol.id_rol == IamUsuarioRol.id_rol)
        .filter(
            IamUsuarioRol.id_usuario == user_id,
            IamUsuarioRol.activo.is_(True),
            IamRol.activo.is_(True),
            db.func.upper(IamRol.nombre) == ADMIN_ROLE_NAME,
        )
        .first()
    )

    return {
        "active_modules": active_modules,
        "permissions": permissions,
        "is_tic": tic_assignment is not None,
    }


def access_state():
    """Devuelve el estado de acceso, calculándolo una sola vez por petición."""
    if current_app.testing and current_app.config.get(
        "TEST_ACCESS_CONTROL_BYPASS", False
    ):
        return {"active_modules": set(), "permissions": set(), "is_tic": True}
    if not hasattr(g, "access_state"):
        g.access_state = _load_access_state()
    return g.access_state


def _matches_permission(permissions, blueprint, action):
    """Comprueba coincidencia exacta y los tres alcances admitidos por comodines."""
    return any(
        grant in {
            f"{blueprint}:{action}",
            f"{blueprint}:*",
            f"*:{action}",
            "*:*",
        }
        for grant in permissions
    )


SEARCH_LIST_ACTIONS = {
    "buscar_paises": "list_departamentos",
    "buscar_departamentos": "list_ciudades",
    "buscar_categorias": "lista_valores",
    "buscar_ciudades": "list_people",
    "buscar_personas": "list_usuarios",
    "buscar_lideres": "list_units",
}


def can_access(blueprint, action):
    """Indica si el usuario puede ejecutar una acción concreta."""
    blueprint = _normalize_blueprint(blueprint)
    state = access_state()
    if "*:*" in state["permissions"]:
        return True
    # TIC puede recuperar el acceso a la administración aunque el módulo esté inactivo.
    if blueprint in ADMIN_BLUEPRINTS:
        return state["is_tic"]
    if blueprint not in state["active_modules"]:
        return False
    if _matches_permission(state["permissions"], blueprint, action):
        return True
    # Las búsquedas de los desplegables reutilizan el permiso del listado.
    list_action = SEARCH_LIST_ACTIONS.get(action)
    return bool(
        list_action
        and _matches_permission(state["permissions"], blueprint, list_action)
    )


def can_view_module(blueprint):
    """Indica si un módulo puede aparecer en el menú del usuario."""
    blueprint = _normalize_blueprint(blueprint)
    state = access_state()
    if "*:*" in state["permissions"]:
        return True
    if blueprint in ADMIN_BLUEPRINTS:
        return state["is_tic"]
    if blueprint not in state["active_modules"]:
        return False
    if "*:*" in state["permissions"]:
        return True
    return any(
        grant.startswith(f"{blueprint}:")
        for grant in state["permissions"]
    )


def visible_modules():
    """Devuelve módulos activos visibles y autorizados, sin duplicar Blueprints."""
    if current_app.testing and current_app.config.get(
        "TEST_ACCESS_CONTROL_BYPASS", False
    ):
        return []
    state = access_state()
    if not state["active_modules"] and not state["is_tic"]:
        return []
    modules = (
        IamModulos.query
        .filter(IamModulos.activo.is_(True))
        .order_by(IamModulos.nombre.asc())
        .all()
    )
    visible = []
    seen = set()
    for module in modules:
        blueprint = _module_blueprint(module)
        if (
            blueprint
            and blueprint != "*"
            and blueprint not in SIDEBAR_STATIC_BLUEPRINTS
            and blueprint not in seen
            and can_view_module(blueprint)
            and can_access(blueprint, _menu_action(module, blueprint))
        ):
            visible.append(module)
            seen.add(blueprint)
    return visible


def _menu_action(module, blueprint):
    """Obtiene la acción que abre el módulo desde el menú."""
    if "." in module.endpoint:
        endpoint_blueprint, action = module.endpoint.rsplit(".", 1)
        if endpoint_blueprint == blueprint:
            return action
    return module.endpoint


def register_access_control(app):
    """Registra las variables de plantilla y la protección previa de cada ruta."""
    @app.context_processor
    def permission_context():
        """Expone verificadores de permisos para controlar acciones en plantillas."""
        # Las plantillas pueden ocultar acciones sin sustituir el control del servidor.
        return {
            "can_access": can_access,
            "can_view_module": can_view_module,
        }

    @app.before_request
    def enforce_access_control():
        """Exige sesión y permisos antes de ejecutar rutas protegidas."""
        # Se excluyen peticiones sin endpoint y recursos estáticos.
        endpoint = request.endpoint
        blueprint = _normalize_blueprint(request.blueprint)
        if not endpoint or endpoint == "static" or endpoint.endswith(".static"):
            return None
        if blueprint in PUBLIC_BLUEPRINTS:
            return None
        if not session.get("user_id"):
            return redirect(url_for("auth.login"))

        # Permite que las pruebas desactiven el guard solo con configuración explícita.
        if current_app.testing and current_app.config.get(
            "TEST_ACCESS_CONTROL_BYPASS", False
        ):
            return None

        if blueprint in ADMIN_BLUEPRINTS:
            if not access_state()["is_tic"]:
                abort(403)
            return None

        # El nombre de la función Flask es la acción comparada con los permisos.
        action = endpoint.rsplit(".", 1)[-1]
        if not can_access(blueprint, action):
            abort(403)
        return None

