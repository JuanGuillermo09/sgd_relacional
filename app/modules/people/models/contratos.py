# from sqlalchemy.dialects.postgresql import UUID
# from sqlalchemy.schema import FetchedValue

# from app import db

# class HcmContratos(db.Model):
#     """Representa un contrato dentro de la organización."""

#     __tablename__ = 'hcm_contratos'

#     # Clave primaria
#     id_contrato = db.Column(
#         db.BigInteger,
#         primary_key=True,
#         autoincrement=True
#     )

#     id_persona = db.Column(
#         db.BigInteger,
#         db.ForeignKey(
#             'hcm_personas.id_persona',
#             name='fk_contrato_persona',
#             onupdate='NO ACTION',
#             ondelete='NO ACTION',
#         ),
#         nullable=False
#     )

#     tipo

#     # Datos propios y estado operativo del contrato.
#     nombre = db.Column(
#         db.String(100),
#         nullable=False
#     )

#     descripcion = db.Column(
#         db.Text,
#         nullable=True
#     )

#     activo = db.Column(
#         db.Boolean,
#         nullable=False,
#         default=True,
#         server_default=db.text("true")
#     )

#    # Auditoría
#     created_user = db.Column(
#         UUID(as_uuid=True),
#         nullable=False
#     )

#     created_date = db.Column(
#         db.DateTime,
#         nullable=False,
#         server_default=db.func.now()
#     )

#     updated_user = db.Column(
#         UUID(as_uuid=True),
#         nullable=False
#     )

#     updated_date = db.Column(
#         db.DateTime,
#         nullable=False,
#         server_default=db.func.now(),
#         server_onupdate=FetchedValue()
#     )