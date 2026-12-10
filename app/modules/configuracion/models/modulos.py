from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue

from app import db


# =====================================================
# Modelo: IamModulos
# =====================================================
class IamModulos(db.Model):
    """Representa los módulos de Flask que pueden tener permisos propios."""

    __tablename__ = 'iam_modulos'

    # Clave primaria
    id_modulo = db.Column(
        'id_modulos',
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # Identificación visible y endpoint usado para relacionar el registro con Flask.
    nombre = db.Column(
        db.String(100),
        nullable=False
    )

    descripcion = db.Column(
        db.String(100),
        nullable=True
    )

    icono = db.Column(
        db.Text,
        nullable=True
    )

    endpoint = db.Column(
        db.String(50),
        nullable=False
    )

    activo = db.Column(
        db.Boolean,
        nullable=False,
        default=True,
        server_default=db.text("true")
    )

    # Auditoría
    created_user = db.Column(
        UUID(as_uuid=True),
        nullable=False
    )

    created_date = db.Column(
        db.DateTime,
        nullable=False,
        server_default=db.func.now()
    )

    updated_user = db.Column(
        UUID(as_uuid=True),
        nullable=False
    )

    updated_date = db.Column(
        db.DateTime,
        nullable=False,
        server_default=db.func.now(),
        server_onupdate=FetchedValue()
    )

    # Un módulo agrupa las acciones que se pueden asignar a los roles.
    permisos = db.relationship(
        'IamPermisos',
        back_populates='modulo',
    )

    # Evita registrar dos veces el mismo nombre asociado al mismo endpoint.
    __table_args__ = (
        db.UniqueConstraint(
            'nombre',
            'endpoint',
            name='uq_modulos_nombre_endpoint'
        ),
    )

    def __repr__(self):
        """Facilita identificar un módulo al inspeccionarlo en logs o consola."""
        return (
            f'<IamModulos '
            f'{self.id_modulo} - {self.nombre}>'
        )
