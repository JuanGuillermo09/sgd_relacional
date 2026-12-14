from flask_wtf import FlaskForm
from wtforms import BooleanField, DateField, HiddenField, SelectField, StringField
from wtforms.validators import AnyOf, DataRequired, Length, Optional, ValidationError


def _coerce_optional_id(value):
    if value in ("", None):
        return None
    return int(value)


class PeopleForm(FlaskForm):
    """Valida los datos personales y las relaciones opcionales."""

    p_nombre = StringField(
        "Primer nombre",
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=25, message="No puede superar los 25 caracteres."),
        ],
    )
    s_nombre = StringField(
        "Segundo nombre",
        validators=[
            Optional(),
            Length(max=25, message="No puede superar los 25 caracteres."),
        ],
    )
    p_apellido = StringField(
        "Primer apellido",
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=25, message="No puede superar los 25 caracteres."),
        ],
    )
    s_apellido = StringField(
        "Segundo apellido",
        validators=[
            Optional(),
            Length(max=25, message="No puede superar los 25 caracteres."),
        ],
    )
    f_nacimiento = DateField(
        "Fecha de nacimiento",
        format="%Y-%m-%d",
        validators=[Optional()],
    )
    l_nacimiento = SelectField(
        "Ciudad de nacimiento",
        coerce=_coerce_optional_id,
        validators=[Optional()],
        # El selector busca por AJAX: el servicio conserva el valor enviado.
        validate_choice=False,
    )
    genero = SelectField(
        "Género",
        coerce=_coerce_optional_id,
        validators=[Optional()],
    )
    gs_rh = SelectField(
        "Grupo sanguíneo y RH",
        coerce=_coerce_optional_id,
        validators=[Optional()],
    )
    estado_civil = SelectField(
        "Estado civil",
        coerce=_coerce_optional_id,
        validators=[Optional()],
    )
    activo = BooleanField("Persona activa", default=True)

    def validate_p_apellido(self, field):
        """Mantiene el nombre compuesto dentro del límite de la columna."""
        partes = (
            self.p_nombre.data,
            self.s_nombre.data,
            field.data,
            self.s_apellido.data,
        )
        nombre_completo = " ".join(parte.strip() for parte in partes if parte)
        if len(nombre_completo) > 100:
            raise ValidationError(
                "El nombre completo no puede superar los 100 caracteres."
            )


class PersonStatusForm(FlaskForm):
    """Valida CSRF y el cambio de estado sin requerir el formulario completo."""

    activo = HiddenField(
        validators=[DataRequired(), AnyOf(("true", "false"))],
    )
