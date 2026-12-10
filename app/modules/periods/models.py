
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue

from app import db


class SgdPeriodoEvaluaciones(db.Model):
    """Representa el rango de fechas y el estado de un periodo de evaluación."""

    __tablename__ = 'sgd_periodo_evaluaciones'

    # Clave primaria
    id_periodo_evaluaciones = db.Column(
        db.Integer,
        primary_key=True,
        autoincrement=True
    )

    # Información del período
    nombre = db.Column(
        db.String(100),
        nullable=False,
        unique=True
    )

    fecha_inicio = db.Column(
        db.Date,
        nullable=False
    )

    fecha_fin = db.Column(
        db.Date,
        nullable=False
    )

    activo = db.Column(
        db.Boolean,
        nullable=False,
        default=True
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


    # Restricciones
    __table_args__ = (
        db.CheckConstraint(
            'fecha_fin >= fecha_inicio',
            name='sgd_periodo_fechas_check'
        ),
    )

    def __repr__(self):
        return (
            f'<SgdPeriodoEvaluaciones '
            f'{self.id_periodo_evaluaciones} - {self.nombre}>'
        )
