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
from app.modules.configuracion.forms.lista_valores import ListaValoresForm
from app.modules.configuracion.services import lista_valores as services

bp = Blueprint("lista_valores", __name__)


@bp.before_request
def requiere_sesion():
    """Exige autenticación antes de procesar rutas de valores de catálogo."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


def categoria_choices(selected_id=None):
    """Mantiene el placeholder y solo resuelve la categoría ya elegida."""
    choices = [(0, "Selecciona una opción")]
    if selected_id:
        categoria = services.obtener_categoria(selected_id)
        if categoria:
            nombre = categoria.nombre if categoria.activo else f"{categoria.nombre} (inactiva)"
            choices.append((categoria.id_categoria, nombre))
    return choices


@bp.route("/categorias", methods=["GET"])
def buscar_categorias():
    """Entrega categorías para el selector con búsqueda de valores."""
    selected_id = request.args.get("id", type=int)
    if selected_id is not None:
        categoria = services.obtener_categoria(selected_id)
        categorias = [categoria] if categoria else []
    else:
        categorias = services.buscar_categorias(request.args.get("q", ""))
    return jsonify(
        [
            {
                "id": str(categoria.id_categoria),
                "nombre": categoria.nombre,
            }
            for categoria in categorias
        ]
    )


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    valor_id=None,
):
    """Prepara filtros, paginación y el estado de los modales."""
    form.id_categoria.choices = categoria_choices(form.id_categoria.data)
    if edit_form is None:
        edit_form = ListaValoresForm()
    edit_form.id_categoria.choices = categoria_choices(edit_form.id_categoria.data)

    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_valores_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )

    return render_template(
        "lista_valores/valores_list.html",
        form=form,
        edit_form=edit_form,
        lista_valores=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        valor_id=valor_id,
    )


@bp.route("/", methods=["GET"])
def lista_valores():
    """Muestra valores y formulario de creación con categorías disponibles."""
    return _render_lista(ListaValoresForm())


@bp.route("/", methods=["POST"])
def create_valor():
    """Valida y crea un valor dentro de una categoría."""
    form = ListaValoresForm()
    if form.validate_on_submit():
        try:
            services.crear_valor(
                nombre=form.nombre.data,
                id_categoria=form.id_categoria.data,
                codigo=form.codigo.data,
                descripcion=form.descripcion.data,
                orden=form.orden.data,
                activo=form.activo.data,
                usuario_id=session["user_id"],
            )
            flash("Valor de la lista creado exitosamente.", "success")
            return redirect(url_for("configuracion.lista_valores.lista_valores"))
        except services.ValorDuplicado:
            flash(
                "Ya existe un valor de la lista con ese nombre en la categoría seleccionada.",
                "danger",
            )
        except Exception as e:
            current_app.logger.error(f"Error al crear el valor de la lista: {e}")
            flash("Ocurrió un error al crear el valor de la lista.", "danger")

    return _render_lista(
        form,
        abrir_modal_creacion=True,
    )


@bp.route("/<valor_id>/editar", methods=["POST"])
@decrypt_route_id("valor_id")
def editar_valor(valor_id):
    """Actualiza un valor existente y muestra de nuevo el modal si falla."""
    try:
        services.obtener_valor(valor_id)
    except services.ValorNoEncontrado:
        abort(404)

    form = ListaValoresForm()

    if form.validate_on_submit():
        try:
            services.editar_valor(
                valor_id=valor_id,
                nombre=form.nombre.data,
                id_categoria=form.id_categoria.data,
                codigo=form.codigo.data,
                descripcion=form.descripcion.data,
                orden=form.orden.data,
                activo=form.activo.data,
                usuario_id=session["user_id"],
            )
            flash("Valor de la lista editado exitosamente.", "success")
            return redirect(
                url_for(
                    "configuracion.lista_valores.lista_valores",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.ValorDuplicado:
            flash(
                "Ya existe un valor de la lista con ese nombre en la categoría seleccionada.",
                "danger",
            )
        except services.ValorNoEncontrado:
            flash("No se encontró el valor de la lista que intentas editar.", "danger")
        except Exception as e:
            current_app.logger.error(f"Error al editar el valor de la lista: {e}")
            flash("Ocurrió un error al editar el valor de la lista.", "danger")

    return _render_lista(
        ListaValoresForm(),
        edit_form=form,
        abrir_modal_edicion=True,
        valor_id=valor_id,
    )
