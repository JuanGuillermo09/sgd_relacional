from sqlalchemy import or_

from app.extensions import db
from app.core.search import status_search_conditions


from app.modules.configuracion.models.categorias import CfgCategorias


def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de categorías filtrada y ordenada de forma estable."""
    # La búsqueda considera nombre, código, descripción y estado activo.
    query = CfgCategorias.query
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            CfgCategorias.nombre.ilike(pattern),
            CfgCategorias.codigo.ilike(pattern),
            CfgCategorias.descripcion.ilike(pattern),

        ]
        filters.extend(status_search_conditions(CfgCategorias.activo, search_text))
        query = query.filter(or_(*filters))

    return query.order_by(
        CfgCategorias.nombre.asc(),
        CfgCategorias.id_categoria.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)


def get_by_id(categoria_id):
    """Busca una categoría por su id. Devuelve None si no existe."""
    return db.session.get(CfgCategorias, categoria_id)


def get_by_nombre(nombre):
    """Busca una categoría por nombre."""
    return CfgCategorias.query.filter_by(nombre=nombre).first()


def agregar(categoria):
    """Agrega una categoría a la sesión (se guarda al hacer commit)."""
    db.session.add(categoria)


def commit():
    db.session.commit()


def rollback():
    db.session.rollback()

def listar_activos():
    """Devuelve las categorías activas ordenadas por nombre."""
    return (
        CfgCategorias.query
        .filter_by(activo=True)
        .order_by(CfgCategorias.nombre.asc())
        .all()
    )
