from flask_wtf import FlaskForm
from wtforms import BooleanField, SelectMultipleField, StringField, TextAreaField
from wtforms.validators import DataRequired, Length, Optional


class RolForm(FlaskForm):
    """Valida datos básicos del rol y los permisos seleccionados."""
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
            Length(max=255, message="La descripción no puede superar los 255 caracteres."),
        ]
    )

    activo = BooleanField('Activo', default=True)

    permisos = SelectMultipleField(
        'Permisos',
        # Cada opción contiene un ID de permiso entero proporcionado por el servicio.
        coerce=int,
        # El rol puede guardarse sin permisos si así lo decide el administrador.
        validators=[Optional()],
    )
