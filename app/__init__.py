
from datetime import datetime
from time import time as current_time

from flask import Flask, flash, redirect, render_template, request, session, url_for  # Importa Flask y las respuestas usadas por la aplicacion.
from flask_login import current_user, logout_user
from werkzeug.routing import BuildError

from config import Config
from app.extensions import db, migrate, login_manager
from app.core.access_control import register_access_control, visible_modules
from app.core.constants import RECORDS_PER_PAGE, SESSION_EXPIRED_MESSAGE
from app.core.id_security import encode_id
from app.core.session_security import (  # Importa el control de sesión ante cambios de clave.
    SESSION_PASSWORD_KEY,
    firma_clave_valida,
)


def create_app(config_name="development"):
    """Construye la aplicación Flask, inicializa extensiones y registra rutas."""

    app = Flask(__name__)


    

    # ==========================================
    # 1. CONFIGURACIÓN
    # ==========================================

    app.config.from_object(Config)

    def safe_url_for(endpoint, **values):
        """Genera una URL y usa '#' si el endpoint no está registrado."""
        try:
            return url_for(endpoint, **values)
        except BuildError:
            return "#"

    def image_version(_filename):
        """Expone la versión de recursos estáticos esperada por las plantillas."""
        return 0

    @app.context_processor
    def template_context():
        """Añade datos compartidos a todas las plantillas renderizadas."""
        from app.routes.perfil import contexto_perfil

        current_year = datetime.now().year
        return {
            "safe_url_for": safe_url_for,
            "image_version": image_version,
            "APP_YEAR": current_year,
            "year": current_year,
            "NOMBRE_MARCA_D": "SGD",
            "NOMBRE_MARCA_M": "Sistema de Gestión del Desempeño",
            "URL_COPYRIGHT": "#",
            "user_modules": visible_modules(),
            "version": "1.0.0",
            "RECORDS_PER_PAGE": RECORDS_PER_PAGE,
            "encode_id": encode_id,
            **contexto_perfil(),
        }


    # ==========================================
    # 2. INICIALIZAR EXTENSIONES
    # ==========================================

    db.init_app(app)
    migrate.init_app(app, db)
    login_manager.init_app(app)

    
    # ==========================================
    # COMPROBAR CONEXIÓN A POSTGRESQL
    # ==========================================

    from sqlalchemy import text

    with app.app_context():
        try:
            resultado = db.session.execute(
                text("SELECT current_database()")
            ).scalar()

            print("\n====================================")
            print(" CONEXIÓN A POSTGRESQL EXITOSA")
            print(" Base de datos:", resultado)
            print("====================================\n")

        except Exception:
            db.session.rollback()
            app.logger.exception(
                "ERROR AL CONECTAR CON POSTGRESQL"
            )


    @app.before_request
    def enforce_session_timeout():
        """Cierra sesiones autenticadas que superaron el tiempo de inactividad."""
        endpoint = request.endpoint
        if not endpoint or endpoint == "static" or endpoint.endswith(".static"):
            return None
        if "user_id" not in session:
            return None

        # Una sesión inactiva expira antes de cualquier otra comprobación.
        now = current_time()
        last_activity = session.get("_last_activity")
        timeout = app.permanent_session_lifetime.total_seconds()
        if (
            isinstance(last_activity, (int, float))
            and now - last_activity >= timeout
        ):
            session.clear()
            if endpoint == "auth.session_activity":
                return "", 401
            flash(SESSION_EXPIRED_MESSAGE, "warning")
            return redirect(url_for("auth.login"))

        # Una cuenta eliminada o desactivada pierde la sesión abierta. Las
        # sesiones heredadas sin rastro de Flask-Login se dejan expirar.
        if not current_user.is_authenticated:
            if "_user_id" not in session and SESSION_PASSWORD_KEY not in session:
                return None
            session.clear()
            if endpoint == "auth.session_activity":
                return "", 401
            if endpoint in {"auth.login", "auth.logout"}:
                return None
            flash("Tu sesión ya no es válida. Inicia sesión nuevamente.", "warning")
            return redirect(url_for("auth.login"))

        # Si un administrador cambió la contraseña, la sesión actual deja de ser válida.
        if not firma_clave_valida(current_user):
            logout_user()
            session.clear()
            flash(
                "Tu contraseña cambió. Inicia sesión nuevamente.",
                "warning",
            )
            if endpoint == "auth.session_activity":
                return "", 401
            return redirect(url_for("auth.login"))

        session.permanent = True
        session["_last_activity"] = now
        return None

    @login_manager.user_loader
    def load_user(user_id):
        """Recupera el usuario de Flask-Login a partir de su UUID de sesión."""
        from app.models.usuarios import Usuario  # Importa el modelo principal usado por Flask-Login.

        try:
            usuario = db.session.get(Usuario, user_id)
        except (TypeError, ValueError):
            return None

        # Una cuenta inactiva no puede seguir autenticada.
        if usuario is None or not usuario.activo:
            return None
        return usuario

    # ==========================================
    # 3. REGISTRAR MÓDULOS
    # ==========================================

    from app.routes.auth import bp as auth_bp  # Importa las rutas reales de autenticacion desde app/routes/auth.py.
    from app.modules.configuracion import bp as configuracion_bp
    from app.modules.organization import bp as organization_bp
    from app.modules.periods import bp as periods_bp
    from app.modules.units import bp as units_bp
    from app.modules.getion_evaluacion.evaluations import bp as evaluations_bp
    from app.modules.getion_evaluacion.results import bp as results_bp
    from app.modules.reports import bp as reports_bp
    from app.modules.notifications import bp as notifications_bp
    from app.modules.audit import bp as audit_bp
    from app.routes.panel import bp as panel_bp
    from app.routes.inicio import bp as inicio_bp
    from app.routes.perfil import bp as perfil_bp
    from app.routes.asignacion_roles import bp as asignacion_roles_bp
    from app.modules.people import bp as people_bp
    

    # from app.modules.dashboard import bp as dashboard_bp

    app.register_blueprint(panel_bp,)
    app.register_blueprint(inicio_bp, url_prefix="/")
    app.register_blueprint(perfil_bp)
    app.register_blueprint(configuracion_bp)
    app.register_blueprint(auth_bp, url_prefix="/auth")
    app.register_blueprint(
        asignacion_roles_bp,
        url_prefix="/asignacion_roles",
    )
    app.register_blueprint(organization_bp, url_prefix="/organizations")
    app.register_blueprint(periods_bp, url_prefix="/periods")
    app.register_blueprint(units_bp, url_prefix="/units")
    app.register_blueprint(evaluations_bp, url_prefix="/evaluations")
    app.register_blueprint(results_bp, url_prefix="/results")
    app.register_blueprint(reports_bp, url_prefix="/reports")
    app.register_blueprint(notifications_bp, url_prefix="/notifications")
    app.register_blueprint(audit_bp, url_prefix="audit")
    app.register_blueprint(people_bp, url_prefix="/people")

    register_access_control(app)
   
    # app.register_blueprint(dashboard_bp, url_prefix="/api/dashboard")

    # ==========================================
    # 4. MANEJADORES DE ERRORES
    # ==========================================

    @app.errorhandler(403)
    def forbidden(error):
        """Renderiza la página de acceso denegado."""
        return render_template("errors/403.html"), 403

    @app.errorhandler(404)
    def not_found(error):
        """Renderiza la página para recursos o rutas inexistentes."""
        return render_template("errors/404.html"), 404

    @app.errorhandler(500)
    def internal_error(error):
        """Renderiza la página para errores internos del servidor."""
        return render_template("errors/500.html"), 500
    


 
    # ==========================================
    # 5. RETORNAR APLICACIÓN
    # ==========================================

    return app
