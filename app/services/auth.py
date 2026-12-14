"""
SERVICIOS (lógica de negocio).

Qué va aquí:
    - Las reglas del módulo: validar credenciales, cifrar claves, generar
      tokens, enviar correos, calcular expiraciones.
    - Usa repositories.py para leer/guardar datos.

Qué NO va aquí:
    - Nada de HTTP: ni request, ni render_template, ni redirect, ni flash.
      Los servicios devuelven datos o lanzan excepciones; routes.py decide
      qué mostrarle al usuario.
"""
from datetime import datetime, timedelta
from html import escape

from bcrypt import checkpw, gensalt, hashpw
from flask import current_app
from itsdangerous import URLSafeTimedSerializer

from app.repositories import auth as repositories  # Importa el repositorio real de autenticacion.

from werkzeug.security import check_password_hash


def _normalizar_usuario(usuario):
    """Quita espacios accidentales del usuario antes de autenticarlo."""
    return usuario.strip() if isinstance(usuario, str) else usuario


# ---------------------------------------------------------------------
# Excepciones propias (routes.py las captura y muestra el mensaje)
# ---------------------------------------------------------------------
class CredencialesInvalidas(Exception):
    """Usuario inexistente, inactivo o clave incorrecta."""


class CorreoNoEnviado(Exception):
    """Falló el envío del correo de recuperación."""


def _ahora():
    """Fecha/hora local sin zona horaria (como se guarda en la BD)."""
    return datetime.now().replace(microsecond=0)  # Usa una fecha ingenua compatible con las columnas DateTime actuales.


# ---------------------------------------------------------------------
# Login
# ---------------------------------------------------------------------
def autenticar(user, password):
    """Valida usuario, estado activo y clave. Devuelve el usuario o lanza CredencialesInvalidas."""
    usuario = repositories.get_by_usuario(_normalizar_usuario(user))
    if not usuario or not usuario.activo:
        raise CredencialesInvalidas()
    if not _verificar_clave(usuario.clave, password):
        raise CredencialesInvalidas()
    return usuario


def _verificar_clave(clave_hash, password):
    """Verifica hashes bcrypt nuevos y hashes Werkzeug anteriores."""
    if not isinstance(clave_hash, str):
        return False

    if clave_hash.startswith(("$2a$", "$2b$", "$2y$")):
        try:
            return checkpw(
                password.encode("utf-8"),
                clave_hash.encode("utf-8"),
            )
        except ValueError:
            return False

    if clave_hash.startswith(("scrypt:", "pbkdf2:")):
        return check_password_hash(clave_hash, password)

    return False


def datos_de_sesion(usuario):
    """Diccionario con los datos que se guardan en la sesión tras el login."""
    # El id es UUID: se guarda como str porque la sesión se serializa a JSON.
    # TODO: user_rol y user_cargo (no están en iam_usuarios; vienen de otras tablas)
    return {
        "user_id": str(usuario.id_usuario),
        "user_persona_id": str(usuario.id_persona) if usuario.id_persona else None,
        "user_name": usuario.nombre.upper(),
        "user_email": usuario.correo,
        "user_avatar": usuario.imagen,
    }


# ---------------------------------------------------------------------
# Recuperar clave
# ---------------------------------------------------------------------
def ocultar_correo(correo):
    """Enmascara el correo para mostrarlo: abcd***yz@dominio.com."""
    nombre, dominio = correo.split("@", 1)
    if len(nombre) <= 6:
        oculto = nombre[:1] + "*" * (len(nombre) - 1)
    else:
        oculto = nombre[:4] + "*" * (len(nombre) - 6) + nombre[-2:]
    return f"{oculto}@{dominio}"


def generar_token(correo):
    """Genera un token firmado y con tiempo, a partir del correo."""
    s = URLSafeTimedSerializer(current_app.config.get("SECRET_KEY"))
    return s.dumps(correo, salt=current_app.config.get("SECURITY_PASSWORD_SALT"))


def _mensaje_restablecimiento(nombre, enlace):
    """Compone el correo HTML y escapa los valores que vienen del usuario."""
    nombre_seguro = escape(nombre or "usuario")
    enlace_seguro = escape(enlace, quote=True)
    return f"""\
<!doctype html>
<html lang="es">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Restablecimiento de contraseña | SGD</title>
</head>
<body style="margin:0;padding:0;background-color:#f5f3f8;font-family:Arial,Helvetica,sans-serif;color:#302b47;">
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0"
        style="background-color:#f5f3f8;padding:32px 12px;">
        <tr>
            <td align="center">
                <table role="presentation" width="600" cellspacing="0" cellpadding="0"
                    style="width:100%;max-width:600px;background-color:#ffffff;border:1px solid #eceaf3;border-radius:16px;overflow:hidden;">
                    <tr>
                        <td align="center" bgcolor="#a855f7"
                            style="padding:30px 24px;background-color:#a855f7;">
                            <p style="margin:0 0 8px;">
                                <font face="Arial,Helvetica,sans-serif" color="#ffffff" size="6">
                                    <b>SGD</b>
                                </font>
                            </p>
                            <p style="margin:0;">
                                <font face="Arial,Helvetica,sans-serif" color="#ffffff" size="2">
                                    <b>SISTEMA DE GESTIÓN DEL DESEMPEÑO</b>
                                </font>
                            </p>
                        </td>
                    </tr>
                    <tr>
                        <td style="padding:36px 36px 24px;">
                            <p style="margin:0 0 18px;font-size:16px;line-height:1.6;">Hola {nombre_seguro},</p>
                            <p style="margin:0 0 18px;font-size:15px;line-height:1.7;color:#514d63;">
                                Esperamos que te encuentres muy bien. Te escribimos desde SGD,
                                el <strong>Sistema de Gestión del Desempeño</strong> de la
                                <strong>Comunidad Bonaventuriana</strong>.
                            </p>
                            <div style="margin:24px 0;padding:18px 20px;border-left:4px solid #c084fc;background-color:#faf7ff;border-radius:8px;">
                                <p style="margin:0;font-size:15px;font-weight:600;line-height:1.6;color:#6d28d9;">
                                    Área donde la comunidad bonaventuriana realiza actividades para el crecimiento de todos.
                                </p>
                            </div>
                            <p style="margin:0 0 22px;font-size:15px;line-height:1.7;color:#514d63;">
                                Recibimos una solicitud para cambiar la contraseña de tu cuenta.
                                Puedes crear una nueva contraseña usando este botón:
                            </p>
                            <table role="presentation" cellspacing="0" cellpadding="0" align="center"
                                style="margin:0 auto 24px;">
                                <tr>
                                    <td align="center" bgcolor="#ec4899"
                                        style="border-radius:8px;background-color:#ec4899;">
                                        <a href="{enlace_seguro}" target="_blank"
                                            style="display:inline-block;padding:14px 28px;color:#ffffff !important;font-size:15px;font-weight:700;text-decoration:none;border-radius:8px;background-color:#ec4899;">
                                            <font face="Arial,Helvetica,sans-serif" color="#ffffff">
                                                <b>Restablecer mi contraseña</b>
                                            </font>
                                        </a>
                                    </td>
                                </tr>
                            </table>
                            <p style="margin:0 0 8px;font-size:13px;line-height:1.6;color:#514d63;">
                                Por seguridad, este enlace vence en <strong>1 hora</strong> y solo puede utilizarse una vez.
                                Después de restablecer la contraseña, el enlace quedará invalidado.
                            </p>
                            <p style="margin:18px 0 6px;font-size:12px;line-height:1.6;color:#74778a;">
                                Si el botón no funciona, copia y pega este enlace en tu navegador:
                            </p>
                            <p style="margin:0 0 20px;font-size:12px;line-height:1.6;word-break:break-all;">
                                <a href="{enlace_seguro}" target="_blank" style="color:#a855f7;">{enlace_seguro}</a>
                            </p>
                            <p style="margin:0;font-size:13px;line-height:1.7;color:#74778a;">
                                Si no solicitaste este cambio, puedes ignorar este mensaje. Si ya cambiaste tu contraseña,
                                no necesitas hacer nada más; este enlace de un solo uso ya no será válido.
                            </p>
                        </td>
                    </tr>
                    <tr>
                        <td align="center" style="padding:18px 24px;background-color:#fafafd;border-top:1px solid #f0eef5;">
                            <p style="margin:0;font-size:12px;line-height:1.6;color:#9293a1;">
                                Mensaje automático de SGD. Por favor, no respondas a este correo.<br>
                                Comunidad Bonaventuriana · Sistema de Gestión del Desempeño
                            </p>
                        </td>
                    </tr>
                </table>
            </td>
        </tr>
    </table>
</body>
</html>
"""


def enviar_correo(email, enlace, nombre):
    """Envía el correo con el enlace de restablecimiento usando la API de correo."""
    import json  # Convierte el mensaje del correo al formato JSON requerido por la API.
    from urllib.error import HTTPError, URLError  # Captura errores HTTP y de conexion sin dependencias externas.
    from urllib.request import Request, urlopen  # Envía el correo usando la librería estándar de Python.

    api_email = current_app.config.get("API_EMAIL")
    mensaje = _mensaje_restablecimiento(nombre, enlace)
    datos = json.dumps(
        {
            "email": email,
            "subject": "Restablecimiento de contraseña | SGD",
            "message": mensaje,
        }
    ).encode("utf-8")
    solicitud = Request(api_email, data=datos, headers={"Content-Type": "application/json"}, method="POST")  # Construye la solicitud POST.
    try:
        with urlopen(solicitud, timeout=15) as respuesta:  # Ejecuta la solicitud contra el servicio de correo.
            respuesta.read()  # Consume la respuesta para completar la petición.
    except (HTTPError, URLError, TimeoutError) as e:
        current_app.logger.error(f"Error al enviar correo: {e}")
        raise CorreoNoEnviado() from e


def solicitar_recuperacion(user, construir_enlace):
    """
    Genera el token (válido 1 hora), lo guarda y envía el correo.
    construir_enlace: función que recibe el token y devuelve la URL completa.
    Devuelve el correo ocultado, o None si el usuario no existe.
    """
    usuario = repositories.get_by_usuario(user)
    if not usuario:
        return None

    try:
        token = generar_token(usuario.correo)
        repositories.guardar_token_reset(
            usuario, token, _ahora() + timedelta(hours=1)
        )
    except Exception:
        repositories.rollback()
        raise

    enviar_correo(usuario.correo, construir_enlace(token), usuario.nombre)
    return ocultar_correo(usuario.correo)


# ---------------------------------------------------------------------
# Restablecer clave
# ---------------------------------------------------------------------
def obtener_usuario_por_token(token):
    """Devuelve el usuario si el token existe y no ha expirado; si no, None."""
    usuario = repositories.get_by_token_reset(token)
    if not usuario or usuario.token_reset_expires_date < _ahora():
        return None
    return usuario


def restablecer_clave(usuario, nueva_clave):
    """Cifra la nueva clave con bcrypt y la guarda."""
    clave_hash = hashpw(nueva_clave.encode("utf-8"), gensalt()).decode("utf-8")
    try:
        repositories.actualizar_clave(usuario, clave_hash)
    except Exception:
        repositories.rollback()
        raise
