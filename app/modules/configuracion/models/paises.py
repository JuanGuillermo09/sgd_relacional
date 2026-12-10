from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue

from app import db


class CfgPaises(db.Model):
    """Tabla de países, raíz de la jerarquía geográfica."""

    __tablename__ = 'cfg_paises'

    # Clave primaria
    id_pais = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # Nombre y códigos opcionales usados para identificar el país.
    nombre = db.Column(
        db.String(100),
        nullable=False
    )

    iso2 = db.Column(
        db.String(2),
        nullable=True
    )

    iso3 = db.Column(
        db.String(3),
        nullable=True
    )

    codigo = db.Column(
        db.String(3),
        nullable=True
    )

    codigo_telefonico = db.Column(
        db.String(6),
        nullable=True
    )

    bandera = db.Column(
        db.String(10),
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

    # Relación inversa: un país puede agrupar muchos departamentos.
    departamentos = db.relationship(
        "CfgDepartamentos",
        back_populates="pais"
    )

    # No se permite más de un registro con el mismo nombre.
    __table_args__ = (
        db.UniqueConstraint(
            'nombre',
            name='cfg_paises_nombre_key'
        ),
    )


    def __repr__(self):
        """Facilita reconocer el país en logs y sesiones de depuración."""
        return (
            f'<CfgPaises '
            f'{self.id_pais} - {self.nombre}>'
        )