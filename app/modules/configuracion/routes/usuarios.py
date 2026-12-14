import os
import uuid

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
from PIL import Image, UnidentifiedImageError

from app.core.constants import RECORDS_PER_PAGE
from app.core.id_security import decode_id, decrypt_route_id, encode_id
from app.core.session_security import registrar_firma_clave
from app.modules.configuracion.forms.usuarios import CrearUsuarioForm, EditarUsuarioForm
from app.services import asignacion_roles as role_services
from app.modules.configuracion.services import usuarios as services


bp = Blueprint("usuarios", __name__)

FORMAT_EXTENSIONS = {
    "JPEG": ".jpg",
    "PNG": ".png",
    "WEBP": ".webp",
}


@bp.before_request
def requiere_sesion():
    """Requiere sesión autenticada antes de entrar al blueprint."""
    if "user_id" not in session:
        return redirect(url_for("auth.login"))


def _guardar_imagen(archivo):
    """Valida y almacena una imagen en el directorio de avatares."""
    if not archivo or not archivo.filename:
        return None

    try:
        imagen = Image.open(archivo.stream)
        formato = imagen.format
        ancho, alto = imagen.size
        if ancho * alto > 20_000_000:
            raise ValueError("La imagen no puede superar los 20 megapíxeles.")
        if formato not in FORMAT_EXTENSIONS:
            raise ValueError("Usa una imagen PNG, JPG o WEBP.")
        imagen.verify()
    except ValueError:
        raise
    except (
        Image.DecompressionBombError,
        UnidentifiedImageError,
        OSError,
    ) as error:
        raise ValueError("El archivo seleccionado no es una imagen válida.") from error

    archivo.stream.seek(0)
    nombre_archivo = f"{uuid.uuid4().hex}{FORMAT_EXTENSIONS[formato]}"
    carpeta_avatares = os.path.join(current_app.config["UPLOAD_FOLDER"], "avatar")
    os.makedirs(carpeta_avatares, exist_ok=True)
    archivo.save(os.path.join(carpeta_avatares, nombre_archivo))
    return f"avatar/{nombre_archivo}"


def _eliminar_imagen_subida(ruta_imagen):
    """Elimina una imagen propia del directorio avatar, excepto la predeterminada."""
    if not ruta_imagen or ruta_imagen.replace("\\", "/") == "avatar/avatar.png":
        return

    ruta_normalizada = os.path.normpath(
        ruta_imagen.replace("/", os.sep).replace("\\", os.sep)
    )
    directorio, nombre_archivo = os.path.split(ruta_normalizada)
    if directorio != "avatar" or not nombre_archivo or nombre_archivo in {".", ".."}:
        current_app.logger.warning(
            "No se eliminó una imagen fuera del directorio de avatares: %s",
            ruta_imagen,
        )
        return

    ruta_archivo = os.path.join(
        current_app.config["UPLOAD_FOLDER"],
        "avatar",
        nombre_archivo,
    )
    try:
        os.remove(ruta_archivo)
    except FileNotFoundError:
        return
    except OSError:
        current_app.logger.exception("No se pudo limpiar la imagen subida: %s", ruta_archivo)


def _render_lista(
    form,
    edit_form=None,
    abrir_modal_creacion=False,
    abrir_modal_edicion=False,
    usuario_id=None,
    usuario_edicion=None,
):
    """Prepara listado paginado y valores de estado para los modales."""
    edit_form = edit_form if edit_form is not None else EditarUsuarioForm()
    if hasattr(form, "roles"):
        role_services.preparar_formulario(form)

    # Los selectores buscan por AJAX; solo se resuelve la persona ya elegida.
    selected_create_person = None
    id_persona_creacion = getattr(getattr(form, "id_persona", None), "data", None)
    if id_persona_creacion:
        selected_create_person = services.obtener_persona(id_persona_creacion)
    selected_edit_person = (
        getattr(usuario_edicion, "persona", None) if usuario_edicion else None
    )
    hay_personas_activas = services.hay_personas_activas()

    role_services.preparar_formulario(edit_form)
    search_text = request.args.get("q", "").strip()
    requested_page = max(request.args.get("page", 1, type=int), 1)
    paginated_results = services.listar_usuarios_paginado(
        requested_page=requested_page,
        records_per_page=RECORDS_PER_PAGE,
        search_text=search_text,
    )
    return render_template(
        "usuarios/usuarios_list.html",
        form=form,
        edit_form=edit_form,
        usuarios=paginated_results.items,
        pagination=paginated_results,
        search_query=search_text,
        abrir_modal_creacion=abrir_modal_creacion,
        abrir_modal_edicion=abrir_modal_edicion,
        usuario_id=usuario_id,
        usuario_edicion=usuario_edicion,
        selected_create_person=selected_create_person,
        selected_edit_person=selected_edit_person,
        hay_personas_activas=hay_personas_activas,
    )


@bp.route("/buscar-personas", methods=["GET"])
def buscar_personas():
    """Devuelve personas activas para el buscador de los modales de usuario."""
    personas = services.buscar_personas_activas(request.args.get("q", ""))
    return jsonify(
        [services.serializar_persona(persona) for persona in personas]
    )


@bp.route("/", methods=["GET"])
def list_usuarios():
    """Muestra los usuarios disponibles y el formulario de creación."""
    edit_id = request.args.get("editar")
    if edit_id:
        try:
            edit_id = decode_id(edit_id)
            if not isinstance(edit_id, uuid.UUID):
                abort(404)
        except ValueError:
            abort(404)
        try:
            usuario = services.obtener_usuario(edit_id)
        except services.UsuarioNoEncontrado:
            abort(404)

        edit_form = EditarUsuarioForm()
        edit_form.usuario.data = usuario.usuario
        edit_form.nombre.data = usuario.nombre
        edit_form.correo.data = usuario.correo
        edit_form.activo.data = usuario.activo
        edit_form.id_persona.data = usuario.id_persona
        edit_form.roles.data = [
            asignacion.id_rol
            for asignacion in usuario.usuario_roles
            if asignacion.activo
        ]
        return _render_lista(
            CrearUsuarioForm(),
            edit_form=edit_form,
            abrir_modal_edicion=True,
            usuario_id=edit_id,
            usuario_edicion=usuario,
        )
    return _render_lista(CrearUsuarioForm())


@bp.route("/", methods=["POST"])
def create_usuario():
    """Valida el alta y transforma errores del servicio en mensajes de interfaz."""
    form = CrearUsuarioForm()
    if form.validate_on_submit():
        try:
            usuario_creado = services.crear_usuario(
                form.nombre.data,
                form.usuario.data,
                form.correo.data,
                form.clave.data,
                form.activo.data,
                session["user_id"],
                id_persona=(
                    form.id_persona.data
                    if form.asociar_persona.data == "si"
                    else None
                ),
            )
            flash("Usuario creado exitosamente.", "success")
            return redirect(
                url_for(
                    "configuracion.usuarios.list_usuarios",
                    editar=encode_id(usuario_creado.id_usuario),
                )
            )
        except services.UsuarioDuplicado:
            flash("El nombre de usuario o correo ya existe.", "danger")
        except services.PersonaYaTieneUsuario as error:
            flash(
                f"Esta persona ya tiene un usuario asignado: {error.usuario}.",
                "danger",
            )
        except services.PersonaNoDisponible:
            form.id_persona.errors.append(
                "La persona seleccionada ya no está activa."
            )
            flash("Selecciona una persona activa.", "danger")
        except Exception as error:
            current_app.logger.exception("Error al crear el usuario: %s", error)
            flash("Ocurrió un error al crear el usuario.", "danger")
    else:
        flash("Por favor, corrija los errores en el formulario.", "danger")
    return _render_lista(form, abrir_modal_creacion=True)


@bp.route("/<usuario_id>/editar", methods=["POST"])
@decrypt_route_id("usuario_id")
def edit_usuario(usuario_id):
    """Valida la edición y conserva el modal abierto si encuentra errores."""
    try:
        usuario = services.obtener_usuario(usuario_id)
    except services.UsuarioNoEncontrado:
        abort(404)

    form = EditarUsuarioForm()
    role_services.preparar_formulario(form)
    if "id_persona" not in request.form:
        form.id_persona.data = getattr(usuario, "id_persona", None)
    if form.validate_on_submit():
        try:
            ruta_imagen = _guardar_imagen(form.imagen.data)
        except ValueError as error:
            form.imagen.errors.append(str(error))
            flash("Revisa la imagen seleccionada.", "danger")
            return _render_lista(
                CrearUsuarioForm(),
                edit_form=form,
                abrir_modal_edicion=True,
                usuario_id=usuario_id,
                usuario_edicion=usuario,
            )

        try:
            imagen_anterior = usuario.imagen
            services.editar_usuario(
                usuario_id,
                form.nombre.data,
                form.usuario.data,
                form.correo.data,
                ruta_imagen,
                form.activo.data,
                form.roles.data,
                session["user_id"],
                form.id_persona.data,
                form.clave.data,
            )
            # Si el administrador cambió su propia clave, su sesión debe seguir válida.
            if form.clave.data and str(usuario_id) == str(session.get("user_id")):
                registrar_firma_clave(usuario)
            if ruta_imagen and ruta_imagen != imagen_anterior:
                _eliminar_imagen_subida(imagen_anterior)
            flash("Usuario editado exitosamente.", "success")
            return redirect(
                url_for(
                    "configuracion.usuarios.list_usuarios",
                    page=request.args.get("page", type=int),
                    q=request.args.get("q") or None,
                )
            )
        except services.UsuarioDuplicado:
            _eliminar_imagen_subida(ruta_imagen)
            flash("El nombre de usuario o correo ya existe.", "danger")
        except services.PersonaYaTieneUsuario as error:
            _eliminar_imagen_subida(ruta_imagen)
            flash(
                f"Esta persona ya tiene un usuario asignado: {error.usuario}.",
                "danger",
            )
        except services.PersonaNoDisponible:
            _eliminar_imagen_subida(ruta_imagen)
            form.id_persona.errors.append(
                "La persona seleccionada ya no está activa."
            )
            flash("Selecciona una persona activa.", "danger")
        except role_services.RolesInvalidos:
            _eliminar_imagen_subida(ruta_imagen)
            form.roles.errors.append("La selección contiene roles no disponibles.")
            flash("Revisa los roles seleccionados.", "danger")
        except role_services.UltimoAdministradorTIC:
            _eliminar_imagen_subida(ruta_imagen)
            form.roles.errors.append(
                "Debe conservarse al menos un usuario activo con el rol TIC."
            )
            flash("No se puede retirar la última asignación activa del rol TIC.", "danger")
        except Exception as error:
            _eliminar_imagen_subida(ruta_imagen)
            current_app.logger.exception("Error al editar el usuario: %s", error)
            flash("Ocurrió un error al editar el usuario.", "danger")
    else:
        flash("Por favor, corrija los errores en el formulario.", "danger")

    return _render_lista(
        CrearUsuarioForm(),
        edit_form=form,
        abrir_modal_edicion=True,
        usuario_id=usuario_id,
        usuario_edicion=usuario,
    )
