from app.extensions import db

from sqlalchemy import or_
from app.core.search import status_search_conditions

from app.modules.configuracion.models.rol import IamRol, IamUsuarioRol
from app.modules.configuracion.models.modulos import IamModulos
from app.modules.configuracion.models.permisos import IamPermisos
from app.models.usuarios import IamUsuarios

def listar():
    """Devuelve todos los roles ordenados alfabéticamente."""
    return IamRol.query.order_by(IamRol.nombre.asc()).all()

def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de roles filtrada y ordenada de forma estable."""
    # Los campos principales y el estado participan en la búsqueda común.
    query = IamRol.query
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            IamRol.nombre.ilike(pattern),
            IamRol.descripcion.ilike(pattern),
        ]
        filters.extend(status_search_conditions(IamRol.activo, search_text))
        query = query.filter(or_(*filters))

    return query.order_by(
        IamRol.nombre.asc(),
        IamRol.id_rol.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)

def get_by_id(rol_id):
    """Busca un rol por su id. Devuelve None si no existe."""
    return db.session.get(IamRol, rol_id)

def get_by_nombre(nombre):
    """Busca un rol por nombre."""
    return IamRol.query.filter_by(nombre=nombre).first()

def agregar(rol):
    """Agrega un rol a la sesión (se guarda al hacer commit)."""
    db.session.add(rol)

def commit():
    db.session.commit()

def rollback():
    db.session.rollback()

def listar_permisos():
    """Devuelve los permisos junto con el estado del módulo al que pertenecen."""
    # El formulario de roles necesita el módulo para construir etiquetas completas.
    return (
        IamPermisos.query
        .join(IamModulos, IamModulos.id_modulo == IamPermisos.modulo_id)
        .order_by(IamModulos.nombre.asc(), IamPermisos.accion.asc())
        .all()
    )

def listar_usuarios_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve usuarios paginados con sus asignaciones de roles cargadas."""
    from sqlalchemy.orm import selectinload

    # Cargar roles en bloque evita consultas adicionales por cada usuario listado.
    query = IamUsuarios.query.options(
        selectinload(IamUsuarios.usuario_roles).joinedload(IamUsuarioRol.rol)
    )
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            IamUsuarios.nombre.ilike(pattern),
            IamUsuarios.usuario.ilike(pattern),
            IamUsuarios.correo.ilike(pattern),
        ]
        filters.extend(status_search_conditions(IamUsuarios.activo, search_text))
        query = query.filter(or_(*filters))

    return query.order_by(
        IamUsuarios.nombre.asc(),
        IamUsuarios.id_usuario.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)

def get_usuario_by_id(user_id):
    """Busca una cuenta por su identificador."""
    return db.session.get(IamUsuarios, user_id)

def bloquear_rol(role_id):
    """Bloquea el rol durante cambios de asignaciones que protegen a TIC."""
    # El bloqueo de fila serializa cambios concurrentes a la asignación TIC.
    return (
        IamRol.query
        .filter_by(id_rol=role_id)
        .with_for_update()
        .first()
    )

def existe_usuario_activo_con_rol(role_id, excluding_user_id):
    """Indica si otro usuario activo conserva la asignación del rol."""
    return (
        db.session.query(IamUsuarioRol.id_usuario_rol)
        .join(IamUsuarios, IamUsuarios.id_usuario == IamUsuarioRol.id_usuario)
        .filter(
            IamUsuarioRol.id_rol == role_id,
            IamUsuarioRol.activo.is_(True),
            IamUsuarios.activo.is_(True),
            IamUsuarios.id_usuario != excluding_user_id,
        )
        .first()
        is not None
    )

def flush():
    """Envía los cambios pendientes a la base de datos sin cerrar la transacción."""
    db.session.flush()
