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
from app.modules.configuracion.forms.departamentos import DepartamentosForm
from app.modules.configuracion.services import departamentos as services


bp = Blueprint("departamentos", __name__)


@bp.before_request
def requiere_sesion():
    """Exige una sesión antes de acceder al catálogo de departamentos."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


def _pais_choices(selected_id=None):
    """Mantiene el placeholder y solo resuelve el país ya seleccionado."""
    choices = [(0, "Selecciona una opción")]
    if selected_id:
        pais = services.obtener_pais(selected_id)
        if pais:
            choices.append((pais.id_pais, pais.nombre))
    return choices


def _serializar_pais(pais):
    """Devuelve la forma mínima que consumen los selectores con búsqueda."""
    nombre = pais.nombre if pais.activo else f"{pais.nombre} (inactivo)"
    return {"id": str(pais.id_pais), "nombre": nombre}


@bp.route("/paises", methods=["GET"])
def buscar_paises():
    """Entrega países para el selector con búsqueda de departamentos."""
    selected_id = request.args.get("id", type=int)
    if selected_id is not None:
        pais = services.obtener_pais(selected_id)
        paises = [pais] if pais else []
    else:
        paises = services.buscar_paises(request.args.get("q", ""))
    return jsonify([_serializar_pais(pais) for pais in paises])


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    departamento_id=None,
):
    """Comparte opciones de país, paginación y estado de los modales."""
    form.id_pais.choices = _pais_choices(form.id_pais.data)
    if edit_form is None:
        edit_form = DepartamentosForm()
    edit_form.id_pais.choices = _pais_choices(edit_form.id_pais.data)

    # La búsqueda vive en la URL para conservarla al cambiar de página.
    search_text = request.args.get("q", "").strip()
    # Se limita la página a 1 como mínimo para evitar valores inválidos.
    requested_page = max(request.args.get("page", 1, type=int), 1)

    paginated_results = services.listar_departamentos_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )

    # Estos nombres forman el contrato de datos con la plantilla de listado.
    return render_template(
        "departamentos/departamentos_list.html",
        form=form,
        edit_form=edit_form,
        departamentos=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        departamento_id=departamento_id,
    )


@bp.route("/", methods=["GET"])
def list_departamentos():
    """Carga el formulario y muestra la primera página del catálogo."""
    return _render_lista(DepartamentosForm())


@bp.route("/", methods=["POST"])
def create_departamento():
    """Valida país y datos del departamento antes de crear el registro."""
    form = DepartamentosForm()

    if form.validate_on_submit():
        try:
            services.crear_departamento(
                form.nombre.data,
                form.id_pais.data,
                form.codigo.data,
                form.activo.data,
                session["user_id"],
            )
            flash("Departamento creado correctamente.", "success")
            return redirect(url_for("configuracion.departamentos.list_departamentos"))
        except services.DepartamentoDuplicado:
            flash(
                "Ya existe un departamento con ese nombre en ese país.",
                "danger",
            )
        except Exception as error:
            current_app.logger.exception("Error al crear el departamento: %s", error)
            flash("No fue posible guardar el departamento.", "danger")

    return _render_lista(
        form,
        abrir_modal_creacion=True,
    )


@bp.route("/<departamento_id>/editar", methods=["POST"])
@decrypt_route_id("departamento_id")
def edit_departamento(departamento_id):
    """Actualiza un departamento existente y conserva errores en el modal."""
    try:
        services.obtener_departamento(departamento_id)
    except services.DepartamentoNoEncontrado:
        abort(404)

    form = DepartamentosForm()

    if form.validate_on_submit():
        try:
            services.editar_departamento(
                departamento_id,
                form.nombre.data,
                form.id_pais.data,
                form.codigo.data,
                form.activo.data,
                session["user_id"],
            )
            flash("Departamento actualizado correctamente.", "success")
            return redirect(
                url_for(
                    "configuracion.departamentos.list_departamentos",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.DepartamentoDuplicado:
            flash(
                "Ya existe un departamento con ese nombre en ese país.",
                "danger",
            )
        except Exception as error:
            current_app.logger.exception("Error al actualizar el departamento: %s", error)
            flash("No fue posible actualizar el departamento.", "danger")

    return _render_lista(
        DepartamentosForm(),
        edit_form=form,
        abrir_modal_edicion=True,
        departamento_id=departamento_id,
    )
