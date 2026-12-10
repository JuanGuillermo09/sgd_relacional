import uuid

from sqlalchemy.exc import IntegrityError

from . import repositories
from .models import HcmUnidades


class CodigoDuplicado(Exception):
    """Ya existe una unidad con ese código."""


class UnidadNoEncontrada(Exception):
    """No existe una unidad con ese identificador."""


def _a_uuid(valor):
    """Convierte el identificador opcional del supervisor al tipo UUID de PostgreSQL."""
    return uuid.UUID(str(valor)) if valor else None


def listar_unidades_paginado(requested_page, records_per_page, search_text=""):
    """Solicita al repositorio una página filtrada de unidades."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )


def obtener_unidad(unidad_id):
    """Devuelve la unidad solicitada o lanza UnidadNoEncontrada."""
    unidad = repositories.get_by_id(unidad_id)
    if not unidad:
        raise UnidadNoEncontrada()
    return unidad


def _guardar_cambios():
    """Confirma la transacción y traduce la restricción única de código."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name == "uq_unidad_codigo":
            raise CodigoDuplicado() from error
        raise
    except Exception:
        repositories.rollback()
        raise


def crear_unidad(codigo, nombre, descripcion, id_supervisor, activo, usuario_id):
    """Crea una unidad después de comprobar el código y preparar auditoría."""
    if repositories.get_by_codigo(codigo):
        raise CodigoDuplicado()

    usuario = uuid.UUID(str(usuario_id))
    unidad = HcmUnidades(
        codigo=codigo,
        nombre=nombre,
        descripcion=descripcion or None,
        id_supervisor=_a_uuid(id_supervisor),
        activo=activo,
        created_user=usuario,
        updated_user=usuario,
    )

    repositories.agregar(unidad)
    _guardar_cambios()
    return unidad


def editar_unidad(
    unidad_id,
    codigo,
    nombre,
    descripcion,
    id_supervisor,
    activo,
    usuario_id,
):
    """Actualiza los datos y la auditoría de una unidad existente."""
    unidad = obtener_unidad(unidad_id)
    otra_unidad = repositories.get_by_codigo(codigo)
    if otra_unidad and otra_unidad.id_unidad != unidad_id:
        raise CodigoDuplicado()

    unidad.codigo = codigo
    unidad.nombre = nombre
    unidad.descripcion = descripcion or None
    unidad.id_supervisor = _a_uuid(id_supervisor)
    unidad.activo = activo
    unidad.updated_user = uuid.UUID(str(usuario_id))

    _guardar_cambios()
    return unidad
