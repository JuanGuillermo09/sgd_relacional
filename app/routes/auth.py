"""
RUTAS (capa HTTP).

Qué va aquí:
    - Recibir la petición, validar el formulario, llamar a services.py y
      responder: render_template, redirect, flash, session.

Qué NO va aquí:
    - Consultas a la base de datos (repositories.py).
    - Reglas de negocio (services.py).
"""
from flask import (
    Blueprint,  # Importa la clase necesaria para crear el grupo de rutas de autenticacion.
    current_app,
    flash,
    make_response,
    redirect,
    render_template,
    request,
    session,
    url_for,
)
from flask_login import login_user, logout_user

from app.forms.auth import LoginForm, RecuperarClaveForm, RestablecerClaveForm  # Importa los formularios ubicados en app/forms/auth.py.
from app.services import auth as services  # Importa la logica de negocio ubicada en app/services/auth.py.
from app.core.constants import SESSION_EXPIRED_MESSAGE
from app.core.session_security import registrar_firma_clave

bp = Blueprint("auth", __name__)  # Crea el blueprint que agrupa las rutas de autenticacion.

MENSAJE_ERROR = "Ocurrió un error inesperado. Por favor, intenta de nuevo más tarde."


def render_no_cache(template_name, **kwargs):
    """Renderiza la plantilla evitando que el navegador la guarde en caché."""
    response = make_response(render_template(template_name, **kwargs))
    response.headers["Cache-Control"] = (
        "no-store, no-cache, must-revalidate, post-check=0, pre-check=0, max-age=0"
    )
    response.headers["Pragma"] = "no-cache"
    response.headers["Expires"] = "-1"
    return response


@bp.route("/login", methods=["GET", "POST"])
def login():
    """Muestra el login y, al enviarlo, valida credenciales e inicia la sesión."""
    # Si ya hay sesión, no se muestra el login
    if "user_id" in session:
        # Redirige al inicio cuando el usuario ya tiene una sesion activa.
        return redirect(url_for("panel.panel"))

    form = LoginForm()

    # Conserva el usuario escrito después de un intento fallido
    if request.method == "GET" and "usuario" in request.args:
        form.usuario.data = request.args["usuario"]  # Recupera el usuario escrito después de un intento fallido.

    if form.validate_on_submit():
        try:
            usuario = services.autenticar(form.usuario.data, form.clave.data)  # Valida las credenciales usando los nombres reales del formulario.
            login_user(usuario)  # Registra el usuario en Flask-Login para que current_user tenga sus datos reales.
            registrar_firma_clave(usuario)  # Permite invalidar esta sesión si la contraseña cambia.
            session.update(services.datos_de_sesion(usuario))
            session.permanent = True
            # El layout del panel muestra esta confirmación después de la redirección.
            flash("Inicio de sesión exitoso.", "success")
            return redirect(url_for("panel.panel"))  # Redirige al panel mientras se implementa el dashboard.
        except services.CredencialesInvalidas:
            flash("Credenciales inválidas. Inténtalo de nuevo.", "danger")
        except Exception as e:
            current_app.logger.error(f"Error al iniciar sesión: {e}")
            flash(MENSAJE_ERROR, "danger")
        return redirect(url_for("auth.login", usuario=form.usuario.data))  # Conserva el usuario escrito después de un error.

    return render_no_cache("auth/login.html", form=form)


@bp.route("/logout")
def logout():
    """Cierra la sesión y limpia el chat local del navegador."""
    habia_sesion = "user_id" in session
    logout_user()
    session.clear()

    if habia_sesion:
        # La portada muestra la confirmación y limpia el estado local del chatbot.
        flash("Sesión cerrada correctamente.", "success")
        return redirect(url_for("inicio.inicio", limpiar_chatbot=1))
    return redirect(url_for("inicio.inicio"))


@bp.route("/session-expired")
def session_expired():
    """Limpia la sesión y avisa cuando se agotó por inactividad."""
    session.clear()
    flash(SESSION_EXPIRED_MESSAGE, "warning")
    return redirect(url_for("auth.login"))


@bp.route("/session-activity")
def session_activity():
    """Renueva la sesión mientras el usuario interactúa con una página abierta."""
    if "user_id" not in session:
        return "", 401
    return "", 204


@bp.route("/recuperar-clave", methods=["GET", "POST"])
def recuperar_clave():
    """Pide el usuario y envía por correo el enlace para restablecer la clave."""
    form = RecuperarClaveForm()

    if form.validate_on_submit():
        try:
            correo_ocultado = services.solicitar_recuperacion(
                form.usuario.data,  # Usa el nombre real del campo definido en RecuperarClaveForm.
                lambda token: url_for(
                    "auth.restablecer_clave", token=token, _external=True
                ),
            )
            if correo_ocultado:
                flash(
                    f"Se ha enviado un enlace de restablecimiento a tu correo {correo_ocultado}",
                    "info",
                )
            else:
                # Mismo mensaje si el usuario no existe (no revela qué cuentas existen)
                flash(
                    "Si la cuenta existe, recibirás un correo con las instrucciones.",
                    "info",
                )
        except services.CorreoNoEnviado:
            flash(
                "Hubo un problema al enviar el correo. Inténtalo de nuevo más tarde.",
                "danger",
            )
        except Exception as e:
            current_app.logger.error(f"Error al generar token de recuperación: {e}")
            flash(MENSAJE_ERROR, "danger")
        return redirect(url_for("auth.recuperar_clave"))

    return render_template("auth/recuperar_clave.html", form=form)


@bp.route("/restablecer-clave/<token>", methods=["GET", "POST"])
def restablecer_clave(token):
    """Valida el token del enlace y permite elegir una nueva clave."""
    usuario = services.obtener_usuario_por_token(token)
    if not usuario:
        flash("El enlace de restablecimiento no es válido o ha expirado.", "danger")
        return redirect(url_for("auth.recuperar_clave"))

    form = RestablecerClaveForm()

    if form.validate_on_submit():
        try:
            services.restablecer_clave(usuario, form.password.data)
            flash("Tu contraseña ha sido actualizada exitosamente.", "success")
            return redirect(url_for("auth.login"))
        except Exception as e:
            current_app.logger.error(f"Error al actualizar la contraseña: {e}")
            flash(MENSAJE_ERROR, "danger")

    return render_no_cache("auth/restablecer_clave.html", form=form)
