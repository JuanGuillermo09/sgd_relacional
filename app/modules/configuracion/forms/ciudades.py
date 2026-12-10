from flask_wtf import FlaskForm
from wtforms import BooleanField, SelectField, StringField
from wtforms.validators import DataRequired, Length, Optional


class CiudadesForm(FlaskForm):
    """Valida una ciudad junto con su departamento obligatorio."""
    nombre = StringField(
        'Nombre',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ]
    )
    id_departamento = SelectField(
        'Departamento',
        # Convierte el ID seleccionado a entero para el modelo relacional.
        coerce=int,
        validators=[
            DataRequired(message="Debes seleccionar un departamento.")
        ]
    )
    codigo = StringField(
        'Código',
        validators=[
            Optional(),
            Length(max=5, message="El código no puede superar 5 caracteres."),
        ]
    )
    activo = BooleanField('Activo', default=True)