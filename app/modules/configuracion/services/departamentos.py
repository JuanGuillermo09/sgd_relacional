import uuid

from sqlalchemy.exc import IntegrityError

from app.modules.configuracion.models.departamentos import CfgDepartamentos
from app.modules.configuracion.repositories import departamentos as repositories
from app.modules.configuracion.repositories import paises as paises_repository


class DepartamentoDuplicado(Exception):
    """Ya existe un departamento con ese nombre en el país seleccionado."""


class DepartamentoNoEncontrado(Exception):
    """No existe un departamento con ese identificador."""


def _opcional(valor):
    """Representa los campos opcionales vacíos como None en la base de datos."""
    return valor.strip() or None if valor else None


def listar_departamentos_paginado(
    requested_page,
    records_per_page,
    search_text="",
):
    """Delega búsqueda y paginación con los nombres esperados por el repositorio."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )


def listar_paises():
    """Devuelve solo países activos para el selector de departamento."""
    return paises_repository.listar_activos()


def buscar_paises(search_text="", limit=20):
    """Busca países activos para el selector con búsqueda del formulario."""
    return paises_repository.buscar_activos(search_text, limit)


def obtener_pais(pais_id):
    """Devuelve un país por ID o None cuando no existe."""
    return paises_repository.get_by_id(pais_id)



def obtener_departamento(departamento_id):
    """Busca un departamento o informa que el identificador no existe."""
    departamento = repositories.get_by_id(departamento_id)
    if not departamento:
        raise DepartamentoNoEncontrado()
    return departamento


def _guardar_cambios():
    """Confirma la transacción y convierte la restricción única en error de dominio."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name == "uq_departamento_pais_nombre":
            raise DepartamentoDuplicado() from error
        raise
    except Exception:
        repositories.rollback()
        raise


def crear_departamento(nombre, id_pais, codigo, activo, usuario_id):
    """Crea un departamento dentro de un país y añade datos de auditoría."""
    nombre = nombre.strip()
    id_pais = int(id_pais)
    if repositories.get_by_pais_y_nombre(id_pais, nombre):
        raise DepartamentoDuplicado()

    usuario = uuid.UUID(str(usuario_id))
    departamento = CfgDepartamentos(
        nombre=nombre,
        id_pais=id_pais,
        codigo=_opcional(codigo),
        activo=activo,
        created_user=usuario,
        updated_user=usuario,
    )

    repositories.agregar(departamento)
    _guardar_cambios()
    return departamento


def editar_departamento(
    departamento_id,
    nombre,
    id_pais,
    codigo,
    activo,
    usuario_id,
):
    """Actualiza datos y país del departamento, evitando nombres duplicados por país."""
    departamento = obtener_departamento(departamento_id)
    nombre = nombre.strip()
    id_pais = int(id_pais)
    otro_departamento = repositories.get_by_pais_y_nombre(id_pais, nombre)
    if (
        otro_departamento
        and otro_departamento.id_departamento != departamento_id
    ):
        raise DepartamentoDuplicado()

    departamento.nombre = nombre
    departamento.id_pais = id_pais
    departamento.codigo = _opcional(codigo)
    departamento.activo = activo
    departamento.updated_user = uuid.UUID(str(usuario_id))

    _guardar_cambios()
    return departamento
