"""
SERVICIOS (lógica de negocio) del módulo periods.

Qué va aquí:
    - Las reglas: la fecha final no puede ser anterior a la inicial, al crear
      un periodo los demás quedan inactivos, el nombre no se puede repetir.
    - Los datos de auditoría (quién y cuándo creó o editó).
    - Usa repositories.py para leer y guardar.

Qué NO va aquí:
    - Nada de HTTP: ni flash, ni redirect, ni render_template, ni session.
      Los servicios devuelven datos o lanzan excepciones; routes.py decide
      qué mostrarle al usuario.
"""
import uuid
from datetime import datetime

from sqlalchemy.exc import IntegrityError

from . import repositories
from .models import SgdPeriodoEvaluaciones


# ---------------------------------------------------------------------
# Excepciones propias (routes.py las captura y muestra el mensaje)
# ---------------------------------------------------------------------
class FechasInvalidas(Exception):
    """La fecha final es anterior a la fecha inicial."""


class NombreDuplicado(Exception):
    """Ya existe un periodo con ese nombre."""


class PeriodoNoEncontrado(Exception):
    """No existe un periodo con ese id."""


def _validar_fechas(fecha_inicio, fecha_fin):
    """Rechaza rangos invertidos antes de intentar guardar en la base de datos."""
    if fecha_fin < fecha_inicio:
        raise FechasInvalidas()


def _a_uuid(usuario_id):
    """El id de usuario llega como str desde la sesión; la BD espera uuid."""
    return uuid.UUID(str(usuario_id))


# ---------------------------------------------------------------------
# Consultas usadas por las rutas del módulo.
# ---------------------------------------------------------------------
def listar_periodos_paginado(requested_page, records_per_page, search_text=""):
    """Devuelve el resultado paginado del repositorio."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )


def obtener_periodo(period_id):
    """Devuelve el periodo o lanza PeriodoNoEncontrado."""
    periodo = repositories.get_by_id(period_id)
    if not periodo:
        raise PeriodoNoEncontrado()
    return periodo


# ---------------------------------------------------------------------
# Crear / editar
# ---------------------------------------------------------------------
def crear_periodo(nombre, fecha_inicio, fecha_fin, usuario_id):
    """
    Crea un periodo activo y desactiva los demás (solo uno activo a la vez).
    Todo ocurre en una sola transacción: si algo falla, no cambia nada.
    """
    _validar_fechas(fecha_inicio, fecha_fin)

    usuario = _a_uuid(usuario_id)
    ahora = datetime.now()
    periodo = SgdPeriodoEvaluaciones(
        nombre=nombre,
        fecha_inicio=fecha_inicio,
        fecha_fin=fecha_fin,
        activo=True,
        created_user=usuario,
        created_date=ahora,
        updated_user=usuario,
        updated_date=ahora,
    )

    try:
        # La desactivación y la inserción quedan dentro de una sola transacción.
        repositories.desactivar_todos()
        repositories.agregar(periodo)
        repositories.commit()
    except IntegrityError as e:
        repositories.rollback()
        raise NombreDuplicado() from e
    except Exception:
        repositories.rollback()
        raise
    return periodo


def editar_periodo(period_id, nombre, fecha_inicio, fecha_fin, usuario_id):
    """Actualiza nombre y fechas de un periodo existente."""
    periodo = obtener_periodo(period_id)
    _validar_fechas(fecha_inicio, fecha_fin)

    periodo.nombre = nombre
    periodo.fecha_inicio = fecha_inicio
    periodo.fecha_fin = fecha_fin
    periodo.updated_user = _a_uuid(usuario_id)
    periodo.updated_date = datetime.now()

    try:
        # Una colisión en el nombre se traduce a una excepción de dominio.
        repositories.commit()
    except IntegrityError as e:
        repositories.rollback()
        raise NombreDuplicado() from e
    except Exception:
        repositories.rollback()
        raise
    return periodo
