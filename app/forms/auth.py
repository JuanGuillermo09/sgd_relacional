from flask_wtf import FlaskForm
from wtforms import StringField, PasswordField, SubmitField
from wtforms.validators import DataRequired, EqualTo, Length

class LoginForm(FlaskForm):
    """Valida las credenciales enviadas desde la pantalla de inicio de sesión."""

    usuario = StringField(
        'Usuario', 
        validators=[
            DataRequired(message="El campo usuario es obligatorio."),
        ]
    )
    clave = PasswordField(
        'Contraseña', 
        validators=[
            DataRequired(message="El campo contraseña es obligatoria."),
            Length(min=6, message="La contraseña debe tener al menos 6 caracteres.")
        ]
    )    
    submit = SubmitField('Ingresar')

class RecuperarClaveForm(FlaskForm):
    """Valida el usuario que solicita un enlace de recuperación."""

    usuario = StringField(
        "Usuario",
        validators=[
            DataRequired(message="El campo usuario es obligatorio.")
        ]
    )
    submit = SubmitField("Recuperar")

class RestablecerClaveForm(FlaskForm):
    """Valida y confirma la nueva contraseña elegida por el usuario."""

    password = PasswordField(
        "Nueva contraseña",
        validators=[
            DataRequired(message="El campo nueva contraseña es obligatorio."),
            Length(
                min=8,
                message="La contraseña debe tener al menos 8 caracteres.",
            ),
            EqualTo('confirm_password', message="Las contraseñas no coinciden.")
        ]
    )
    confirm_password = PasswordField(
        "Confirmar contraseña",
        validators=[
            DataRequired(message="El campo confirmar contraseña es obligatorio."),
            EqualTo('password', message="Las contraseñas no coinciden.")
        ]
    )
    submit = SubmitField("Restablecer")