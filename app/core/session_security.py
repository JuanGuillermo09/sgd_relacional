"""Utilidades para invalidar la sesión cuando cambia la contraseña."""

import hashlib
import hmac

from flask import current_app, session

SESSION_PASSWORD_KEY = "_password_signature"


def firma_clave(clave):
    """Genera una firma irreversible de la clave guardada."""
    if not clave:
        return ""

    secreto = str(current_app.config["SECRET_KEY"]).encode("utf-8")
    valor = str(clave).encode("utf-8")
    return hmac.new(secreto, valor, hashlib.sha256).hexdigest()


def registrar_firma_clave(usuario):
    """Guarda en la sesión la firma de la clave vigente del usuario."""
    session[SESSION_PASSWORD_KEY] = firma_clave(usuario.clave)


def firma_clave_valida(usuario):
    """Comprueba si la clave cambió y, si no hay firma previa, la registra."""
    firma_actual = firma_clave(usuario.clave)
    firma_sesion = session.get(SESSION_PASSWORD_KEY)

    if not firma_sesion:
        session[SESSION_PASSWORD_KEY] = firma_actual
        return True

    return hmac.compare_digest(str(firma_sesion), firma_actual)
