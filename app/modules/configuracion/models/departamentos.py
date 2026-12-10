from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue

from app import db


class CfgDepartamentos(db.Model):
    """Representa un departamento perteneciente a un país."""

    __tablename__ = 'cfg_departamentos'

    # Clave primaria
    id_departamento = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # La clave foránea establece la pertenencia obligatoria a un país.
    id_pais = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'cfg_paises.id_pais',
            name='fk_depto_pais',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=False
    )

    # Datos propios y estado operativo del departamento.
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

    # Relaciones para recorrer el país padre y las ciudades hijas.
    pais = db.relationship(
        "CfgPaises",
        back_populates="departamentos"
    )

    ciudades = db.relationship(
        "CfgCiudades",
        back_populates="departamento"
    )

    # El nombre puede repetirse en otro país, pero no dentro del mismo.
    __table_args__ = (
        db.UniqueConstraint(
            'id_pais',
            'nombre',
            name='uq_departamento_pais_nombre'
        ),
        db.Index('idx_deptos_pais', 'id_pais'),
    )


    def __repr__(self):
        """Facilita reconocer el departamento en logs y depuración."""
        return (
            f'<CfgDepartamentos '
            f'{self.id_departamento} - {self.nombre}>'
    )