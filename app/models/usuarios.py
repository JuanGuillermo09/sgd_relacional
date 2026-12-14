import uuid

from flask_login import UserMixin
from sqlalchemy.dialects.postgresql import UUID

from app.extensions import db


class IamUsuarios(UserMixin, db.Model):
    """Usuario IAM, sus credenciales, estado y tokens temporales de acceso."""

    __tablename__ = "iam_usuarios"

    # Clave primaria
    id_usuario = db.Column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4,
        server_default=db.text("gen_random_uuid()"),
    )

    # Credenciales
    usuario = db.Column(
        db.String(100),
        nullable=False,
        unique=True,
    )

    clave = db.Column(
        db.Text,
        nullable=False,
    )

    # Información del usuario
    nombre = db.Column(
        db.String(100),
        nullable=False,
    )

    correo = db.Column(
        db.String(100),
        nullable=False,
        unique=True,
    )

    imagen = db.Column(
        db.Text,
        nullable=False,
        default="avatar/avatar.png",
        server_default=db.text("'avatar/avatar.png'"),
    )

    # Relación con la persona (FK a hcm_personas.id_persona en la BD)
    id_persona = db.Column(
        UUID(as_uuid=True),
        db.ForeignKey("hcm_personas.id_persona"),
        nullable=True,
    )

    # Tokens de activación y de recuperación de clave
    token_activation = db.Column(db.Text)

    token_activation_expires_date = db.Column(db.DateTime)

    token_reset = db.Column(db.Text)

    token_reset_expires_date = db.Column(db.DateTime)

    activo = db.Column(
        db.Boolean,
        nullable=False,
        default=True,
        server_default=db.text("true"),
    )

    # Auditoría
    created_user = db.Column(
        UUID(as_uuid=True),
        nullable=False,
    )

    created_date = db.Column(
        db.DateTime,
        nullable=False,
        server_default=db.func.now(),
    )

    updated_user = db.Column(
        UUID(as_uuid=True),
        nullable=False,
    )

    updated_date = db.Column(
        db.DateTime,
        nullable=False,
        server_default=db.func.now(),
    )

    usuario_roles = db.relationship(
        "IamUsuarioRol",
        back_populates="usuario",
    )
    persona = db.relationship(
        "HcmPersonas",
        foreign_keys=[id_persona],
    )

    # La persona solo puede estar asociada a un usuario.
    __table_args__ = (
        db.UniqueConstraint("id_persona", name="uq_usuarios_persona"),
    )

    def get_id(self):
        """Entrega el UUID como texto, formato requerido por Flask-Login."""
        # Flask-Login exige un str; el id es un UUID
        return str(self.id_usuario)

    def __repr__(self):
        return f"<IamUsuarios {self.id_usuario} - {self.usuario}>"


# Alias: auth y create_app importan "Usuario"
Usuario = IamUsuarios