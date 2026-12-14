from flask_wtf import FlaskForm
from wtforms import BooleanField, IntegerField, SelectField, StringField, TextAreaField
from wtforms.validators import DataRequired, Length, NumberRange, Optional


def _coerce_optional_int(value):
    """Convierte la opción vacía del selector en None para que sea inválida."""
    if value in ("", "0", 0, None):
        return None
    return int(value)


class ListaValoresForm(FlaskForm):
    """Valida los datos del valor y su relación con una categoría existente."""
    nombre = StringField(
        'Nombre',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ]
    )
    id_categoria = SelectField(
        'Categoría',
        # Los choices se cargan en la ruta y sus valores son IDs enteros.
        coerce=_coerce_optional_int,
        validators=[
            DataRequired(message="Debes seleccionar una categoría.")
        ],
        # El selector busca por AJAX: la existencia la valida el servicio.
        validate_choice=False,
    )
    codigo = StringField(
        'Código',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=30, message="El código no puede superar los 30 caracteres."),
        ]
    )
    descripcion = TextAreaField(
        'Descripción',
        validators=[
            Optional(),
            Length(max=255, message="La descripción no puede superar los 255 caracteres."),
        ]
    )
    orden = IntegerField(
        'Orden',
        # El orden opcional solo admite cero o números positivos.
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            NumberRange(min=0, message="El orden debe ser cero o mayor."),
        ]
    )
    activo = BooleanField('Activo', default=True)
