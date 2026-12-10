import uuid


from sqlalchemy.dialects.postgresql import UUID

from app.extensions import db



class HcmCargos(db.Model):
    """Representa un cargo dentro de la organización."""

    __tablename__ = "hcm_cargos"

    # Clave primaria
    id_cargo = db.Column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4,
        server_default=db.text("gen_random_uuid()"),
    )

    # Nombre del cargo
    nombre = db.Column(
        db.String(100),
        nullable=False,
    )

    # Descripción del cargo
    descripcion = db.Column(
        db.Text,
        nullable=True,
    )

    id_nivel_contribucion = db.Column(
        db.BigInteger,
        db.ForeignKey(
            "hcm_nivel_contribucion.id_nivel_contribucion",
            name="fk_cargos_nivel_contribucion",
            onupdate="NO ACTION",
            ondelete="NO ACTION",
        ),
        nullable=True,
    )

    # Estado del cargo (activo o inactivo)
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


    nivel_contribucion = db.relationship(
        "HcmNivelContribucion",
        back_populates="cargos",
    )

        # El nombre puede repetirse en otro nivel de contribucion, pero no dentro del mismo.
    __table_args__ = (
        db.UniqueConstraint(
            'id_nivel_contribucion',
            'nombre',
            name='uq_cargos_nivel_contribucion_nombre'
        ),
        db.Index('idx_cargos_nivel_contribucion', 'id_nivel_contribucion'),
    )


    def __repr__(self):
        """Facilita reconocer el departamento en logs y depuración."""
        return (
            f'<HcmCargos '
            f'{self.id_cargo} - {self.nombre}>'
        )