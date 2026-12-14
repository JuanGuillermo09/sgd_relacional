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
from sqlalchemy.orm import joinedload

from app.extensions import db
from app.core.search import status_search_conditions
from app.modules.people.models import HcmPersonas

from .models import HcmUnidades


def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de unidades filtrada y ordenada."""
    query = HcmUnidades.query.options(joinedload(HcmUnidades.supervisor))
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            HcmUnidades.codigo.ilike(pattern),
            HcmUnidades.nombre.ilike(pattern),
            HcmUnidades.descripcion.ilike(pattern),
            cast(HcmUnidades.id_supervisor, String).ilike(pattern),
            HcmUnidades.supervisor.has(HcmPersonas.nombre.ilike(pattern)),
        ]
        filters.extend(status_search_conditions(HcmUnidades.activo, search_text))
        if search_text.strip().casefold() == "sin supervisor":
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


def buscar_personas_activas(search_text="", limit=20):
    """Busca personas activas por nombre para el selector de líder."""
    query = HcmPersonas.query.filter(HcmPersonas.activo.is_(True))
    search_text = (search_text or "").strip()
    if search_text:
        query = query.filter(HcmPersonas.nombre.ilike(f"%{search_text}%"))
    return (
        query.order_by(HcmPersonas.nombre.asc(), HcmPersonas.id_persona.asc())
        .limit(max(1, min(int(limit or 20), 50)))
        .all()
    )


def get_persona(persona_id):
    """Busca una persona por UUID sin filtrar su estado."""
    return db.session.get(HcmPersonas, persona_id)


def agregar(unidades):
    """Añade una unidad a la transacción actual, sin confirmarla todavía."""
    db.session.add(unidades)


def commit():
    db.session.commit()


def rollback():
    db.session.rollback()
