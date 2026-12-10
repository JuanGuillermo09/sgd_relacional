
from flask import Blueprint, render_template, request

bp = Blueprint("inicio", __name__)


@bp.route("/")
def inicio():
    """Renderiza la portada y señala si debe limpiarse el estado local del chat."""
    # La URL solo activa la limpieza local cuando viene del cierre de sesión.
    return render_template(
        "inicio.html",
        limpiar_chatbot=request.args.get("limpiar_chatbot") == "1",
    )
