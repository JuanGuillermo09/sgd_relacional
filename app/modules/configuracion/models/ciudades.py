from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue

from app import db


class CfgCiudades(db.Model):
    """Representa una ciudad asociada a un departamento."""

    __tablename__ = 'cfg_ciudades'

    # Clave primaria
    id_ciudad = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # Toda ciudad debe pertenecer a un departamento válido.
    id_departamento = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'cfg_departamentos.id_departamento',
            name='fk_ciudad_depto',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=False
    )

    # Datos propios y estado operativo de la ciudad.
    nombre = db.Column(
        db.String(100),
        nullable=False
    )

    codigo = db.Column(
        db.String(5),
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

    # Permite navegar desde la ciudad hasta su departamento padre.
    departamento = db.relationship(
        "CfgDepartamentos",
        back_populates="ciudades"
    )

    personas_nacidas = db.relationship(
        "HcmPersonas",
        back_populates="ciudad_nacimiento"
    )

    # El nombre se valida dentro del departamento, no a nivel nacional.
    __table_args__ = (
        db.UniqueConstraint(
            'id_departamento',
            'nombre',
            name='uq_ciudad_depto_nombre'
        ),
        db.Index('idx_ciudades_depto', 'id_departamento'),
    )

    def __repr__(self):
        """Facilita reconocer la ciudad en logs y depuración."""
        return (
            f'<CfgCiudades '
            f'{self.id_ciudad} - {self.nombre}>'
    )