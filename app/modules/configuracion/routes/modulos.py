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
from flask_wtf import FlaskForm

from app.core.constants import RECORDS_PER_PAGE
from app.core.id_security import decrypt_route_id
from app.modules.configuracion.forms.modulos import EstadoModuloForm
from app.modules.configuracion.services import modulos as services

bp = Blueprint("modulos", __name__)

@bp.before_request
def requiere_sesion():
    """Requiere sesión autenticada antes de entrar al blueprint."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))

def _render_lista(
    edit_form=None,
    abrir_modal_edicion=False,
    modulo_id=None,
    modulo_edicion=None,
):
    """Construye la pantalla paginada y conserva el estado del modal de edición."""
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_modulos_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    # Acciones de los módulos visibles en esta página
    acciones_por_modulo = {
        m.id_modulo: services.acciones_modulo(m) for m in paginated_results.items
    }
    return render_template(
        "modulos/modulos_list.html",
        sync_form=FlaskForm(),
        edit_form=edit_form if edit_form is not None else EstadoModuloForm(),
        modulos=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_edicion=abrir_modal_edicion,
        modulo_id=modulo_id,
        modulo_edicion=modulo_edicion,
        pagination_endpoint="configuracion.modulos.list_modulos",
        acciones_por_modulo=acciones_por_modulo,
    )

@bp.route("/", methods=["GET"])
def list_modulos():
    """Lista los módulos descubiertos mediante sincronización de Blueprints."""
    return _render_lista()


@bp.route("/<modulo_id>/editar", methods=["POST"])
@decrypt_route_id("modulo_id")
def edit_modulo(modulo_id):
    """Actualiza el estado del módulo y sincroniza sus permisos de endpoints."""
    try:
        modulo = services.obtener_modulo(modulo_id)
    except services.ModuloNoEncontrado:
        abort(404)

    form = EstadoModuloForm()
    if form.validate_on_submit():
        try:
            services.editar_modulo(
                modulo_id,
                modulo.nombre,
                modulo.descripcion,
                modulo.icono,
                modulo.endpoint,
                form.activo.data,
                session["user_id"],
            )
            flash("Módulo editado exitosamente.", "success")
            return redirect(
                url_for(
                    "configuracion.modulos.list_modulos",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.ModuloNoEncontrado:
            abort(404)
        except services.ModuloDuplicado:
            flash("Ya existe un módulo con ese nombre y endpoint.", "danger")
        except Exception as e:
            current_app.logger.error(f"Error al editar módulo: {e}")
            flash("Ocurrió un error al editar el módulo.", "danger")

    return _render_lista(
        edit_form=form,
        abrir_modal_edicion=True,
        modulo_id=modulo_id,
        modulo_edicion=modulo,
    )


@bp.route("/sincronizar", methods=["POST"])
def sync_modules():
    """Ejecuta la sincronización explícita solicitada desde la pantalla IAM."""
    if not FlaskForm().validate_on_submit():
        abort(400)
    try:
        created, removed = services.sincronizar_modulos(session["user_id"])
        flash(
            f"Sincronización completada: {created} módulos agregados y "
            f"{removed} huérfanos eliminados. También se actualizaron las acciones "
            "y los permisos globales de los módulos.",
            "success",
        )
    except Exception as e:
        current_app.logger.error(f"Error al sincronizar módulos: {e}")
        flash("Ocurrió un error al sincronizar los módulos.", "danger")
    return redirect(url_for("configuracion.modulos.list_modulos"))
