from flask_wtf import FlaskForm
from wtforms import BooleanField, StringField, TextAreaField
from wtforms.validators import DataRequired, Length, Optional


class ModulosForm(FlaskForm):
    """Valida la información editable de un módulo ya sincronizado."""
    nombre = StringField(
        'Nombre',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ]
    )
    descripcion = TextAreaField(
        'Descripción',
        validators=[
            Optional(),
            Length(max=100, message="La descripción no puede superar los 100 caracteres."),
        ]
    )
    icono = StringField(
        'Icono',
        validators=[
            Optional(),
            Length(max=255, message="El icono no puede superar los 255 caracteres."),
        ]
    )

    endpoint = StringField(
        'Endpoint',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=50, message="El endpoint no puede superar los 50 caracteres."),
        ]
    )
    
    activo = BooleanField('Activo', default=True)


class EstadoModuloForm(FlaskForm):
    """Valida el único campo editable desde la pantalla de módulos."""
    activo = BooleanField('Activo', default=False)