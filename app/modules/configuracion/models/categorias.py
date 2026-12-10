from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue


from app import db


class CfgCategorias(db.Model):
    """Agrupa valores relacionados para usarlos como catálogo configurable."""

    __tablename__ = 'cfg_categorias'

    # Clave primaria
    id_categoria = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    codigo = db.Column(
        db.String(30),
        nullable=True
    )

    # Nombre y descripción que identifican la categoría en la interfaz.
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

    # Relación inversa: una categoría puede contener varios valores.
    lista_valores = db.relationship(
        "CfgListaValores",
        back_populates="categoria",
    )

    # Cada categoría debe tener nombre único en el catálogo.
    __table_args__ = (
        db.UniqueConstraint(
            'nombre',
            name='cfg_categorias_nombre_key'
        ),
    )


    def __repr__(self):
        """Facilita reconocer la categoría durante la depuración."""
        return (
            f'<CfgCategorias '
            f'{self.id_categoria} - {self.nombre}>'
        )

