from flask import (
    Blueprint,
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
from app.modules.configuracion.forms.ciudades import CiudadesForm
from app.modules.configuracion.services import ciudades as services


bp = Blueprint("ciudades", __name__)


@bp.before_request
def requiere_sesion():
    """Requiere una sesión activa para entrar al módulo de ciudades."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


def _departamento_choices():
    """Construye las opciones del selector usando departamentos activos."""
    return [(0, "Selecciona una opción")] + [
        (departamento.id_departamento, departamento.nombre)
        for departamento in services.listar_departamentos()
    ]


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    ciudad_id=None,
):
    """Prepara selectores, resultados paginados y formularios de los modales."""
    choices = _departamento_choices()
    form.id_departamento.choices = choices
    edit_form = edit_form or CiudadesForm()
    edit_form.id_departamento.choices = choices
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_ciudades_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    return render_template(
        "ciudades/ciudades_list.html",
        form=form,
        edit_form=edit_form,
        ciudades=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        ciudad_id=ciudad_id,
    )


@bp.route("/", methods=["GET"])
def list_ciudades():
    """Muestra el listado de ciudades y el formulario de alta."""
    form = CiudadesForm()
    form.id_departamento.choices = _departamento_choices()
    return _render_lista(form)


@bp.route("/", methods=["POST"])
def create_ciudad():
    """Crea una ciudad validada y conserva los datos si hay errores."""
    form = CiudadesForm()
    form.id_departamento.choices = _departamento_choices()
    if form.validate_on_submit():
        try:
            services.crear_ciudad(
                form.nombre.data,
                form.id_departamento.data,
                form.codigo.data,
                form.activo.data,
                session["user_id"],
            )
            flash("Ciudad creada correctamente.", "success")
            return redirect(url_for("configuracion.ciudades.list_ciudades"))
        except services.CiudadDuplicada:
            flash(
                "Ya existe una ciudad con ese nombre en ese departamento.",
                "danger",
            )
        except Exception as error:
            current_app.logger.exception("Error al crear la ciudad: %s", error)
            flash("No fue posible guardar la ciudad.", "danger")

    return _render_lista(
        form,
        abrir_modal_creacion=True,
    )


@bp.route("/<ciudad_id>/editar", methods=["POST"])
@decrypt_route_id("ciudad_id")
def edit_ciudad(ciudad_id):
    """Edita una ciudad existente, validando duplicados en su departamento."""
    try:
        services.obtener_ciudad(ciudad_id)
    except services.CiudadNoEncontrada:
        abort(404)

    form = CiudadesForm()
    form.id_departamento.choices = _departamento_choices()

    if form.validate_on_submit():
        try:
            services.editar_ciudad(
                ciudad_id,
                form.nombre.data,
                form.id_departamento.data,
                form.codigo.data,
                form.activo.data,
                session["user_id"],
            )
            flash("Ciudad actualizada correctamente.", "success")
            return redirect(
                url_for(
                    "configuracion.ciudades.list_ciudades",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.CiudadDuplicada:
            flash(
                "Ya existe una ciudad con ese nombre en ese departamento.",
                "danger",
            )
        except Exception as error:
            current_app.logger.exception("Error al actualizar la ciudad: %s", error)
            flash("No fue posible actualizar la ciudad.", "danger")

    return _render_lista(
        CiudadesForm(),
        edit_form=form,
        abrir_modal_edicion=True,
        ciudad_id=ciudad_id,
    )
