"""Consultas y escrituras de la tabla de personas."""
from sqlalchemy import String, cast, or_
from sqlalchemy.orm import joinedload

from app.core.search import status_search_conditions
from app.extensions import db
from app.modules.configuracion.models.categorias import CfgCategorias
from app.modules.configuracion.models.ciudades import CfgCiudades
from app.modules.configuracion.models.departamentos import CfgDepartamentos
from app.modules.configuracion.models.lista_valores import CfgListaValores

from .models import HcmPersonas


def listar_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve personas paginadas, filtrando también por ciudad y catálogos."""
    query = HcmPersonas.query.options(
        joinedload(HcmPersonas.ciudad_nacimiento).joinedload(
            CfgCiudades.departamento
        ),
        joinedload(HcmPersonas.genero_rel),
        joinedload(HcmPersonas.gs_rh_rel),
        joinedload(HcmPersonas.estado_civil_rel),
    )
    if search_text:
        pattern = f"%{search_text}%"
        filters = [
            HcmPersonas.nombre.ilike(pattern),
            HcmPersonas.p_nombre.ilike(pattern),
            HcmPersonas.s_nombre.ilike(pattern),
            HcmPersonas.p_apellido.ilike(pattern),
            HcmPersonas.s_apellido.ilike(pattern),
            cast(HcmPersonas.f_nacimiento, String).ilike(pattern),
            HcmPersonas.ciudad_nacimiento.has(
                CfgCiudades.nombre.ilike(pattern)
            ),
            HcmPersonas.ciudad_nacimiento.has(
                CfgCiudades.departamento.has(
                    CfgDepartamentos.nombre.ilike(pattern)
                )
            ),
            HcmPersonas.genero_rel.has(CfgListaValores.nombre.ilike(pattern)),
            HcmPersonas.gs_rh_rel.has(CfgListaValores.nombre.ilike(pattern)),
            HcmPersonas.estado_civil_rel.has(
                CfgListaValores.nombre.ilike(pattern)
            ),
        ]
        filters.extend(status_search_conditions(HcmPersonas.activo, search_text))
        normalized_query = search_text.strip().casefold()
        if normalized_query in {"sin ciudad", "sin ciudad de nacimiento"}:
            filters.append(HcmPersonas.l_nacimiento.is_(None))
        query = query.filter(or_(*filters))

    return query.order_by(
        HcmPersonas.p_apellido.asc(),
        HcmPersonas.p_nombre.asc(),
        HcmPersonas.id_persona.asc(),
    ).paginate(page=requested_page, per_page=records_per_page)


def get_by_id(persona_id):
    """Busca una persona por su UUID."""
    return db.session.get(HcmPersonas, persona_id)


def listar_ciudades(include_id=None):
    """Obtiene ciudades activas y, al editar, conserva la ciudad actual."""
    query = CfgCiudades.query.join(CfgDepartamentos)
    if include_id is None:
        query = query.filter(CfgCiudades.activo.is_(True))
    else:
        query = query.filter(
            or_(
                CfgCiudades.activo.is_(True),
                CfgCiudades.id_ciudad == include_id,
            )
        )
    return query.order_by(
        CfgDepartamentos.nombre.asc(),
        CfgCiudades.nombre.asc(),
    ).all()


def listar_valores_catalogo(codigo_categoria, include_id=None):
    """Obtiene valores activos de una categoría y conserva el valor actual."""
    query = (
        CfgListaValores.query
        .join(CfgCategorias)
        .filter(
            CfgCategorias.codigo == codigo_categoria,
            CfgCategorias.activo.is_(True),
        )
    )
    if include_id is None:
        query = query.filter(CfgListaValores.activo.is_(True))
    else:
        query = query.filter(
            or_(
                CfgListaValores.activo.is_(True),
                CfgListaValores.id_valor == include_id,
            )
        )
    return query.order_by(
        CfgListaValores.orden.asc().nullslast(),
        CfgListaValores.nombre.asc(),
    ).all()


def agregar(persona):
    """Añade una persona a la transacción actual."""
    db.session.add(persona)


def commit():
    db.session.commit()


def rollback():
    db.session.rollback()
