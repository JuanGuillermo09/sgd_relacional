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
from app.modules.configuracion.forms.categorias import CategoriasForm
from app.services import categorias as services

bp = Blueprint("categorias", __name__)

@bp.before_request
def requiere_sesion():
    """Exige autenticación antes de acceder al catálogo de categorías."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))

def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    categoria_id=None,
):
    """Prepara listado paginado y valores de estado para los modales."""
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_categorias_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    return render_template(
        "categorias/categorias_list.html",
        form=form,
        edit_form=edit_form or CategoriasForm(),
        categorias=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        categoria_id=categoria_id,
    )

@bp.route("/", methods=["GET"])
def list_categorias():
    """Muestra las categorías disponibles y el formulario de creación."""
    return _render_lista(form=CategoriasForm())


@bp.route("/", methods=["POST"])
def create_categoria():
    """Valida el alta y transforma errores del servicio en mensajes de interfaz."""
    form = CategoriasForm()
    if form.validate_on_submit():
        try:
            services.crear_categoria(
                form.nombre.data,
                form.codigo.data,
                form.descripcion.data,
                form.activo.data,
                session["user_id"],
            )
            flash("Categoría creada exitosamente.", "success")
            return redirect(url_for("configuracion.categorias.list_categorias"))
        except services.CategoriaDuplicada:
            flash("Ya existe una categoría con ese nombre.", "danger")
        except Exception as e:
            current_app.logger.error(f"Error al crear la categoría: {e}")
            flash("Ocurrió un error al crear la categoría.", "danger")

    return _render_lista(
        form=form,
        abrir_modal_creacion=True,
    )

@bp.route("/editar/<categoria_id>", methods=["GET", "POST"])
@decrypt_route_id("categoria_id")
def edit_categoria(categoria_id):
    """Carga la categoría seleccionada y procesa el envío de su formulario."""
    try:
        categoria = services.obtener_categoria(categoria_id)
    except services.CategoriaNoEncontrada:
        abort(404)

    form = CategoriasForm(obj=categoria)

    if form.validate_on_submit():
        try:
            services.actualizar_categoria(
                categoria_id,
                form.nombre.data,
                form.codigo.data,
                form.descripcion.data,
                form.activo.data,
                session["user_id"],
            )
            flash("Categoría actualizada exitosamente.", "success")
            return redirect(
                url_for(
                    "configuracion.categorias.list_categorias",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.CategoriaDuplicada:
            flash("Ya existe una categoría con ese nombre.", "danger")
        except Exception as e:
            current_app.logger.error(f"Error al actualizar la categoría: {e}")
            flash("Ocurrió un error al actualizar la categoría.", "danger")

    return _render_lista(form=form, edit_form=form, abrir_modal_edicion=True, categoria_id=categoria_id)
