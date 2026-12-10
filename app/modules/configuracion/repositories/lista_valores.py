from app.extensions import db

from sqlalchemy import or_
from sqlalchemy.orm import joinedload

from app.core.search import status_search_conditions
from app.modules.configuracion.models.lista_valores import CfgListaValores    
from app.modules.configuracion.models.categorias import CfgCategorias


def listar_paginado(
    requested_page,
    records_per_page,
    search_text="",
):
    """Devuelve una página de valores de la lista filtrada y ordenada."""
    # Permite buscar por nombre de categoría además de los campos del valor.
    values_query = CfgListaValores.query.options(
        joinedload(CfgListaValores.categoria)
    )
    if search_text:
        search_pattern = f"%{search_text}%"
        search_filters = [
            CfgListaValores.nombre.ilike(search_pattern),
            CfgListaValores.codigo.ilike(search_pattern),
            CfgListaValores.categoria.has(CfgCategorias.nombre.ilike(search_pattern)),
        ]
        search_filters.extend(
            status_search_conditions(CfgListaValores.activo, search_text)
        )
        # Filtrar antes de paginar conserva un total exacto para el paginador.
        values_query = values_query.filter(
            or_(*search_filters)
        )

    return values_query.order_by(
        CfgListaValores.nombre.asc(),
        CfgListaValores.id_valor.asc(),
    ).paginate(
        page=requested_page,
        per_page=records_per_page,
    )

def get_by_id(valor_id):
    """Busca un valor de la lista por su id. Devuelve None si no existe."""
    return db.session.get(CfgListaValores, valor_id)

def get_by_categoria_y_nombre(id_categoria, nombre):
    """Busca un valor de la lista por categoría y nombre."""
    return CfgListaValores.query.filter_by(
        id_categoria=id_categoria,
        nombre=nombre
    ).first()

def agregar(valor):
    """Agrega un valor de la lista a la sesión de la base de datos."""
    db.session.add(valor)

def commit():
    """Hace commit de la sesión de la base de datos."""
    db.session.commit()

def rollback():
    """Hace rollback de la sesión de la base de datos."""
    db.session.rollback()


