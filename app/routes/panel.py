from flask import Blueprint, render_template, session, redirect, url_for

bp = Blueprint("panel", __name__)


@bp.route("/panel", methods=["GET"])
def panel():
    """Muestra el panel solo a usuarios con una sesión iniciada."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))

    return render_template("panel.html")