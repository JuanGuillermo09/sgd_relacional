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
from app.modules.configuracion.forms.paises import PaisesForm
from app.modules.configuracion.services import paises as services


bp = Blueprint("paises", __name__)


@bp.before_request
def requiere_sesion():
    """Redirige a autenticación antes de servir cualquier ruta de Países."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    pais_id=None,
):
    """Prepara consulta paginada y datos de ambos modales para la plantilla."""
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_paises_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    return render_template(
        "paises/paises_list.html",
        form=form,
        edit_form=edit_form or PaisesForm(),
        paises=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        pais_id=pais_id,
    )


@bp.route("/", methods=["GET"])
def list_paises():
    """Muestra el listado y el formulario vacío de creación."""
    return _render_lista(PaisesForm())


@bp.route("/", methods=["POST"])
def create_pais():
    """Valida el formulario, delega la creación y conserva datos si hay errores."""
    form = PaisesForm()

    if form.validate_on_submit():
        try:
            services.crear_pais(
                form.nombre.data,
                form.iso2.data,
                form.iso3.data,
                form.codigo.data,
                form.codigo_telefonico.data,
                form.bandera.data,
                form.activo.data,
                session["user_id"],
            )
            flash("País creado correctamente.", "success")
            return redirect(url_for("configuracion.paises.list_paises"))
        except services.PaisDuplicado:
            flash("Ya existe un país con ese nombre.", "danger")
        except Exception as error:
            current_app.logger.exception("Error al crear el país: %s", error)
            flash("No fue posible guardar el país.", "danger")

    return _render_lista(
        form,
        abrir_modal_creacion=True,
    )


@bp.route("/<pais_id>/editar", methods=["POST"])
@decrypt_route_id("pais_id")
def edit_pais(pais_id):
    """Actualiza el país seleccionado y devuelve 404 si ya no existe."""
    try:
        services.obtener_pais(pais_id)
    except services.PaisNoEncontrado:
        abort(404)

    form = PaisesForm()
    if form.validate_on_submit():
        try:
            services.editar_pais(
                pais_id,
                form.nombre.data,
                form.iso2.data,
                form.iso3.data,
                form.codigo.data,
                form.codigo_telefonico.data,
                form.bandera.data,
                form.activo.data,
                session["user_id"],
            )
            flash("País actualizado correctamente.", "success")
            return redirect(
                url_for(
                    "configuracion.paises.list_paises",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.PaisDuplicado:
            flash("Ya existe un país con ese nombre.", "danger")
        except Exception as error:
            current_app.logger.exception("Error al actualizar el país: %s", error)
            flash("No fue posible actualizar el país.", "danger")

    return _render_lista(
        PaisesForm(),
        edit_form=form,
        abrir_modal_edicion=True,
        pais_id=pais_id,
    )
