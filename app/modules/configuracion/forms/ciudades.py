from flask_wtf import FlaskForm
from wtforms import BooleanField, SelectField, StringField
from wtforms.validators import DataRequired, Length


def _coerce_optional_int(value):
    """Convierte la opción vacía del selector en None para que sea inválida."""
    if value in ("", "0", 0, None):
        return None
    return int(value)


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
        coerce=_coerce_optional_int,
        validators=[
            DataRequired(message="Debes seleccionar un departamento.")
        ],
        # El selector busca por AJAX: la existencia la valida el servicio.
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
