from flask_wtf import FlaskForm
from wtforms import BooleanField, SelectField, StringField
from wtforms.validators import DataRequired, Length


def _coerce_optional_int(value):
    """Convierte la opción vacía del selector en None para que sea inválida."""
    if value in ("", "0", 0, None):
        return None
    return int(value)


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
        coerce=_coerce_optional_int,
        validators=[
            DataRequired(message="Debes seleccionar un país.")
        ],
        # El selector busca por AJAX: la existencia del país la valida el servicio.
        validate_choice=False,
    )
    codigo = StringField(
        'Código',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=5, message="El código no puede superar 5 caracteres."),
        ]
    )
    activo = BooleanField('Activo', default=True)
