"""Rutas HTTP del módulo de personas."""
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
from .forms import PeopleForm, PersonStatusForm


@bp.before_request
def requiere_sesion():
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


def _asignar_opciones(form, opciones):
    form.l_nacimiento.choices = [("", "Sin especificar"), *opciones["ciudades"]]
    form.genero.choices = [("", "Sin especificar"), *opciones["generos"]]
    form.gs_rh.choices = [
        ("", "Sin especificar"),
        *opciones["grupos_sanguineos"],
    ]
    form.estado_civil.choices = [
        ("", "Sin especificar"),
        *opciones["estados_civiles"],
    ]


def _conservar_ciudad_elegida(form):
    """Agrega la opción actual al selector si no vino precargada."""
    ciudad_id = form.l_nacimiento.data
    if not ciudad_id:
        return
    if any(str(valor) == str(ciudad_id) for valor, _ in form.l_nacimiento.choices):
        return
    ciudad = services.obtener_ciudad(ciudad_id)
    if ciudad:
        form.l_nacimiento.choices.append(
            (str(ciudad.id_ciudad), services.etiqueta_ciudad(ciudad))
        )


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    persona_id=None,
    persona=None,
):
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int) or 1, 1)
    paginated_results = services.listar_personas_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    if edit_form is None:
        edit_form = PeopleForm()
    opciones = services.opciones_formulario()
    _asignar_opciones(form, opciones)
    opciones_edicion = (
        services.opciones_formulario(persona) if persona else opciones
    )
    _asignar_opciones(edit_form, opciones_edicion)
    _conservar_ciudad_elegida(form)
    _conservar_ciudad_elegida(edit_form)

    return render_template(
        "people_list.html",
        form=form,
        edit_form=edit_form,
        personas=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        persona_id=persona_id,
        persona=persona,
    )


@bp.route("/ciudades", methods=["GET"])
def buscar_ciudades():
    """Entrega ciudades para los selectores con búsqueda de personas y perfil."""
    selected_id = request.args.get("id", type=int)
    if selected_id is not None:
        ciudad = services.obtener_ciudad(selected_id)
        ciudades = [ciudad] if ciudad else []
    else:
        ciudades = services.buscar_ciudades(request.args.get("q", ""))
    return jsonify(
        [
            {
                "id": str(ciudad.id_ciudad),
                "nombre": services.etiqueta_ciudad(ciudad),
            }
            for ciudad in ciudades
        ]
    )


def _datos_formulario(form):
    return {
        "p_nombre": form.p_nombre.data,
        "s_nombre": form.s_nombre.data,
        "p_apellido": form.p_apellido.data,
        "s_apellido": form.s_apellido.data,
        "f_nacimiento": form.f_nacimiento.data,
        "l_nacimiento": form.l_nacimiento.data,
        "genero": form.genero.data,
        "gs_rh": form.gs_rh.data,
        "estado_civil": form.estado_civil.data,
        "activo": form.activo.data,
    }


@bp.route("/", methods=["GET"])
def list_people():
    return _render_lista(PeopleForm())


@bp.route("/", methods=["POST"])
def create_person():
    form = PeopleForm()
    _asignar_opciones(form, services.opciones_formulario())
    if form.validate_on_submit():
        try:
            services.crear_persona(
                **_datos_formulario(form),
                usuario_id=session["user_id"],
            )
            flash("Persona registrada correctamente.", "success")
            return redirect(url_for("people.list_people"))
        except Exception:
            current_app.logger.exception("Error al registrar una persona.")
            flash("No fue posible guardar la persona.", "danger")

    return _render_lista(form, abrir_modal_creacion=True)


@bp.route("/<persona_id>/editar", methods=["POST"])
@decrypt_route_id("persona_id")
def edit_person(persona_id):
    try:
        persona = services.obtener_persona(persona_id)
    except services.PersonaNoEncontrada:
        abort(404)

    form = PeopleForm()
    _asignar_opciones(form, services.opciones_formulario(persona))
    if form.validate_on_submit():
        try:
            services.editar_persona(
                persona_id,
                **_datos_formulario(form),
                usuario_id=session["user_id"],
            )
            flash("Persona actualizada correctamente.", "success")
            return redirect(
                url_for(
                    "people.list_people",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.PersonaNoEncontrada:
            abort(404)
        except Exception:
            current_app.logger.exception("Error al actualizar la persona.")
            flash("No fue posible actualizar la persona.", "danger")

    return _render_lista(
        PeopleForm(),
        edit_form=form,
        abrir_modal_edicion=True,
        persona_id=persona_id,
        persona=persona,
    )


@bp.route("/<uuid:persona_id>/estado", methods=["POST"])
def change_person_status(persona_id):
    form = PersonStatusForm()
    if not form.validate_on_submit():
        abort(400)

    try:
        services.cambiar_estado_persona(
            persona_id,
            form.activo.data == "true",
            session["user_id"],
        )
        flash(
            "Estado de la persona actualizado correctamente.",
            "success",
        )
    except services.PersonaNoEncontrada:
        abort(404)
    except Exception:
        current_app.logger.exception("Error al cambiar el estado de la persona.")
        flash("No fue posible cambiar el estado de la persona.", "danger")

    return redirect(
        url_for(
            "people.list_people",
            page=request.args.get("page", type=int),
            q=request.args.get("q") or None,
        )
    )
