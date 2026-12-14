from sqlalchemy import or_
from sqlalchemy.orm import selectinload

from app.extensions import db
from app.core.search import status_search_conditions

from app.modules.configuracion.models.rol import IamUsuarioRol
from app.models.usuarios import IamUsuarios
from app.modules.people.models import HcmPersonas

def listar():
    """Devuelve los usuarios ordenados por nombre."""
    return IamUsuarios.query.order_by(IamUsuarios.nombre.asc()).all()

def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de usuarios filtrada y ordenada de forma estable."""
    query = IamUsuarios.query.options(
        selectinload(IamUsuarios.usuario_roles).joinedload(IamUsuarioRol.rol),
        selectinload(IamUsuarios.persona),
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

def get_by_id(usuario_id):
    """Busca un usuario por su id. Devuelve None si no existe."""
    return db.session.get(IamUsuarios, usuario_id)

def get_by_usuario(usuario):
    """Busca un usuario por su nombre de usuario sin distinguir mayúsculas."""
    return IamUsuarios.query.filter(
        db.func.lower(IamUsuarios.usuario) == str(usuario).strip().lower()
    ).first()


def get_by_correo(correo):
    """Busca un usuario por su correo sin distinguir mayúsculas."""
    return IamUsuarios.query.filter(
        db.func.lower(IamUsuarios.correo) == str(correo).strip().lower()
    ).first()

def get_by_persona(persona_id, exclude_usuario_id=None):
    """Busca el usuario ya asociado a una persona."""
    query = IamUsuarios.query.filter(IamUsuarios.id_persona == persona_id)
    if exclude_usuario_id is not None:
        query = query.filter(IamUsuarios.id_usuario != exclude_usuario_id)
    return query.first()

def listar_personas_activas(include_id=None):
    """Devuelve personas activas y opcionalmente la relación actual inactiva."""
    query = HcmPersonas.query
    if include_id is None:
        query = query.filter(HcmPersonas.activo.is_(True))
    else:
        query = query.filter(
            or_(
                HcmPersonas.activo.is_(True),
                HcmPersonas.id_persona == include_id,
            )
        )
    return (
        query
        .order_by(HcmPersonas.nombre.asc(), HcmPersonas.id_persona.asc())
        .all()
    )


def hay_personas_activas():
    """Indica si existe al menos una persona activa para asociar."""
    return (
        db.session.query(HcmPersonas.id_persona)
        .filter(HcmPersonas.activo.is_(True))
        .first()
        is not None
    )


def buscar_personas_activas(search_text="", limit=20):
    """Busca personas activas por nombre y limita el resultado para el selector."""
    query = HcmPersonas.query.filter(HcmPersonas.activo.is_(True))
    search_text = (search_text or "").strip()
    if search_text:
        query = query.filter(HcmPersonas.nombre.ilike(f"%{search_text}%"))
    return (
        query
        .order_by(HcmPersonas.nombre.asc(), HcmPersonas.id_persona.asc())
        .limit(limit)
        .all()
    )

def get_persona_activa(persona_id):
    """Busca una persona activa por UUID o devuelve None."""
    return HcmPersonas.query.filter(
        HcmPersonas.id_persona == persona_id,
        HcmPersonas.activo.is_(True),
    ).first()

def get_persona(persona_id):
    """Busca una persona por UUID sin filtrar su estado."""
    return db.session.get(HcmPersonas, persona_id)

def agregar(usuario):
    """Agrega un usuario a la sesión (se guarda al hacer commit)."""
    db.session.add(usuario)

def flush():
    """Envía los cambios pendientes sin cerrar la transacción."""
    db.session.flush()

def commit():
    """Confirma las operaciones pendientes en la sesión SQLAlchemy."""
    db.session.commit()

def rollback():
    """Revierte las operaciones pendientes cuando ocurre un error."""
    db.session.rollback()

def listar_activos():
    """Devuelve los usuarios activos ordenados por nombre."""
    return (
        IamUsuarios.query
        .filter_by(activo=True)
        .order_by(IamUsuarios.nombre.asc())
        .all()
    )
