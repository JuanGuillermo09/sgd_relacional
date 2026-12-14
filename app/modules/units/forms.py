import uuid

from flask_wtf import FlaskForm
from wtforms import BooleanField, SelectField, StringField, TextAreaField
from wtforms.validators import DataRequired, Length, Optional


def _coerce_optional_uuid(value):
    """Convierte la opción vacía del selector en None (sin líder asignado)."""
    if value in ("", None):
        return None
    return uuid.UUID(str(value))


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
    id_supervisor = SelectField(
        'Líder de unidad',
        coerce=_coerce_optional_uuid,
        validators=[Optional()],
        # El selector busca personas por AJAX: su validez la comprueba el servicio.
        validate_choice=False,
    )
    activo = BooleanField('Activa', default=True)
