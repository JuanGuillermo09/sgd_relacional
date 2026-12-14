"""
REPOSITORIO (acceso a datos).

Qué va aquí:
    - Consultas y escrituras a la base de datos con SQLAlchemy (query, add,
      commit, rollback). Es lo ÚNICO que toca `db`.

Qué NO va aquí:
    - Lógica de negocio (validar claves, generar tokens, enviar correos).
    - Nada de HTTP (request, session, flash, redirect).
"""
from app.extensions import db
from app.models.usuarios import Usuario  # Importa el modelo principal de usuarios desde su ubicacion real.


def get_by_usuario(usuario):
    """Busca un usuario por su nombre de usuario (login). Devuelve None si no existe."""
    usuario = usuario.strip() if isinstance(usuario, str) else usuario
    return Usuario.query.filter(
        db.func.lower(Usuario.usuario) == str(usuario).lower()
    ).first()


def get_by_token_reset(token):
    """Busca el usuario que tiene este token de recuperación de clave."""
    return Usuario.query.filter_by(token_reset=token).first()


def guardar_token_reset(usuario, token, expira):
    """Guarda el token de recuperación y su fecha de expiración."""
    usuario.token_reset = token
    usuario.token_reset_expires_date = expira
    db.session.commit()


def actualizar_clave(usuario, clave_hash):
    """Guarda la nueva clave (ya cifrada) e invalida el token de recuperación."""
    usuario.clave = clave_hash
    usuario.token_reset = None
    usuario.token_reset_expires_date = None
    usuario.updated_user = usuario.id_usuario
    # updated_date lo actualiza el trigger trg_iam_usuarios_updated
    db.session.commit()


def rollback():
    """Deshace la transacción cuando algo falla al guardar."""
    db.session.rollback()
