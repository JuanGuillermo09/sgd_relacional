from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue

from app import db


class HcmNivelContribucion(db.Model):
    """Representa un nivel de contribución dentro de la organización."""

    __tablename__ = 'cfg_nivel_contribucion'

    # Clave primaria
    id_nivel_contribucion = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # Datos propios y estado operativo del nivel de contribución.
    nombre = db.Column(
        db.String(100),
        nullable=False
    )

    descripcion = db.Column(
        db.Text,
        nullable=True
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


    cargos = db.relationship(
        "HcmCargos",
        back_populates="nivel_contribucion",
    )

    contratos = db.relationship(
        "HcmContratos",
        back_populates="nivel_contribucion",
    )

    __table_args__ = (
        db.UniqueConstraint(
            "nombre",
            name="uq_nivel_contribucion_nombre"
        ),
    )




    def __repr__(self):
        """Facilita reconocer el nivel de contribución en logs y sesiones de depuración."""
        return (
            f'<HcmNivelContribucion '
            f'{self.id_nivel_contribucion} - {self.nombre}>'
        )