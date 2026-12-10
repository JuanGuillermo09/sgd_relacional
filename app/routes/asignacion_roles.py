from flask import (
    Blueprint,
    abort,
    current_app,
    flash,
    redirect,
    request,
    session,
    url_for,
)

from app.forms.asignacion_roles import AsignacionRolesForm
from app.services import asignacion_roles as services

bp = Blueprint("asignacion_roles", __name__)


@bp.before_request
def requiere_sesion():
    """Redirige a autenticación antes de servir cualquier pantalla del blueprint."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


@bp.route("/", methods=["GET"])
def list_assignments():
    """Redirige la antigua pantalla al módulo unificado de usuarios."""
    return redirect(
        url_for(
            "configuracion.usuarios.list_usuarios",
            page=request.args.get("page", type=int),
            q=request.args.get("q") or None,
        )
    )


@bp.route("/<uuid:user_id>/roles", methods=["POST"])
def update_user_roles(user_id):
    """Conserva compatibilidad con los formularios antiguos de asignación."""
    form = AsignacionRolesForm()
    services.preparar_formulario(form)

    if form.validate_on_submit():
        try:
            services.asignar_roles_a_usuario(
                user_id,
                form.roles.data,
                session["user_id"],
            )
            flash("Roles del usuario actualizados.", "success")
            return redirect(
                url_for(
                    "configuracion.usuarios.list_usuarios",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        # Se traducen errores de dominio en respuestas HTTP o mensajes para la vista.
        except services.UsuarioNoEncontrado:
            abort(404)
        except services.RolesInvalidos:
            flash("La selección contiene roles que ya no están disponibles.", "danger")
        except services.UltimoAdministradorTIC:
            flash(
                "Debe conservarse al menos un usuario activo con el rol TIC.",
                "danger",
            )
        except Exception as error:
            current_app.logger.error(
                "Error al actualizar los roles del usuario: %s",
                error,
            )
            flash("Ocurrió un error al actualizar los roles del usuario.", "danger")

    else:
        flash("La selección de roles no es válida.", "danger")

    return redirect(
        url_for(
            "configuracion.usuarios.list_usuarios",
            page=request.args.get("page", type=int),
            q=request.args.get("q") or None,
        )
    )
