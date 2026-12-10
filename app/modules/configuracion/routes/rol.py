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
from app.modules.configuracion.forms.rol import RolForm
from app.modules.configuracion.services import rol as services

bp = Blueprint("roles", __name__)

@bp.before_request
def requiere_sesion():
    """Requiere una sesión antes de procesar rutas de roles."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    rol_id=None,
):
    """Prepara listado paginado y ambos formularios de alta y edición."""
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_roles_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    services.preparar_formulario(form)
    edit_form = edit_form if edit_form is not None else RolForm()
    services.preparar_formulario(edit_form)
    return render_template(
        "roles/roles_list.html",
        form=form,
        edit_form=edit_form,
        roles=paginated_results.items,
        role_assignments=services.obtener_asignaciones(paginated_results.items),
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        rol_id=rol_id,
    )

@bp.route("/", methods=["GET", "POST"])
def list_roles():
    """Muestra roles y procesa la creación de uno nuevo."""
    form = RolForm()
    services.preparar_formulario(form)

    if form.validate_on_submit():
        try:
            services.crear_rol(
                form.nombre.data,
                form.descripcion.data,
                form.activo.data,
                session["user_id"],
                form.permisos.data,
            )
            flash("Rol creado exitosamente.", "success")
            return redirect(url_for("configuracion.roles.list_roles"))
        except services.RolDuplicado:
            flash("Ya existe un rol con ese nombre.", "danger")
        except services.RolNombreReservado:
            flash("El nombre * está reservado para los permisos.", "danger")
        except services.RolAsignacionesInvalidas:
            flash("Las asignaciones seleccionadas ya no están disponibles.", "danger")
        except services.RolTICReservado:
            flash(
                "El rol TIC debe permanecer activo y conservar al menos un usuario activo.",
                "danger",
            )
        except Exception as e:
            current_app.logger.error(f"Error al crear el rol: {e}")
            flash("Ocurrió un error al crear el rol.", "danger")

    return _render_lista(
        form,
        abrir_modal_creacion=request.method == "POST",
    )



@bp.route("/<rol_id>/editar", methods=["POST"])
@decrypt_route_id("rol_id")
def edit_rol(rol_id):
    """Procesa cambios del rol y reabre el modal si falla la validación."""
    try:
        services.obtener_rol(rol_id)
    except services.RolNoEncontrado:
        abort(404)

    form = RolForm()
    services.preparar_formulario(form)

    if form.validate_on_submit():
        try:
            services.editar_rol(
                rol_id,
                form.nombre.data,
                form.descripcion.data,
                form.activo.data,
                session["user_id"],
                form.permisos.data,
            )
            flash("Rol editado exitosamente.", "success")
            return redirect(
                url_for(
                    "configuracion.roles.list_roles",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.RolNoEncontrado:
            abort(404)
        except services.RolDuplicado:
            flash("Ya existe un rol con ese nombre.", "danger")
        except services.RolNombreReservado:
            flash("El nombre * está reservado para los permisos.", "danger")
        except services.RolAsignacionesInvalidas:
            flash("Las asignaciones seleccionadas ya no están disponibles.", "danger")
        except services.RolTICReservado:
            flash(
                "El rol TIC debe permanecer activo y conservar al menos un usuario activo.",
                "danger",
            )
        except Exception as e:
            current_app.logger.error(f"Error al editar el rol: {e}")
            flash("Ocurrió un error al editar el rol.", "danger")

    return _render_lista(
        RolForm(),
        edit_form=form,
        abrir_modal_edicion=True,
        rol_id=rol_id,
    )
