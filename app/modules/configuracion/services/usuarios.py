import uuid

from flask import current_app
from sqlalchemy.exc import IntegrityError
from werkzeug.security import generate_password_hash

from app.models.usuarios import IamUsuarios
from app.modules.configuracion.repositories import usuarios as repositories
from app.services import asignacion_roles as role_services


class UsuarioDuplicado(Exception):
    """Ya existe un usuario con ese nombre de usuario o correo."""

class PersonaYaTieneUsuario(Exception):
    """La persona seleccionada ya esta asociada a otro usuario."""

    def __init__(self, usuario):
        self.usuario = usuario
        super().__init__(usuario)

class UsuarioNoEncontrado(Exception):
    """No existe un usuario con ese identificador."""

class PersonaNoDisponible(Exception):
    """La persona seleccionada no existe o no está activa."""

def _opcional(valor):
    """Normaliza campos opcionales antes de persistirlos."""
    return valor.strip() or None if valor else None


def _texto(valor):
    """Quita espacios accidentales de los datos escritos por el usuario."""
    return valor.strip() if isinstance(valor, str) else valor


def _correo(valor):
    """Normaliza el correo para compararlo sin distinguir mayúsculas."""
    return _texto(valor).lower() if isinstance(valor, str) else valor

def listar_usuarios_paginado(requested_page, records_per_page, search_text=""):
    """Obtiene una página de usuarios filtrada por nombre, usuario o correo."""
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )

def obtener_usuario(usuario_id):
    """Busca un usuario por ID o lanza el error de dominio correspondiente."""
    usuario = repositories.get_by_id(usuario_id)
    if not usuario:
        raise UsuarioNoEncontrado()
    return usuario

def listar_personas_activas(include_id=None):
    """Devuelve personas activas y, al editar, conserva la relación actual."""
    return repositories.listar_personas_activas(include_id)


def hay_personas_activas():
    """Indica si el formulario puede ofrecer personas para asociar."""
    return repositories.hay_personas_activas()


def buscar_personas_activas(search_text=""):
    """Devuelve hasta 20 personas activas que coincidan con la búsqueda."""
    return repositories.buscar_personas_activas(search_text)


def obtener_persona(persona_id):
    """Obtiene una persona por ID sin importar su estado o devuelve None."""
    if not persona_id:
        return None
    try:
        persona_uuid = (
            persona_id
            if isinstance(persona_id, uuid.UUID)
            else uuid.UUID(str(persona_id))
        )
    except (TypeError, ValueError):
        return None
    return repositories.get_persona(persona_uuid)


def serializar_persona(persona):
    """Convierte una persona en los datos que consume el selector del frontend."""
    return {
        "id": str(persona.id_persona),
        "nombre": persona.nombre,
    }

def _guardar_cambios(persona_id=None):
    """Confirma la operación y traduce violaciones de unicidad a errores de dominio."""
    try:
        repositories.commit()
    except IntegrityError as error:
        repositories.rollback()
        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None,
        )
        if constraint_name in (
            "uq_usuario_nombre",
            "uq_usuario_correo",
            "iam_usuarios_usuario_key",
            "iam_usuarios_correo_key",
        ):
            raise UsuarioDuplicado() from error
        if constraint_name == "uq_usuarios_persona" and persona_id:
            usuario_asociado = repositories.get_by_persona(persona_id)
            if usuario_asociado:
                raise PersonaYaTieneUsuario(usuario_asociado.usuario) from error
        raise
    except Exception:
        repositories.rollback()
        raise

def crear_usuario(nombre, usuario, correo, clave, activo, usuario_id, id_persona=None):
    """Crea un usuario con el avatar predeterminado y sin asignar roles."""
    nombre = _texto(nombre)
    usuario = _texto(usuario)
    correo = _correo(correo)

    if repositories.get_by_usuario(usuario) or repositories.get_by_correo(correo):
        raise UsuarioDuplicado()

    persona_uuid = uuid.UUID(str(id_persona)) if id_persona else None
    if persona_uuid:
        persona = repositories.get_persona_activa(persona_uuid)
        if not persona:
            raise PersonaNoDisponible()
        usuario_asociado = repositories.get_by_persona(persona_uuid)
        if usuario_asociado:
            raise PersonaYaTieneUsuario(usuario_asociado.usuario)
        nombre = persona.nombre

    nuevo_usuario = IamUsuarios(
        usuario=usuario,
        clave=generate_password_hash(clave),
        nombre=nombre,
        correo=correo,
        imagen="avatar/avatar.png",
        id_persona=persona_uuid,
        activo=activo,
        created_user=uuid.UUID(str(usuario_id)),
        updated_user=uuid.UUID(str(usuario_id)),
    )
    repositories.agregar(nuevo_usuario)
    _guardar_cambios(persona_uuid)
    return nuevo_usuario


def editar_usuario(
    usuario_id,
    nombre,
    usuario,
    correo,
    imagen,
    activo,
    roles,
    actor_id,
    id_persona=None,
    clave=None,
):
    """Edita un usuario, su asociación personal y sus roles en una transacción."""
    nombre = _texto(nombre)
    usuario = _texto(usuario)
    correo = _correo(correo)
    usuario_obj = obtener_usuario(usuario_id)
    otro_usuario = repositories.get_by_usuario(usuario)
    otro_correo = repositories.get_by_correo(correo)
    if (
        (otro_usuario and otro_usuario.id_usuario != usuario_id)
        or (otro_correo and otro_correo.id_usuario != usuario_id)
    ):
        raise UsuarioDuplicado()

    persona_uuid = uuid.UUID(str(id_persona)) if id_persona else None
    persona = None
    if persona_uuid:
        persona = repositories.get_persona_activa(persona_uuid)
        if not persona and persona_uuid == usuario_obj.id_persona:
            persona = repositories.get_persona(persona_uuid)
        if not persona:
            raise PersonaNoDisponible()
        usuario_asociado = repositories.get_by_persona(
            persona_uuid,
            exclude_usuario_id=usuario_obj.id_usuario,
        )
        if usuario_asociado:
            raise PersonaYaTieneUsuario(usuario_asociado.usuario)
        nombre = persona.nombre

    usuario_obj.nombre = nombre
    usuario_obj.usuario = usuario
    usuario_obj.correo = correo
    usuario_obj.id_persona = persona_uuid
    if imagen:
        usuario_obj.imagen = imagen
    if clave:
        usuario_obj.clave = generate_password_hash(clave)
    usuario_obj.activo = activo
    usuario_obj.updated_user = uuid.UUID(str(actor_id))
    try:
        role_services.asignar_roles_a_usuario(
            usuario_id,
            roles,
            actor_id,
            commit=False,
        )
        _guardar_cambios(persona_uuid)
    except Exception:
        repositories.rollback()
        raise
    return usuario_obj
