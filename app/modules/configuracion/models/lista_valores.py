from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue
from app.modules.configuracion.models.categorias import CfgCategorias



from app import db


class CfgListaValores(db.Model):
    """Representa una opción de catálogo que pertenece a una categoría."""

    __tablename__ = 'cfg_lista_valores'

    # Clave primaria
    id_valor = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # La clave foránea asegura que el valor pertenezca a una categoría.
    id_categoria = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'cfg_categorias.id_categoria',
            name='fk_lista_valores_categorias',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=False
    )

    codigo = db.Column(
        db.String(30),
        nullable=True
    )

    # Datos que identifican el valor y su orden de presentación opcional.
    nombre = db.Column(
        db.String(100),
        nullable=False
    )

    descripcion = db.Column(
        db.Text,
        nullable=True
    )

    orden = db.Column(
        db.Integer,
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

    # Relación ORM para consultar la categoría desde el valor.
    categoria = db.relationship(
        'CfgCategorias',
        back_populates='lista_valores',
    )

    personas_genero = db.relationship(
        "HcmPersonas",
        back_populates="genero_rel",
        foreign_keys="HcmPersonas.genero",
    )
    personas_gs_rh = db.relationship(
        "HcmPersonas",
        back_populates="gs_rh_rel",
        foreign_keys="HcmPersonas.gs_rh",
    )
    personas_estado_civil = db.relationship(
        "HcmPersonas",
        back_populates="estado_civil_rel",
        foreign_keys="HcmPersonas.estado_civil",
    )

    # El nombre debe ser único dentro de cada categoría.
    __table_args__ = (
        db.UniqueConstraint(
            'id_categoria',
            'nombre',
            name='uq_lista_valores_categorias_nombre'
        ),
        db.Index('idx_lista_valores_categorias', 'id_categoria'),
    )


    def __repr__(self):
        """Facilita reconocer el valor del catálogo en logs y depuración."""
        return (
            f'<CfgListaValores '
            f'{self.id_valor} - {self.nombre}>'
        )