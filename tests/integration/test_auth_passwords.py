from types import SimpleNamespace

import pytest
from bcrypt import gensalt, hashpw
from werkzeug.security import generate_password_hash

from app import create_app
from app.services import auth


@pytest.mark.parametrize(
    "password_hash",
    [
        lambda value: hashpw(value.encode("utf-8"), gensalt()).decode("utf-8"),
        lambda value: generate_password_hash(value),
    ],
)
def test_authentication_accepts_password_hash_formats(password_hash, monkeypatch):
    user = SimpleNamespace(
        clave=password_hash("Password for test"),
        activo=True,
    )
    monkeypatch.setattr(auth.repositories, "get_by_usuario", lambda _user: user)

    assert auth.autenticar("test-user", "Password for test") is user


def test_authentication_rejects_wrong_password_for_both_hash_formats(monkeypatch):
    for password_hash in (
        hashpw(b"Password for test", gensalt()).decode("utf-8"),
        generate_password_hash("Password for test"),
    ):
        user = SimpleNamespace(clave=password_hash, activo=True)
        monkeypatch.setattr(
            auth.repositories,
            "get_by_usuario",
            lambda _user, user=user: user,
        )

        with pytest.raises(auth.CredencialesInvalidas):
            auth.autenticar("test-user", "wrong password")


def test_password_reset_email_has_personalized_institutional_message_and_expiry():
    message = auth._mensaje_restablecimiento(
        "Ana Bonaventura",
        "https://example.test/reset?token=abc&next=home",
    )

    assert "Hola Ana Bonaventura," in message
    assert "Sistema de Gestión del Desempeño" in message
    assert "Comunidad Bonaventuriana" in message
    assert "Área donde la comunidad bonaventuriana realiza actividades para el crecimiento de todos." in message
    assert "vence en <strong>1 hora</strong>" in message
    assert "solo puede utilizarse una vez" in message
    assert "Después de restablecer la contraseña, el enlace quedará invalidado." in message
    assert "https://example.test/reset?token=abc&amp;next=home" in message
    assert 'bgcolor="#a855f7"' in message
    assert 'bgcolor="#ec4899"' in message
    assert 'color="#ffffff"' in message
    assert "<b>SGD</b>" in message
    assert "<b>SISTEMA DE GESTIÓN DEL DESEMPEÑO</b>" in message
    assert "<b>Restablecer mi contraseña</b>" in message


def test_password_reset_email_escapes_person_name_and_url():
    message = auth._mensaje_restablecimiento(
        "<Ana>",
        "https://example.test/reset?token=abc&next=<script>",
    )

    assert "Hola &lt;Ana&gt;," in message
    assert "<script>" not in message
    assert "token=abc&amp;next=&lt;script&gt;" in message


def test_recovery_request_sends_the_account_name_in_the_email(monkeypatch):
    user = SimpleNamespace(
        correo="ana@example.test",
        nombre="Ana Bonaventura",
    )
    sent = []
    monkeypatch.setattr(auth.repositories, "get_by_usuario", lambda _user: user)
    monkeypatch.setattr(auth, "generar_token", lambda _email: "single-use-token")
    monkeypatch.setattr(auth.repositories, "guardar_token_reset", lambda *_args: None)
    monkeypatch.setattr(auth, "enviar_correo", lambda *args: sent.append(args))

    with create_app().app_context():
        result = auth.solicitar_recuperacion(
            "ana",
            lambda token: f"https://example.test/reset/{token}",
        )

    assert result
    assert sent == [
        (
            "ana@example.test",
            "https://example.test/reset/single-use-token",
            "Ana Bonaventura",
        )
    ]
