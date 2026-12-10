from flask_wtf import FlaskForm
from wtforms import DateField, StringField
from wtforms.validators import DataRequired, Length, ValidationError

class PeriodoForm(FlaskForm):
    """Valida nombre y fechas para crear o editar un periodo."""

    nombre = StringField(
        'Nombre',
        validators=[
            DataRequired(message="Este campo es obligatorio."),
            Length(max=100, message="El nombre no puede superar los 100 caracteres."),
        ]
    )
    fecha_inicio = DateField(
        'Fecha Inicio',
        format='%Y-%m-%d',
        validators=[
            DataRequired(message="Este campo es obligatorio.")
        ]
    )
    fecha_fin = DateField(
        'Fecha Fin',
        format='%Y-%m-%d',
        validators=[
            DataRequired(message="Este campo es obligatorio.")
        ]
    )

    def validate_fecha_fin(self, field):
        """Valida el orden de las fechas también al enviar el formulario."""
        if self.fecha_inicio.data and field.data and field.data < self.fecha_inicio.data:
            raise ValidationError(
                "La fecha final no puede ser anterior a la fecha inicial."
            )