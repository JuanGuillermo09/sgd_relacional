from flask import (
    Blueprint,
    abort,
    current_app,
    flash,
    jsonify,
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


def _etiqueta_departamento(departamento):
    """Muestra país y departamento para distinguir nombres repetidos."""
    texto = f"{departamento.pais.nombre}, {departamento.nombre}"
    if not departamento.activo:
        texto += " (inactivo)"
    return texto


def _departamento_choices(selected_id=None):
    """Mantiene el placeholder y solo resuelve el departamento ya elegido."""
    choices = [(0, "Selecciona una opción")]
    if selected_id:
        departamento = services.obtener_departamento(selected_id)
        if departamento:
            choices.append(
                (departamento.id_departamento, _etiqueta_departamento(departamento))
            )
    return choices


@bp.route("/departamentos", methods=["GET"])
def buscar_departamentos():
    """Entrega departamentos para el selector con búsqueda de ciudades."""
    selected_id = request.args.get("id", type=int)
    if selected_id is not None:
        departamento = services.obtener_departamento(selected_id)
        departamentos = [departamento] if departamento else []
    else:
        departamentos = services.buscar_departamentos(request.args.get("q", ""))
    return jsonify(
        [
            {
                "id": str(departamento.id_departamento),
                "nombre": _etiqueta_departamento(departamento),
            }
            for departamento in departamentos
        ]
    )


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    ciudad_id=None,
):
    """Prepara selectores, resultados paginados y formularios de los modales."""
    form.id_departamento.choices = _departamento_choices(form.id_departamento.data)
    edit_form = edit_form or CiudadesForm()
    edit_form.id_departamento.choices = _departamento_choices(
        edit_form.id_departamento.data
    )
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
    return _render_lista(CiudadesForm())


@bp.route("/", methods=["POST"])
def create_ciudad():
    """Crea una ciudad validada y conserva los datos si hay errores."""
    form = CiudadesForm()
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
