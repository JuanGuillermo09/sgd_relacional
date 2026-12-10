import pytest

from app import create_app
from app.routes import auth as routes


@pytest.fixture
def client():
    app = create_app()
    app.config.update(TESTING=True, WTF_CSRF_ENABLED=False)
    with app.test_client() as test_client:
        yield test_client


def test_refresh_after_recovery_post_does_not_send_another_email(client, monkeypatch):
    recovery_requests = []
    monkeypatch.setattr(
        routes.services,
        "solicitar_recuperacion",
        lambda usuario, _build_link: recovery_requests.append(usuario)
        or "a***@example.test",
    )

    response = client.post(
        "/auth/recuperar-clave",
        data={"usuario": "ana"},
    )

    assert response.status_code == 302
    assert response.headers["Location"].endswith("/auth/recuperar-clave")
    assert recovery_requests == ["ana"]

    redirected_page = client.get(response.headers["Location"])
    refreshed_page = client.get(response.headers["Location"])

    assert redirected_page.status_code == 200
    assert refreshed_page.status_code == 200
    assert recovery_requests == ["ana"]
