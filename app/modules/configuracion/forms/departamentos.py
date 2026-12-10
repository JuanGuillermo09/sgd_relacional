from flask_wtf import FlaskForm
from wtforms import BooleanField, SelectField, StringField
from wtforms.validators import DataRequired, Length, Optional


class DepartamentosForm(FlaskForm):
    """Valida un departamento y el país al que pertenece."""
    nombre = StringField(
        'Nombre',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ]
    )
    id_pais = SelectField(
        'País',
        # Los IDs numéricos de los países se convierten antes de llamar al servicio.
        coerce=int,
        validators=[
            DataRequired(message="Debes seleccionar un país.")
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