"""Rutas HTTP del módulo de unidades."""
from flask import (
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
from . import bp, services
from .forms import UnidadForm


@bp.before_request
def requiere_sesion():
    """Redirige al inicio de sesión antes de procesar rutas sin autenticación."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


def _lider_choices(selected_id=None):
    """Mantiene la opción vacía y solo resuelve el líder ya elegido."""
    choices = [("", "Sin líder asignado")]
    if selected_id:
        persona = services.obtener_persona(selected_id)
        if persona:
            choices.append(
                (str(persona.id_persona), services.serializar_persona(persona)["nombre"])
            )
    return choices


@bp.route("/buscar-personas", methods=["GET"])
def buscar_lideres():
    """Entrega personas activas para el selector de líder de unidad."""
    selected_id = request.args.get("id")
    if selected_id is not None:
        persona = services.obtener_persona(selected_id)
        personas = [persona] if persona else []
    else:
        personas = services.buscar_personas_activas(request.args.get("q", ""))
    return jsonify([services.serializar_persona(persona) for persona in personas])


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    unidad_id=None,
):
    """Renderiza el listado y conserva los datos del formulario tras un error."""
    form.id_supervisor.choices = _lider_choices(form.id_supervisor.data)
    edit_form = edit_form or UnidadForm()
    edit_form.id_supervisor.choices = _lider_choices(edit_form.id_supervisor.data)
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_unidades_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    return render_template(
        "units_list.html",
        form=form,
        edit_form=edit_form,
        unidades=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        unidad_id=unidad_id,
    )


@bp.route("/", methods=["GET"])
def list_units():
    """Muestra el listado de unidades."""
    return _render_lista(UnidadForm())


@bp.route("/", methods=["POST"])
def create_unidad():
    """Procesa la creación de una unidad."""
    form = UnidadForm()
    if form.validate_on_submit():
        try:
            # El servicio aplica las reglas de negocio y persiste el registro.
            services.crear_unidad(
                form.codigo.data,
                form.nombre.data,
                form.descripcion.data,
                form.id_supervisor.data,
                form.activo.data,
                session["user_id"],
            )
            flash("Unidad creada correctamente.", "success")
            return redirect(url_for("units.list_units"))
        except services.CodigoDuplicado:
            flash("Ya existe una unidad con ese código.", "danger")
        except services.LiderNoDisponible:
            form.id_supervisor.errors.append(
                "La persona seleccionada como líder no existe o no está activa."
            )
            flash("No fue posible guardar la unidad.", "danger")
        except Exception as error:
            current_app.logger.exception("Error al crear la unidad: %s", error)
            flash("No fue posible guardar la unidad.", "danger")

    return _render_lista(
        form,
        abrir_modal_creacion=True,
    )


@bp.route("/<unidad_id>/editar", methods=["POST"])
@decrypt_route_id("unidad_id")
def edit_unidad(unidad_id):
    """Procesa la edición de una unidad."""
    try:
        # Se valida el identificador antes de mostrar o procesar el formulario.
        services.obtener_unidad(unidad_id)
    except services.UnidadNoEncontrada:
        abort(404)

    form = UnidadForm()

    if form.validate_on_submit():
        try:
            # Se conserva el usuario de sesión para la auditoría del cambio.
            services.editar_unidad(
                unidad_id,
                form.codigo.data,
                form.nombre.data,
                form.descripcion.data,
                form.id_supervisor.data,
                form.activo.data,
                session["user_id"],
            )
            flash("Unidad actualizada correctamente.", "success")
            return redirect(
                url_for(
                    "units.list_units",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.CodigoDuplicado:
            flash("Ya existe una unidad con ese código.", "danger")
        except services.LiderNoDisponible:
            form.id_supervisor.errors.append(
                "La persona seleccionada como líder no existe o no está activa."
            )
            flash("No fue posible actualizar la unidad.", "danger")
        except Exception as error:
            current_app.logger.exception("Error al actualizar la unidad: %s", error)
            flash("No fue posible actualizar la unidad.", "danger")

    return _render_lista(
        UnidadForm(),
        edit_form=form,
        abrir_modal_edicion=True,
        unidad_id=unidad_id,
    )
