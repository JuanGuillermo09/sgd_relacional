import uuid

from sqlalchemy.exc import IntegrityError

from app.modules.configuracion.models.paises import CfgPaises
from app.modules.configuracion.repositories import paises as repositories


class PaisDuplicado(Exception):
    """Ya existe un país con ese nombre."""


class PaisNoEncontrado(Exception):
    """No existe un país con ese identificador."""


def _opcional(valor):
    """Convierte una entrada opcional vacía en None antes de guardarla."""
    return valor.strip() or None if valor else None


def listar_paises():
    """Devuelve el catálogo completo para los flujos que requieren todos los países."""
    return repositories.listar()

def listar_paises_paginado(requested_page, records_per_page, search_text=""):
    """Delega al repositorio el filtrado y la paginación del listado."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )


def obtener_pais(pais_id):
    """Busca un país y lanza un error de dominio si no existe."""
    pais = repositories.get_by_id(pais_id)
    if not pais:
        raise PaisNoEncontrado()
    return pais


def _guardar_cambios():
    """Confirma la transacción y traduce duplicados a una excepción de país."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name == "cfg_paises_nombre_key":
            raise PaisDuplicado() from error
        raise
    except Exception:
        repositories.rollback()
        raise


def crear_pais(
    nombre,
    iso2,
    iso3,
    codigo,
    codigo_telefonico,
    bandera,
    activo,
    usuario_id,
):
    """Crea un país, normaliza campos opcionales y registra auditoría."""
    nombre = nombre.strip()
    if repositories.get_by_nombre(nombre):
        raise PaisDuplicado()

    usuario = uuid.UUID(str(usuario_id))
    pais = CfgPaises(
        nombre=nombre,
        iso2=_opcional(iso2),
        iso3=_opcional(iso3),
        codigo=_opcional(codigo),
        codigo_telefonico=_opcional(codigo_telefonico),
        bandera=_opcional(bandera),
        activo=activo,
        created_user=usuario,
        updated_user=usuario,
    )

    repositories.agregar(pais)
    _guardar_cambios()
    return pais


def editar_pais(
    pais_id,
    nombre,
    iso2,
    iso3,
    codigo,
    codigo_telefonico,
    bandera,
    activo,
    usuario_id,
):
    """Actualiza los datos del país y registra quién hizo el cambio."""
    pais = obtener_pais(pais_id)
    nombre = nombre.strip()
    otro_pais = repositories.get_by_nombre(nombre)
    if otro_pais and otro_pais.id_pais != pais_id:
        raise PaisDuplicado()

    pais.nombre = nombre
    pais.iso2 = _opcional(iso2)
    pais.iso3 = _opcional(iso3)
    pais.codigo = _opcional(codigo)
    pais.codigo_telefonico = _opcional(codigo_telefonico)
    pais.bandera = _opcional(bandera)
    pais.activo = activo
    pais.updated_user = uuid.UUID(str(usuario_id))

    _guardar_cambios()
    return pais
