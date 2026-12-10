from flask_wtf import FlaskForm
from wtforms import SelectMultipleField
from wtforms.validators import Optional


class AsignacionRolesForm(FlaskForm):
    """Valida la selección múltiple de roles desde el modal de usuario."""
    roles = SelectMultipleField(
        "Roles asignados",
        # Los IDs de rol son enteros y se validan luego contra el catálogo actual.
        coerce=int,
        # Una lista vacía es válida: permite quitar todos los roles permitidos.
        validators=[Optional()],
    )
