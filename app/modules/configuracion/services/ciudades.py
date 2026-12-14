import uuid

from sqlalchemy.exc import IntegrityError

from app.modules.configuracion.models.ciudades import CfgCiudades
from app.modules.configuracion.repositories import ciudades as repositories
from app.modules.configuracion.repositories import departamentos as departamento_repositories


class CiudadDuplicada(Exception):
    """Ya existe una ciudad con ese nombre en el departamento seleccionado."""


class CiudadNoEncontrada(Exception):
    """No existe una ciudad con ese identificador."""


def _opcional(valor):
    """Normaliza textos opcionales antes de crear o editar."""
    return valor.strip() or None if valor else None


def listar_ciudades_paginado(requested_page, records_per_page, search_text=""):
    """Entrega al repositorio los filtros de búsqueda y paginación."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )


def listar_departamentos():
    """Carga departamentos activos para el selector de ciudad."""
    return departamento_repositories.listar_activos()


def buscar_departamentos(search_text="", limit=20):
    """Busca departamentos activos para el selector con búsqueda."""
    return departamento_repositories.buscar_activos(search_text, limit)


def obtener_departamento(departamento_id):
    """Devuelve un departamento por ID o None cuando no existe."""
    return departamento_repositories.get_by_id(departamento_id)



def obtener_ciudad(ciudad_id):
    """Busca una ciudad por ID o lanza el error de dominio correspondiente."""
    ciudad = repositories.get_by_id(ciudad_id)
    if not ciudad:
        raise CiudadNoEncontrada()
    return ciudad


def _guardar_cambios():
    """Confirma la operación y traduce violaciones de unicidad a CiudadDuplicada."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name == "uq_ciudad_depto_nombre":
            raise CiudadDuplicada() from error
        raise
    except Exception:
        repositories.rollback()
        raise


def crear_ciudad(nombre, id_departamento, codigo, activo, usuario_id):
    """Crea una ciudad asociada a un departamento y registra al actor."""
    nombre = nombre.strip()
    id_departamento = int(id_departamento)
    if repositories.get_by_departamento_y_nombre(id_departamento, nombre):
        raise CiudadDuplicada()

    usuario = uuid.UUID(str(usuario_id))
    ciudad = CfgCiudades(
        nombre=nombre,
        id_departamento=id_departamento,
        codigo=_opcional(codigo),
        activo=activo,
        created_user=usuario,
        updated_user=usuario,
    )
    repositories.agregar(ciudad)
    _guardar_cambios()
    return ciudad


def editar_ciudad(
    ciudad_id,
    nombre,
    id_departamento,
    codigo,
    activo,
    usuario_id,
):
    """Edita una ciudad y valida su unicidad dentro del departamento."""
    ciudad = obtener_ciudad(ciudad_id)
    nombre = nombre.strip()
    id_departamento = int(id_departamento)
    otra_ciudad = repositories.get_by_departamento_y_nombre(id_departamento, nombre)
    if (
        otra_ciudad
        and otra_ciudad.id_ciudad != ciudad_id
    ):
        raise CiudadDuplicada()

    ciudad.nombre = nombre
    ciudad.id_departamento = id_departamento
    ciudad.codigo = _opcional(codigo)
    ciudad.activo = activo
    ciudad.updated_user = uuid.UUID(str(usuario_id))

    _guardar_cambios()
    return ciudad
