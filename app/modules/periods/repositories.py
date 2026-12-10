"""
REPOSITORIO (acceso a datos) del módulo periods.

Qué va aquí:
    - Consultas y escrituras a la base de datos con SQLAlchemy.
      Es lo ÚNICO que toca `db`.

Qué NO va aquí:
    - Reglas de negocio (validar fechas, qué periodo queda activo).
    - Nada de HTTP (flash, redirect, render_template, abort).
"""
from sqlalchemy import String, cast, or_

from app.extensions import db
from app.core.search import status_search_conditions

from .models import SgdPeriodoEvaluaciones


def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve una página de periodos filtrada y ordenada."""
    query = SgdPeriodoEvaluaciones.query
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            SgdPeriodoEvaluaciones.nombre.ilike(pattern),
            cast(SgdPeriodoEvaluaciones.fecha_inicio, String).ilike(pattern),
            cast(SgdPeriodoEvaluaciones.fecha_fin, String).ilike(pattern),
        ]
        filters.extend(
            status_search_conditions(
                SgdPeriodoEvaluaciones.activo,
                search_text,
            )
        )
        query = query.filter(or_(*filters))

    return query.order_by(
        SgdPeriodoEvaluaciones.nombre.desc(),
        SgdPeriodoEvaluaciones.id_periodo_evaluaciones.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)


def get_by_id(period_id):
    """Busca un periodo por su id; devuelve None si no existe."""
    return db.session.get(SgdPeriodoEvaluaciones, period_id)


def desactivar_todos():
    """Marca como inactivos todos los periodos que estén activos."""
    db.session.query(SgdPeriodoEvaluaciones).filter_by(activo=True).update(
        {SgdPeriodoEvaluaciones.activo: False},
        synchronize_session=False,
    )


def agregar(periodo):
    """Añade un periodo a la transacción actual, sin confirmarla todavía."""
    db.session.add(periodo)


def commit():
    db.session.commit()


def rollback():
    db.session.rollback()
