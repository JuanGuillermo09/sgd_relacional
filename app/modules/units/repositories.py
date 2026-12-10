"""
REPOSITORIO (acceso a datos) del módulo units.

Qué va aquí:
    - Consultas y escrituras a la base de datos con SQLAlchemy.
      Es lo ÚNICO que toca `db`.

Qué NO va aquí:
    - Reglas de negocio (validar datos y guardar unidades).
    - Nada de HTTP (flash, redirect, render_template, abort).
"""
from sqlalchemy import String, cast, or_

from app.extensions import db
from app.core.search import status_search_conditions

from .models import HcmUnidades


def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de unidades filtrada y ordenada."""
    query = HcmUnidades.query
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            HcmUnidades.codigo.ilike(pattern),
            HcmUnidades.nombre.ilike(pattern),
            HcmUnidades.descripcion.ilike(pattern),
            cast(HcmUnidades.id_supervisor, String).ilike(pattern),
        ]
        filters.extend(status_search_conditions(HcmUnidades.activo, search_text))
        if search_text.casefold() in "sin supervisor":
            filters.append(HcmUnidades.id_supervisor.is_(None))
        query = query.filter(or_(*filters))

    return query.order_by(
        HcmUnidades.nombre.desc(),
        HcmUnidades.id_unidad.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)


def get_by_id(unidad_id):
    """Busca una unidad por su id; devuelve None si no existe."""
    return db.session.get(HcmUnidades, unidad_id)


def get_by_codigo(codigo):
    """Busca una unidad por código."""
    return HcmUnidades.query.filter_by(codigo=codigo).first()


def agregar(unidades):
    """Añade una unidad a la transacción actual, sin confirmarla todavía."""
    db.session.add(unidades)


def commit():
    db.session.commit()


def rollback():
    db.session.rollback()
