import uuid

from sqlalchemy.exc import IntegrityError

from app.modules.configuracion.models.lista_valores import CfgListaValores
from app.modules.configuracion.repositories import lista_valores as repositories
from app.modules.configuracion.repositories import categorias as categorias_repository


class ValorDuplicado(Exception):
    """Ya existe un valor de la lista con ese nombre en la categoría seleccionada."""

class ValorNoEncontrado(Exception):
    """No existe un valor de la lista con ese identificador."""

def _opcional(valor):
    """Normaliza valores de texto opcionales antes de persistirlos."""
    return valor.strip() or None if valor else None

def listar_valores_paginado(
    requested_page,
    records_per_page,
    search_text="",
):
    """Delega al repositorio la búsqueda y paginación del catálogo."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )

def listar_categorias():
    """Devuelve categorías activas para el selector del formulario."""
    return categorias_repository.listar_activos()


def buscar_categorias(search_text="", limit=20):
    """Busca categorías activas para el selector con búsqueda."""
    return categorias_repository.buscar_activas(search_text, limit)


def obtener_categoria(categoria_id):
    """Devuelve una categoría por ID o None cuando no existe."""
    return categorias_repository.get_by_id(categoria_id)


def obtener_valor(valor_id):
    """Busca un valor de lista o lanza el error de dominio si falta."""
    valor = repositories.get_by_id(valor_id)
    if not valor:
        raise ValorNoEncontrado()
    return valor

def _guardar_cambios():
    """Confirma cambios y traduce una colisión de categoría-nombre."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name == "uq_lista_valores_categorias_nombre":
            raise ValorDuplicado() from error
        raise
    except Exception:
        repositories.rollback()
        raise

def crear_valor(
    nombre,
    id_categoria,
    codigo,
    descripcion,
    orden,
    activo,
    usuario_id,
):
    """Crea un nuevo valor de la lista y lo guarda en la base de datos."""
    nombre = nombre.strip()
    id_categoria = int(id_categoria)
    if repositories.get_by_categoria_y_nombre(id_categoria, nombre):
        raise ValorDuplicado()

    usuario = uuid.UUID(str(usuario_id))
    nuevo_valor = CfgListaValores(
        nombre=nombre,
        id_categoria=id_categoria,
        codigo=_opcional(codigo),
        descripcion=_opcional(descripcion),
        orden=orden,
        activo=activo,
        created_user=usuario,
        updated_user=usuario,
    )
    repositories.agregar(nuevo_valor)
    _guardar_cambios()
    return nuevo_valor

def editar_valor(
    valor_id,
    nombre,
    id_categoria,
    codigo,
    descripcion,
    orden,
    activo,
    usuario_id,
):
    """Edita un valor de la lista existente y guarda los cambios en la base de datos."""
    valor = obtener_valor(valor_id)
    nombre = nombre.strip()
    id_categoria = int(id_categoria)
    otro_valor = repositories.get_by_categoria_y_nombre(id_categoria, nombre)
    if otro_valor and otro_valor.id_valor != valor_id:
        raise ValorDuplicado()

    usuario = uuid.UUID(str(usuario_id))
    valor.nombre = nombre
    valor.id_categoria = id_categoria
    valor.codigo = _opcional(codigo)
    valor.descripcion = _opcional(descripcion)
    valor.orden = orden
    valor.activo = activo
    valor.updated_user = usuario

    _guardar_cambios()
    return valor
