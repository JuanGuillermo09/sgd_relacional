"""
RUTAS (capa HTTP) del módulo periods.

Qué va aquí:
    - Recibir la petición, validar el formulario, llamar a services.py y
      responder con render_template, redirect y flash.

Qué NO va aquí:
    - Consultas a la base de datos (repositories.py).
    - Reglas de negocio (services.py).
"""
from flask import (
    abort,
    current_app,
    flash,
    redirect,
    render_template,
    request,
    session,
    url_for,
)

from app.core.constants import RECORDS_PER_PAGE
from app.core.id_security import decrypt_route_id
from . import bp, services
from .forms import PeriodoForm


def _render_lista(form):
    """Construye la página con resultados paginados y el formulario de alta."""
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_periodos_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    return render_template(
        "periods_list.html",
        form=form,
        periodos=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
    )


@bp.before_request
def requiere_sesion():
    """Todas las rutas de periodos exigen haber iniciado sesión."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


@bp.route("/", methods=["GET"])
def list_periods():
    """Lista los periodos."""
    return _render_lista(PeriodoForm())


@bp.route("/", methods=["POST"])
def create_period():
    """Procesa la creación de un periodo."""
    form = PeriodoForm()
    if form.validate_on_submit():
        try:
            # La regla de periodo activo único se resuelve en el servicio.
            services.crear_periodo(
                form.nombre.data,
                form.fecha_inicio.data,
                form.fecha_fin.data,
                session["user_id"],
            )
            flash("Periodo creado correctamente.", "success")
            return redirect(url_for("periods.list_periods"))
        except services.FechasInvalidas:
            flash("La fecha final no puede ser anterior a la fecha inicial.", "danger")
        except services.NombreDuplicado:
            flash("Ya existe un periodo con ese nombre.", "danger")
        except Exception as e:
            current_app.logger.error(f"Error al crear el periodo: {e}")
            flash("No fue posible guardar el periodo.", "danger")

    return _render_lista(form)


@bp.route("/<period_id>/editar", methods=["GET", "POST"])
@decrypt_route_id("period_id")
def edit_period(period_id):
    """Muestra el periodo en el formulario y guarda los cambios."""
    try:
        # Devuelve 404 si el periodo solicitado ya no existe.
        periodo = services.obtener_periodo(period_id)
    except services.PeriodoNoEncontrado:
        abort(404)

    form = PeriodoForm(obj=periodo)

    if form.validate_on_submit():
        try:
            # El servicio valida fechas y duplicados antes de confirmar cambios.
            services.editar_periodo(
                period_id,
                form.nombre.data,
                form.fecha_inicio.data,
                form.fecha_fin.data,
                session["user_id"],
            )
            flash("Periodo actualizado correctamente.", "success")
            return redirect(
                url_for(
                    "periods.list_periods",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.FechasInvalidas:
            flash("La fecha final no puede ser anterior a la fecha inicial.", "danger")
        except services.NombreDuplicado:
            flash("Ya existe un periodo con ese nombre.", "danger")
        except Exception as e:
            current_app.logger.error(f"Error al actualizar el periodo: {e}")
            flash("No fue posible actualizar el periodo.", "danger")

    return redirect(
        url_for(
            "periods.list_periods",
            page=request.args.get("page", type=int),
            q=request.args.get("q") or None,
        )
    )
