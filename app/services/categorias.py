import uuid

from sqlalchemy.exc import IntegrityError

from app.modules.configuracion.models.categorias import CfgCategorias
from app.modules.configuracion.repositories import categorias as repositories


class CategoriaDuplicada(Exception):
    """Ya existe una categoría con ese nombre."""

class CategoriaNoEncontrada(Exception):
    """No existe una categoría con ese identificador."""

def _opcional(valor):
    """Convierte cadenas opcionales vacías en None."""
    return valor.strip() or None if valor else None

def listar_categorias_paginado(
    requested_page,
    records_per_page,
    search_text="",
):
    """Delega al repositorio la búsqueda y paginación de categorías."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )

def obtener_categoria(categoria_id):
    """Obtiene una categoría o informa que el registro no existe."""
    categoria = repositories.get_by_id(categoria_id)
    if not categoria:
        raise CategoriaNoEncontrada()
    return categoria

def _guardar_cambios():
    """Confirma los cambios y transforma la restricción única en error de dominio."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name == "cfg_categorias_nombre_key":
            raise CategoriaDuplicada() from error
        raise
    except Exception:
        repositories.rollback()
        raise


def crear_categoria(
    nombre,
    codigo,
    descripcion,
    activo,
    usuario_id,
):
    """Crea una nueva categoría y la guarda en la base de datos."""
    nombre = nombre.strip()
    if repositories.get_by_nombre(nombre):
        raise CategoriaDuplicada()

    usuario = uuid.UUID(str(usuario_id))
    categoria = CfgCategorias(
        nombre=nombre,
        codigo=_opcional(codigo),
        descripcion=_opcional(descripcion),
        activo=activo,
        created_user=usuario,
        updated_user=usuario,
    )
    repositories.agregar(categoria)
    _guardar_cambios()
    return categoria


def actualizar_categoria(
    categoria_id,
    nombre,
    codigo,
    descripcion,
    activo,
    usuario_id,
):
    """Actualiza una categoría existente."""
    categoria = obtener_categoria(categoria_id)
    nombre = nombre.strip()
    otra_categoria = repositories.get_by_nombre(nombre)
    if otra_categoria and otra_categoria.id_categoria != categoria_id:
        raise CategoriaDuplicada()

    categoria.nombre = nombre
    categoria.codigo = _opcional(codigo)
    categoria.descripcion = _opcional(descripcion)
    categoria.activo = activo
    categoria.updated_user = uuid.UUID(str(usuario_id))

    _guardar_cambios()
    return categoria
