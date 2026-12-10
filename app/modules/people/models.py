import uuid

from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue
from app.modules.configuracion.models.ciudades import CfgCiudades


from app import db


class HcmPersonas(db.Model):
    """Representa una persona en el sistema."""

    __tablename__ = 'hcm_personas'

    # Clave primaria
    id_persona = db.Column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4,
        server_default=db.text("gen_random_uuid()"),
    )

    nombre = db.Column(
        db.String(100),
        nullable=False
    )

    # Datos propios de la persona.
    p_nombre = db.Column(
        db.String(25),
        nullable=False
    )

    s_nombre = db.Column(
        db.String(25),
        nullable=True
    )

    p_apellido = db.Column(
        db.String(25),
        nullable=False
    )

    s_apellido = db.Column(
        db.String(25),
        nullable=True
    )

    f_nacimiento = db.Column(
        db.Date,
        nullable=True
    )

    l_nacimiento = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'cfg_ciudades.id_ciudad',
            name='fk_personas_ciudad_nacimiento',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=True
    )

    genero = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'cfg_lista_valores.id_valor',
            name='fk_personas_genero',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=True
    )

    gs_rh = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'cfg_lista_valores.id_valor',
            name='fk_personas_gs_rh',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=True
    )

    estado_civil = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'cfg_lista_valores.id_valor',
            name='fk_personas_estado_civil',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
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

    ciudad_nacimiento = db.relationship(
        "CfgCiudades",
        back_populates="personas_nacidas"
    )

    genero_rel = db.relationship(
        "CfgListaValores", 
        foreign_keys=[genero], back_populates="personas_genero"
    )
    gs_rh_rel = db.relationship(
        "CfgListaValores", 
        foreign_keys=[gs_rh], back_populates="personas_gs_rh"
    )
    estado_civil_rel = db.relationship(
        "CfgListaValores", 
        foreign_keys=[estado_civil], back_populates="personas_estado_civil"
    )

    __table_args__ = (
        db.Index(
            'idx_personas_ciudad_nacimiento', 'l_nacimiento'),
    )

    def __repr__(self):
        """Facilita reconocer la persona durante la depuración."""
        return (
            f'<HcmPersonas '
            f'{self.id_persona} - {self.nombre}>'
        )



   