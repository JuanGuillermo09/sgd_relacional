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
from urllib.parse import urlparse
from PIL import Image, UnidentifiedImageError
from werkzeug.security import generate_password_hash

from app.extensions import db
from app.forms.perfil import CambiarClaveForm, PerfilForm
from app.models.usuarios import IamUsuarios
from app.modules.people import services as people_services
from app.core.session_security import registrar_firma_clave


bp = Blueprint("perfil", __name__)

FORMAT_EXTENSIONS = {"JPEG": ".jpg", "PNG": ".png", "WEBP": ".webp"}


def _guardar_imagen(archivo):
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
    except (Image.DecompressionBombError, UnidentifiedImageError, OSError) as error:
        raise ValueError("El archivo seleccionado no es una imagen válida.") from error

    archivo.stream.seek(0)
    nombre = f"{uuid.uuid4().hex}{FORMAT_EXTENSIONS[formato]}"
    carpeta = os.path.join(current_app.config["UPLOAD_FOLDER"], "avatar")
    os.makedirs(carpeta, exist_ok=True)
    archivo.save(os.path.join(carpeta, nombre))
    return f"avatar/{nombre}"


def _eliminar_imagen(ruta_imagen):
    if not ruta_imagen or ruta_imagen.replace("\\", "/") == "avatar/avatar.png":
        return
    ruta = os.path.normpath(ruta_imagen.replace("/", os.sep).replace("\\", os.sep))
    directorio, nombre = os.path.split(ruta)
    if directorio != "avatar" or not nombre or nombre in {".", ".."}:
        return
    try:
        os.remove(os.path.join(current_app.config["UPLOAD_FOLDER"], "avatar", nombre))
    except FileNotFoundError:
        pass


def _usuario_en_sesion():
    usuario = db.session.get(IamUsuarios, session.get("user_id"))
    if not usuario:
        session.clear()
        abort(401)
    return usuario


def _asignar_opciones(form, opciones):
    form.l_nacimiento.choices = [("", "Sin especificar"), *opciones["ciudades"]]
    form.genero.choices = [("", "Sin especificar"), *opciones["generos"]]
    form.gs_rh.choices = [("", "Sin especificar"), *opciones["grupos_sanguineos"]]
    form.estado_civil.choices = [("", "Sin especificar"), *opciones["estados_civiles"]]


def _conservar_ciudad_elegida(form):
    """Agrega la opción actual al selector si no vino precargada."""
    ciudad_id = form.l_nacimiento.data
    if not ciudad_id:
        return
    if any(str(valor) == str(ciudad_id) for valor, _ in form.l_nacimiento.choices):
        return
    ciudad = people_services.obtener_ciudad(ciudad_id)
    if ciudad:
        form.l_nacimiento.choices.append(
            (str(ciudad.id_ciudad), people_services.etiqueta_ciudad(ciudad))
        )


def _cargar_formulario(form, persona):
    opciones = people_services.opciones_formulario(persona)
    _asignar_opciones(form, opciones)
    if persona:
        form.p_nombre.data = persona.p_nombre
        form.s_nombre.data = persona.s_nombre
        form.p_apellido.data = persona.p_apellido
        form.s_apellido.data = persona.s_apellido
        form.f_nacimiento.data = persona.f_nacimiento
        form.l_nacimiento.data = persona.l_nacimiento
        form.genero.data = persona.genero
        form.gs_rh.data = persona.gs_rh
        form.estado_civil.data = persona.estado_civil
        form.activo.data = persona.activo


def contexto_perfil():
    """Prepara los datos del modal de perfil para el layout global."""
    if "user_id" not in session:
        return {"perfil_usuario": None, "perfil_persona": None, "perfil_form": None}

    usuario = db.session.get(IamUsuarios, session.get("user_id"))
    if not usuario or not usuario.persona:
        return {
            "perfil_usuario": usuario,
            "perfil_persona": None,
            "perfil_form": CambiarClaveForm() if usuario else None,
        }

    form = PerfilForm()
    _cargar_formulario(form, usuario.persona)
    return {
        "perfil_usuario": usuario,
        "perfil_persona": usuario.persona,
        "perfil_form": form,
    }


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


@bp.before_request
def requiere_sesion():
    if "user_id" not in session:
        return redirect(url_for("auth.login"))
    return None


@bp.route("/perfil/ciudades", methods=["GET"])
def buscar_ciudades():
    """Entrega ciudades para el buscador del perfil, sin exigir el módulo de personas."""
    selected_id = request.args.get("id", type=int)
    if selected_id is not None:
        ciudad = people_services.obtener_ciudad(selected_id)
        ciudades = [ciudad] if ciudad else []
    else:
        ciudades = people_services.buscar_ciudades(request.args.get("q", ""))
    return jsonify(
        [
            {
                "id": str(ciudad.id_ciudad),
                "nombre": people_services.etiqueta_ciudad(ciudad),
            }
            for ciudad in ciudades
        ]
    )


@bp.route("/perfil", methods=["GET", "POST"])
def mi_perfil():
    usuario = _usuario_en_sesion()
    persona = usuario.persona
    form = PerfilForm()

    if not persona:
        form = CambiarClaveForm()
        if form.validate_on_submit():
            ruta_imagen = None
            imagen_anterior = usuario.imagen
            try:
                ruta_imagen = _guardar_imagen(form.imagen.data)
                if ruta_imagen:
                    usuario.imagen = ruta_imagen
                if form.clave.data:
                    usuario.clave = generate_password_hash(form.clave.data)
                usuario.updated_user = usuario.id_usuario
                db.session.commit()
                if form.clave.data:
                    registrar_firma_clave(usuario)
                if ruta_imagen:
                    _eliminar_imagen(imagen_anterior)
                session["user_avatar"] = usuario.imagen
                flash("Perfil actualizado correctamente.", "success")
                return redirect(request.referrer or url_for("panel.panel"))
            except Exception:
                db.session.rollback()
                _eliminar_imagen(ruta_imagen)
                flash("No fue posible actualizar la contraseña.", "danger")
        return render_template(
            "perfil/perfil.html",
            usuario=usuario,
            persona=None,
            form=form,
        )

    _asignar_opciones(form, people_services.opciones_formulario(persona))
    if not form.is_submitted():
        _cargar_formulario(form, persona)

    if form.validate_on_submit():
        ruta_imagen = None
        imagen_anterior = usuario.imagen
        try:
            # El estado activo no se edita desde el perfil; se conserva el actual.
            form.activo.data = persona.activo
            ruta_imagen = _guardar_imagen(form.imagen.data)
            if ruta_imagen:
                usuario.imagen = ruta_imagen
            persona = people_services.editar_persona(
                persona.id_persona,
                **_datos_formulario(form),
                usuario_id=session["user_id"],
            )
            usuario.nombre = persona.nombre
            usuario.updated_user = usuario.id_usuario
            if form.clave.data:
                usuario.clave = generate_password_hash(form.clave.data)
            db.session.commit()
            if form.clave.data:
                registrar_firma_clave(usuario)
            if ruta_imagen:
                _eliminar_imagen(imagen_anterior)
            session["user_name"] = persona.nombre.upper()
            session["user_avatar"] = usuario.imagen
            flash("Perfil actualizado correctamente.", "success")
            referrer = request.referrer
            if referrer:
                parsed_referrer = urlparse(referrer)
                if not parsed_referrer.netloc or parsed_referrer.netloc == request.host:
                    return redirect(referrer)
            return redirect(url_for("panel.panel"))
        except Exception:
            db.session.rollback()
            _eliminar_imagen(ruta_imagen)
            flash("No fue posible actualizar el perfil.", "danger")
    _conservar_ciudad_elegida(form)
    return render_template(
        "perfil/perfil.html",
        usuario=usuario,
        persona=persona,
        form=form,
    )
