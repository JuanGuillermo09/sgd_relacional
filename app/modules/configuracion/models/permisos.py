from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.schema import FetchedValue

from app import db


# =====================================================
# Modelo: IamPermisos
# =====================================================
class IamPermisos(db.Model):
    """Representa una acción de un endpoint dentro de un módulo."""

    __tablename__ = 'iam_permisos'

    # Clave primaria
    id_permiso = db.Column(
        'id_permisos',
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # La acción se guarda como nombre de endpoint; '*' representa el módulo entero.
    modulo_id = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'iam_modulos.id_modulos',
            name='fk_permisos_modulos',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=False
    )

    accion = db.Column(
        db.String(100),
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

    # Permite navegar del permiso a su módulo y a los roles que lo reciben.
    modulo = db.relationship(
        'IamModulos',
        back_populates='permisos',
    )

    rol_permisos = db.relationship(
        'IamRolPermiso',
        back_populates='permiso',
    )

    # Una acción solo puede existir una vez dentro del mismo módulo.
    __table_args__ = (
        db.UniqueConstraint(
            'modulo_id',
            'accion',
            name='uq_permisos_modulo_accion'
        ),
        db.Index('idx_permisos_modulo', 'modulo_id'),
    )

    def __repr__(self):
        """Resume el permiso para depuración."""
        return (
            f'<IamPermisos '
            f'{self.id_permiso} - {self.accion}>'
        )


# =====================================================
# Modelo: IamRolPermiso
# =====================================================
class IamRolPermiso(db.Model):
    """Tabla de asociación que asigna permisos a roles y conserva su estado."""

    __tablename__ = 'iam_rol_permisos'

    # Clave primaria
    id_rol_permiso = db.Column(
        'id_rol_permisos',
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # Las claves conectan el rol y el permiso que se otorga o se revoca.
    rol_id = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'iam_roles.id_rol',
            name='fk_rol_permisos_roles',
            onupdate='NO ACTION',
            ondelete='NO ACTION',
        ),
        nullable=False
    )

    permiso_id = db.Column(
        db.BigInteger,
        db.ForeignKey(
            'iam_permisos.id_permisos',
            name='fk_rol_permisos_permisos',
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

    # Relaciones ORM para consultar la entidad de cada lado de la asociación.
    rol = db.relationship(
        'IamRol',
        back_populates='rol_permisos',
    )

    permiso = db.relationship(
        'IamPermisos',
        back_populates='rol_permisos',
    )

    # Impide duplicar la asignación del mismo permiso a un mismo rol.
    __table_args__ = (
        db.UniqueConstraint(
            'rol_id',
            'permiso_id',
            name='uq_rol_permisos_rol_permiso'
        ),
        db.Index('idx_rol_permisos_rol', 'rol_id'),
    )

    def __repr__(self):
        """Resume la relación para depuración."""
        return (
            f'<IamRolPermiso '
            f'{self.id_rol_permiso} - {self.rol_id} - {self.permiso_id}>'
        )