from flask_wtf import FlaskForm
from wtforms import BooleanField, StringField
from wtforms.validators import DataRequired, Length, Optional


class PaisesForm(FlaskForm):
    """Valida los datos visibles del catálogo de países."""
    # El nombre es obligatorio y los códigos solo tienen límites de longitud.
    nombre = StringField(
        'Nombre',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ]
    )
    iso2 = StringField(
        'ISO 2',
        validators=[
            Optional(),
            Length(max=2, message="El código ISO 2 no puede superar 2 caracteres."),
        ]
    )
    iso3 = StringField(
        'ISO 3',
        validators=[
            Optional(),
            Length(max=3, message="El código ISO 3 no puede superar 3 caracteres."),
        ]
    )
    codigo = StringField(
        'Código',
        validators=[
            Optional(),
            Length(max=3, message="El código no puede superar 3 caracteres."),
        ]
    )
    codigo_telefonico = StringField(
        'Código telefónico',
        validators=[
            Optional(),
            Length(max=6, message="El código telefónico no puede superar 6 caracteres."),
        ]
    )
    bandera = StringField(
        'Bandera',
        validators=[
            Optional(),
            Length(max=10, message="La bandera no puede superar 10 caracteres."),
        ]
    )
    activo = BooleanField('Activo', default=True)
