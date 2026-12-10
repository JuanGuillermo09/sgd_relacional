import uuid

from flask_wtf import FlaskForm
from wtforms import (
    BooleanField,
    PasswordField,
    SelectField,
    SelectMultipleField,
    StringField,
)
from wtforms.fields import FileField
from wtforms.validators import (
    AnyOf,
    DataRequired,
    Email,
    EqualTo,
    Length,
    Optional,
    ValidationError,
)


def _coerce_optional_uuid(value):
    if value in ("", None):
        return None
    return uuid.UUID(str(value))


class DatosUsuarioForm(FlaskForm):
    """Valida la información compartida por los formularios de usuarios."""

    usuario = StringField(
        "Usuario",
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El usuario no puede superar los 100 caracteres."),
        ],
    )
    nombre = StringField(
        "Nombre",
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ],
    )
    correo = StringField(
        "Correo",
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Email(message="Ingresa un correo electrónico válido."),
            Length(max=100, message="El correo no puede superar los 100 caracteres."),
        ],
    )
    activo = BooleanField("Activo", default=True)


class CrearUsuarioForm(DatosUsuarioForm):
    """Valida los datos necesarios para crear una cuenta de usuario."""

    asociar_persona = SelectField(
        "¿Asociar una persona?",
        choices=[("", "Selecciona una opción"), ("no", "No"), ("si", "Sí")],
        default="",
        validators=[
            DataRequired(message="Selecciona si deseas asociar una persona."),
            AnyOf(("no", "si"), message="Selecciona una opción válida."),
        ],
    )
    id_persona = SelectField(
        "Persona activa",
        coerce=_coerce_optional_uuid,
        validators=[Optional()],
    )
    clave = PasswordField(
        "Contraseña",
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="La contraseña no puede superar los 100 caracteres."),
        ],
    )
    confirmar_clave = PasswordField(
        "Confirmar contraseña",
        validators=[
            DataRequired(message="Confirma la contraseña."),
            EqualTo("clave", message="Las contraseñas no coinciden."),
        ],
    )

    def validate_asociar_persona(self, field):
        if field.data == "si" and self.id_persona.data is None:
            raise ValidationError("Selecciona la persona que deseas asociar.")


class EditarUsuarioForm(DatosUsuarioForm):
    """Valida los campos editables y roles de un usuario existente."""

    imagen = FileField("Imagen", validators=[Optional()])
    id_persona = SelectField(
        "Persona asociada",
        coerce=_coerce_optional_uuid,
        validators=[Optional()],
    )
    roles = SelectMultipleField(
        "Roles asignados",
        coerce=int,
        validators=[Optional()],
    )


UsuariosForm = CrearUsuarioForm
