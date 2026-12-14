from app.extensions import db

from sqlalchemy import or_
from sqlalchemy.orm import joinedload

from app.core.search import status_search_conditions
from app.modules.configuracion.models.departamentos import CfgDepartamentos
from app.modules.configuracion.models.paises import CfgPaises


def listar_paginado(
    requested_page,
    records_per_page,
    search_text="",
):
    """Devuelve una página de departamentos filtrada y ordenada."""
    # El país relacionado también participa en la búsqueda del listado.
    departments_query = CfgDepartamentos.query.options(
        joinedload(CfgDepartamentos.pais)
    )
    if search_text:
        search_pattern = f"%{search_text}%"
        search_filters = [
            CfgDepartamentos.nombre.ilike(search_pattern),
            CfgDepartamentos.codigo.ilike(search_pattern),
            CfgDepartamentos.pais.has(CfgPaises.nombre.ilike(search_pattern)),
        ]
        search_filters.extend(
            status_search_conditions(CfgDepartamentos.activo, search_text)
        )
        # Filtrar antes de paginar mantiene el total y las filas coherentes.
        departments_query = departments_query.filter(
            or_(*search_filters)
        )

    return departments_query.order_by(
        CfgDepartamentos.nombre.asc(),
        CfgDepartamentos.id_departamento.asc(),
    ).paginate(
        page=requested_page,
        per_page=records_per_page,
    )


def get_by_id(departamento_id):
    """Busca un departamento por su id. Devuelve None si no existe."""
    return db.session.get(CfgDepartamentos, departamento_id)


def get_by_pais_y_nombre(id_pais, nombre):
    """Busca un departamento por país y nombre."""
    return CfgDepartamentos.query.filter_by(
        id_pais=id_pais,
        nombre=nombre,
    ).first()


def agregar(departamento):
    """Agrega un departamento a la sesión (se guarda al hacer commit)."""
    db.session.add(departamento)


def commit():
    db.session.commit()


def rollback():
    db.session.rollback()


def listar_activos():
    """Devuelve los departamentos activos ordenados por nombre."""
    # Las ciudades solo deben ofrecer departamentos habilitados en el selector.
    return (
        CfgDepartamentos.query
        .filter_by(activo=True)
        .options(joinedload(CfgDepartamentos.pais))
        .order_by(CfgDepartamentos.nombre.asc())
        .all()
    )


def buscar_activos(search_text="", limit=20):
    """Busca departamentos activos por nombre o país para el selector AJAX."""
    query = (
        CfgDepartamentos.query
        .filter(CfgDepartamentos.activo.is_(True))
        .options(joinedload(CfgDepartamentos.pais))
    )
    if search_text:
        pattern = f"%{search_text.strip()}%"
        query = query.filter(
            or_(
                CfgDepartamentos.nombre.ilike(pattern),
                CfgDepartamentos.pais.has(CfgPaises.nombre.ilike(pattern)),
            )
        )
    return (
        query.order_by(CfgDepartamentos.nombre.asc())
        .limit(max(1, min(int(limit or 20), 50)))
        .all()
    )
