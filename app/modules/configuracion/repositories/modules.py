from sqlalchemy import or_

from app.extensions import db
from app.core.search import status_search_conditions

from app.modules.configuracion.models.modulos import IamModulos


def listar():
    """Devuelve el catálogo completo ordenado por nombre."""
    return IamModulos.query.order_by(IamModulos.nombre.asc()).all()

def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de módulos filtrada y ordenada de forma estable."""
    # La búsqueda cubre identificador visible, descripción, endpoint y estado.
    query = IamModulos.query
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            IamModulos.nombre.ilike(pattern),
            IamModulos.descripcion.ilike(pattern),
            IamModulos.endpoint.ilike(pattern),
        ]
        filters.extend(status_search_conditions(IamModulos.activo, search_text))
        query = query.filter(or_(*filters))

    return query.order_by(
        IamModulos.nombre.asc(),
        IamModulos.id_modulo.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)

def get_by_id(modulo_id):
    """Busca un módulo por su id. Devuelve None si no existe."""
    return db.session.get(IamModulos, modulo_id)    

def get_by_nombre_y_endpoint(nombre, endpoint):
    """Busca un módulo por su nombre y endpoint."""
    return IamModulos.query.filter_by(
        nombre=nombre,
        endpoint=endpoint,
    ).first()

def get_by_nombre(nombre):
    """Busca un módulo por nombre; se usa para asegurar el registro global '*'."""
    return IamModulos.query.filter_by(nombre=nombre).first()

def agregar(modulo):
    """Agrega un módulo a la sesión (se guarda al hacer commit)."""
    db.session.add(modulo)

def commit():
    db.session.commit()

def rollback():
    db.session.rollback()

def agregar_permiso(permiso):
    """Añade un permiso a la sesión sin confirmar la transacción todavía."""
    db.session.add(permiso)

def eliminar_permiso(permiso):
    """Elimina las asignaciones del permiso y luego el permiso obsoleto."""
    for asignacion in list(permiso.rol_permisos):
        db.session.delete(asignacion)
    db.session.delete(permiso)


def eliminar_modulo(modulo):
    """Elimina un módulo y todas sus asignaciones de permisos."""
    for permiso in list(modulo.permisos):
        for asignacion in list(permiso.rol_permisos):
            db.session.delete(asignacion)
        db.session.delete(permiso)
    db.session.delete(modulo)

