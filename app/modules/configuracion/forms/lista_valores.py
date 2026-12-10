from flask_wtf import FlaskForm
from wtforms import BooleanField, IntegerField, SelectField, StringField, TextAreaField
from wtforms.validators import DataRequired, Length, NumberRange, Optional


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
        coerce=int,
        validators=[
            DataRequired(message="Debes seleccionar una categoría.")
        ]
    )
    codigo = StringField(
        'Código',
        validators=[
            Optional(),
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
            Optional(),
            NumberRange(min=0, message="El orden debe ser cero o mayor."),
        ]
    )
    activo = BooleanField('Activo', default=True)