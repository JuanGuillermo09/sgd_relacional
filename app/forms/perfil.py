from flask_wtf import FlaskForm
from wtforms import PasswordField
from wtforms.fields import FileField
from wtforms.validators import EqualTo, Length, Optional, ValidationError

from app.modules.people.forms import PeopleForm


class PerfilForm(PeopleForm):
    """Datos personales y cambio opcional de contraseña del usuario en sesión."""

    clave = PasswordField(
        "Nueva contraseña",
        validators=[
            Optional(),
            Length(
                min=8,
                max=100,
                message="La contraseña debe tener entre 8 y 100 caracteres.",
            ),
        ],
    )
    confirmar_clave = PasswordField(
        "Confirmar contraseña",
        validators=[
            Optional(),
            EqualTo("clave", message="Las contraseñas no coinciden."),
        ],
    )
    imagen = FileField("Imagen de perfil")

    def validate_clave(self, field):
        if field.data and not self.confirmar_clave.data:
            raise ValidationError("Confirma la nueva contraseña.")


class CambiarClaveForm(FlaskForm):
    """Formulario de contraseña para usuarios sin persona asociada."""

    clave = PasswordField(
        "Nueva contraseña",
        validators=[
            Optional(),
            Length(
                min=8,
                max=100,
                message="La contraseña debe tener entre 8 y 100 caracteres.",
            ),
        ],
    )
    confirmar_clave = PasswordField(
        "Confirmar contraseña",
        validators=[
            Optional(),
            EqualTo("clave", message="Las contraseñas no coinciden."),
        ],
    )
    imagen = FileField("Imagen de perfil")

    def validate_clave(self, field):
        if field.data and not self.confirmar_clave.data:
            raise ValidationError("Confirma la nueva contraseña.")
