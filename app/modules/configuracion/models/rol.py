from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue

from app import db


# =====================================================
# Modelo: IamRol
# =====================================================
class IamRol(db.Model):
    """Agrupa permisos que se pueden asignar juntos a uno o más usuarios."""

    __tablename__ = 'iam_roles'

    # Clave primaria
    id_rol = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    nombre = db.Column(
        db.String(100),
        nullable=False,
        unique=True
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

    # Las relaciones permiten recorrer asignaciones a permisos y usuarios.
    rol_permisos = db.relationship(
        'IamRolPermiso',
        back_populates='rol',
    )

    usuario_roles = db.relationship(
        'IamUsuarioRol',
        back_populates='rol',
    )

    def __repr__(self):
        """Resume el rol para depuración."""
        return (
            f'<IamRol '
            f'{self.id_rol} - {self.nombre}>'
        )


# =====================================================
# Modelo: IamUsuarioRol
# =====================================================
class IamUsuarioRol(db.Model):
    """Asocia un usuario con un rol sin borrar asignaciones históricas."""

    __tablename__ = 'iam_usuario_roles'

    # Clave primaria
    id_usuario_rol = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    id_usuario = db.Column(
        UUID(as_uuid=True),
        db.ForeignKey(
            'iam_usuarios.id_usuario',
            name='fk_ur_usuario',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=False
    )

    id_rol = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'iam_roles.id_rol',
            name='fk_ur_rol',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=False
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

    # Relaciones ORM hacia las entidades conectadas por las claves foráneas.
    rol = db.relationship(
        'IamRol',
        back_populates='usuario_roles',
    )

    usuario = db.relationship(
        'IamUsuarios',
        back_populates='usuario_roles',
    )

    # Un usuario solo puede tener una fila de asignación por cada rol.
    __table_args__ = (
        db.UniqueConstraint(
            'id_usuario',
            'id_rol',
            name='uq_usuario_rol'
        ),
        db.Index('idx_ur_rol', 'id_rol'),
    )

    def __repr__(self):
        """Resume la asignación para depuración."""
        return (
            f'<IamUsuarioRol '
            f'{self.id_usuario_rol} - {self.id_usuario} - {self.id_rol}>'
        )