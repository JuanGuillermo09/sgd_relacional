from sqlalchemy import or_

from app.extensions import db
from app.core.search import status_search_conditions

from app.modules.configuracion.models.paises import CfgPaises


def listar():
    """Devuelve los países ordenados por nombre."""
    return CfgPaises.query.order_by(CfgPaises.nombre.asc()).all()

def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de países filtrada y ordenada de forma estable."""
    # Se buscan coincidencias en los códigos y datos visibles del país.
    query = CfgPaises.query
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            CfgPaises.nombre.ilike(pattern),
            CfgPaises.iso2.ilike(pattern),
            CfgPaises.iso3.ilike(pattern),
            CfgPaises.codigo.ilike(pattern),
            CfgPaises.codigo_telefonico.ilike(pattern),
        ]
        filters.extend(status_search_conditions(CfgPaises.activo, search_text))
        query = query.filter(or_(*filters))

    return query.order_by(
        CfgPaises.nombre.asc(),
        CfgPaises.id_pais.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)


def get_by_id(pais_id):
    """Busca un país por su id. Devuelve None si no existe."""
    return db.session.get(CfgPaises, pais_id)


def get_by_nombre(nombre):
    """Busca un país por nombre."""
    return CfgPaises.query.filter_by(nombre=nombre).first()


def agregar(pais):
    """Agrega un país a la sesión (se guarda al hacer commit)."""
    db.session.add(pais)


def commit():
    """Confirma las operaciones pendientes en la sesión SQLAlchemy."""
    db.session.commit()


def rollback():
    """Revierte las operaciones pendientes cuando ocurre un error."""
    db.session.rollback()

def listar_activos():
    """Devuelve los países activos ordenados por nombre."""
    return (
        CfgPaises.query
        .filter_by(activo=True)
        .order_by(CfgPaises.nombre.asc())
        .all()
    )


def buscar_activos(search_text="", limit=20):
    """Busca países activos por nombre o código para el selector AJAX."""
    query = CfgPaises.query.filter(CfgPaises.activo.is_(True))
    if search_text:
        pattern = f"%{search_text.strip()}%"
        query = query.filter(
            or_(
                CfgPaises.nombre.ilike(pattern),
                CfgPaises.iso2.ilike(pattern),
                CfgPaises.iso3.ilike(pattern),
                CfgPaises.codigo.ilike(pattern),
            )
        )
    return (
        query.order_by(CfgPaises.nombre.asc())
        .limit(max(1, min(int(limit or 20), 50)))
        .all()
    )
