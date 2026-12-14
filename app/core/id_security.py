"""Cifrado reversible para identificadores expuestos en URLs y formularios."""

import base64
import hashlib
import json
from functools import wraps
from typing import Any, Callable
from uuid import UUID

from cryptography.fernet import Fernet, InvalidToken
from flask import abort, current_app


def _fernet() -> Fernet:
    """Construye el cifrador a partir de la clave secreta de la aplicación."""
    secret_key = current_app.config["SECRET_KEY"].encode("utf-8")
    derived_key = base64.urlsafe_b64encode(hashlib.sha256(secret_key).digest())
    return Fernet(derived_key)


def encode_id(value: Any) -> str:
    """Cifra un ID para que no sea legible ni manipulable en el cliente."""
    if isinstance(value, UUID):
        payload = {"type": "uuid", "value": str(value)}
    elif isinstance(value, int) and not isinstance(value, bool):
        payload = {"type": "int", "value": value}
    else:
        raise TypeError("Solo se pueden cifrar IDs enteros o UUID")

    serialized = json.dumps(payload, separators=(",", ":")).encode("utf-8")
    return _fernet().encrypt(serialized).decode("ascii")


def decode_id(token: str) -> int | UUID:
    """Descifra un ID y rechaza tokens alterados o con un tipo inválido."""
    try:
        payload = json.loads(_fernet().decrypt(token.encode("ascii")))
        if payload["type"] == "int":
            return int(payload["value"])
        if payload["type"] == "uuid":
            return UUID(payload["value"])
    except (
        InvalidToken,
        ValueError,
        TypeError,
        KeyError,
        json.JSONDecodeError,
        UnicodeEncodeError,
        UnicodeDecodeError,
    ):
        pass
    abort(404)


def decrypt_route_id(parameter_name: str) -> Callable:
    """Convierte automáticamente el parámetro cifrado de una ruta a su ID real."""
    def decorator(view: Callable) -> Callable:
        @wraps(view)
        def wrapped(*args: Any, **kwargs: Any) -> Any:
            if parameter_name not in kwargs:
                abort(404)
            kwargs[parameter_name] = decode_id(kwargs[parameter_name])
            return view(*args, **kwargs)

        return wrapped

    return decorator
