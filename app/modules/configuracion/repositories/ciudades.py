from app.extensions import db

from sqlalchemy import or_
from sqlalchemy.orm import joinedload

from app.core.search import status_search_conditions
from app.modules.configuracion.models.ciudades import CfgCiudades
from app.modules.configuracion.models.departamentos import CfgDepartamentos


def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de ciudades filtrada y ordenada."""
    # La búsqueda incluye el nombre del departamento asociado.
    query = CfgCiudades.query.options(joinedload(CfgCiudades.departamento))
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            CfgCiudades.nombre.ilike(pattern),
            CfgCiudades.codigo.ilike(pattern),
            CfgCiudades.departamento.has(
                CfgDepartamentos.nombre.ilike(pattern)
            ),
        ]
        filters.extend(status_search_conditions(CfgCiudades.activo, search_text))
        query = query.filter(or_(*filters))

    return query.order_by(
        CfgCiudades.nombre.asc(),
        CfgCiudades.id_ciudad.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)


def get_by_id(ciudad_id):
    """Busca una ciudad por su id. Devuelve None si no existe."""
    return db.session.get(CfgCiudades, ciudad_id)


def get_by_departamento_y_nombre(id_departamento, nombre):
    """Busca una ciudad por departamento y nombre."""
    return CfgCiudades.query.filter_by(
        id_departamento=id_departamento,
        nombre=nombre,
    ).first()


def agregar(ciudad):
    """Agrega una ciudad a la sesión (se guarda al hacer commit)."""
    db.session.add(ciudad)


def commit():
    db.session.commit()

def rollback():
    db.session.rollback()



