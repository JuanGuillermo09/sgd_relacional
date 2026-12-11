from flask_wtf import FlaskForm
from wtforms import BooleanField, StringField, TextAreaField
from wtforms.validators import DataRequired, Length, Optional


class CategoriasForm(FlaskForm):
    """Valida el nombre requerido y los metadatos opcionales de una categoría."""
    nombre = StringField(
        'Nombre',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ]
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
    activo = BooleanField('Activo', default=True)
