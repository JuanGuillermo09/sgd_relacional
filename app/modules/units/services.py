import uuid

from sqlalchemy.exc import IntegrityError

from . import repositories
from .models import HcmUnidades


class CodigoDuplicado(Exception):
    """Ya existe una unidad con ese código."""


class UnidadNoEncontrada(Exception):
    """No existe una unidad con ese identificador."""


class LiderNoDisponible(Exception):
    """La persona elegida como líder no existe o no está activa."""


def _a_uuid(valor):
    """Convierte el identificador opcional del supervisor al tipo UUID de PostgreSQL."""
    if not valor:
        return None
    return valor if isinstance(valor, uuid.UUID) else uuid.UUID(str(valor))


def _validar_lider(id_supervisor, permitir_actual_id=None):
    """Valida el líder opcional: si viene, debe existir y estar activo."""
    lider_id = _a_uuid(id_supervisor)
    if lider_id is None:
        return None
    persona = repositories.get_persona(lider_id)
    if persona is None:
        raise LiderNoDisponible()
    if not persona.activo and lider_id != permitir_actual_id:
        raise LiderNoDisponible()
    return lider_id


def buscar_personas_activas(search_text=""):
    """Devuelve personas activas para el selector de líder de unidad."""
    return repositories.buscar_personas_activas(search_text)


def obtener_persona(persona_id):
    """Obtiene una persona por ID sin importar su estado o devuelve None."""
    if not persona_id:
        return None
    try:
        persona_uuid = _a_uuid(persona_id)
    except (TypeError, ValueError):
        return None
    return repositories.get_persona(persona_uuid)


def serializar_persona(persona):
    """Convierte una persona en los datos que consume el selector del frontend."""
    nombre = persona.nombre if persona.activo else f"{persona.nombre} (inactiva)"
    return {"id": str(persona.id_persona), "nombre": nombre}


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
        id_supervisor=_validar_lider(id_supervisor),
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
    unidad.id_supervisor = _validar_lider(id_supervisor, unidad.id_supervisor)
    unidad.activo = activo
    unidad.updated_user = uuid.UUID(str(usuario_id))

    _guardar_cambios()
    return unidad
