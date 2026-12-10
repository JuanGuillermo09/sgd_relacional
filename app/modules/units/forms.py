import uuid

from flask_wtf import FlaskForm
from wtforms import BooleanField, StringField, TextAreaField
from wtforms.validators import DataRequired, Length, Optional, ValidationError


class UnidadForm(FlaskForm):
    """Valida los datos capturados para crear o actualizar una unidad."""

    codigo = StringField(
        'Código',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=50, message="El código no puede superar los 50 caracteres."),
        ]
    )
    nombre = StringField(
        'Nombre',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ]
    )
    descripcion = TextAreaField(
        'Descripción',
        validators=[Optional()]
    )
    id_supervisor = StringField(
        'ID del supervisor',
        validators=[
            Optional(),
            Length(max=36, message="El ID del supervisor no puede superar los 36 caracteres."),
        ]
    )
    activo = BooleanField('Activa', default=True)

    def validate_id_supervisor(self, field):
        """Impide que un supervisor con formato inválido llegue a la base de datos."""
        if field.data:
            try:
                uuid.UUID(field.data)
            except ValueError as error:
                raise ValidationError("Ingresa un UUID válido para el supervisor.") from error
