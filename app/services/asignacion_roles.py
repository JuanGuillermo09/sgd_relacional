import uuid

from app.modules.configuracion.models.rol import IamUsuarioRol
from app.modules.configuracion.repositories import rol as repositories


class UsuarioNoEncontrado(Exception):
    """No existe el usuario que se quiere actualizar."""


class RolesInvalidos(Exception):
    """La selección incluye roles que no existen."""


class UltimoAdministradorTIC(Exception):
    """La operación dejaría el sistema sin un administrador TIC activo."""


def listar_usuarios_paginado(requested_page, records_per_page, search_text=""):
    """Obtiene usuarios paginados junto a los roles que mostrará la pantalla."""
    return repositories.listar_usuarios_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )


def preparar_formulario(form):
    """Carga los roles elegibles y marca los inactivos sin ocultarlos."""
    form.roles.choices = [
        (
            rol.id_rol,
            f"{rol.nombre}{' (inactivo)' if not rol.activo else ''}",
        )
        for rol in repositories.listar()
    ]
    return form


def obtener_roles_asignados(usuarios):
    """Prepara los IDs y nombres activos para mostrar y editar cada usuario."""
    return {
        str(usuario.id_usuario): {
            "ids": [
                asignacion.id_rol
                for asignacion in usuario.usuario_roles
                if asignacion.activo
            ],
            "nombres": [
                f"{asignacion.rol.nombre}"
                f"{' (inactivo)' if not asignacion.rol.activo else ''}"
                for asignacion in usuario.usuario_roles
                if asignacion.activo
            ],
        }
        for usuario in usuarios
    }


def asignar_roles_a_usuario(user_id, role_ids, actor_id, commit=True):
    """Actualiza las asignaciones de rol conservando el historial de relaciones."""
    usuario_id = uuid.UUID(str(user_id))
    actor = uuid.UUID(str(actor_id))
    usuario = repositories.get_usuario_by_id(usuario_id)
    if not usuario:
        raise UsuarioNoEncontrado()

    # Convierte los valores del formulario y rechaza IDs que no sean enteros.
    try:
        selected_role_ids = {int(role_id) for role_id in (role_ids or [])}
    except (TypeError, ValueError):
        raise RolesInvalidos() from None

    roles = repositories.listar()
    roles_by_id = {rol.id_rol: rol for rol in roles}
    if not selected_role_ids.issubset(roles_by_id):
        raise RolesInvalidos()

    # Solo se pueden agregar roles activos; uno inactivo puede conservarse
    # únicamente si ya estaba asignado y activo para el usuario.
    asignaciones_por_rol = {
        asignacion.id_rol: asignacion
        for asignacion in usuario.usuario_roles
    }
    for role_id in selected_role_ids:
        rol = roles_by_id[role_id]
        asignacion = asignaciones_por_rol.get(role_id)
        if not rol.activo and not (asignacion and asignacion.activo):
            raise RolesInvalidos()

    # El bloqueo evita cambios concurrentes que retiren simultáneamente al último TIC.
    tic_role = next(
        (rol for rol in roles if rol.nombre.strip().upper() == "TIC"),
        None,
    )
    if tic_role and tic_role.activo:
        repositories.bloquear_rol(tic_role.id_rol)
    if (
        tic_role
        and tic_role.activo
        and not repositories.existe_usuario_activo_con_rol(
            tic_role.id_rol,
            usuario_id,
        )
        and (
            not usuario.activo
            or tic_role.id_rol not in selected_role_ids
        )
    ):
        raise UltimoAdministradorTIC()

    # Las asignaciones desmarcadas se apagan; las nuevas se crean como activas.
    actor_assignments = {
        asignacion.id_rol: asignacion
        for asignacion in usuario.usuario_roles
    }
    for role_id, asignacion in actor_assignments.items():
        asignacion.activo = role_id in selected_role_ids
        asignacion.updated_user = actor

    for role_id in selected_role_ids - actor_assignments.keys():
        usuario.usuario_roles.append(
            IamUsuarioRol(
                id_rol=role_id,
                activo=True,
                created_user=actor,
                updated_user=actor,
            )
        )

    # Si falla el guardado, se revierte la transacción y se propaga el error.
    if commit:
        try:
            repositories.commit()
        except Exception:
            repositories.rollback()
            raise

    return usuario
