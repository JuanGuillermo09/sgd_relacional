from app import db
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue


class HcmUnidades(db.Model):
    """Representa una unidad organizacional y su supervisor opcional."""

    __tablename__ = 'hcm_unidades'

    # Clave primaria
    id_unidad = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # Información de la unidad
    codigo = db.Column(
        db.String(50),
        nullable=False
    )

    nombre = db.Column(
        db.String(100),
        nullable=False
    )

    descripcion = db.Column(
        db.Text,
        nullable=True
    )

    id_supervisor = db.Column(
        UUID(as_uuid=True),
        db.ForeignKey(
            'hcm_personas.id_persona',
            name='fk_unidad_supervisor',
            onupdate='NO ACTION',
            ondelete='NO ACTION'
        ),
        nullable=True
    )

    activo = db.Column(
        db.Boolean,
        nullable=False,
        default=True,
        server_default=db.text('true')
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

    # Relación con la persona asignada como líder (opcional).
    supervisor = db.relationship(
        "HcmPersonas",
        primaryjoin="HcmUnidades.id_supervisor == HcmPersonas.id_persona",
        foreign_keys=[id_supervisor],
    )

    # Restricciones e índices
    __table_args__ = (
        db.PrimaryKeyConstraint(
            'id_unidad',
            name='hcm_unidades_pkey'
        ),
        db.UniqueConstraint(
            'codigo',
            name='uq_unidad_codigo'
        ),
        db.Index(
            'idx_unidades_supervisor',
            'id_supervisor'
        ),
        {'schema': 'public'},
    )

    def __repr__(self):
        return (
            f'<HcmUnidades '
            f'{self.id_unidad} - {self.nombre}>'
        )
