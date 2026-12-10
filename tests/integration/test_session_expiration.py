import json
import re
from datetime import timedelta
from time import time

from app import create_app
from app.core.constants import SESSION_EXPIRED_MESSAGE


def test_inactive_session_is_cleared_and_redirected_to_login():
    app = create_app()
    app.config.update(
        TESTING=True,
        PERMANENT_SESSION_LIFETIME=timedelta(seconds=30),
    )
    client = app.test_client()

    with client.session_transaction() as session:
        session["user_id"] = "test-user"
        session["_last_activity"] = time() - 31

    response = client.get("/panel")

    assert response.status_code == 302
    assert response.headers["Location"].endswith("/auth/login")

    with client.session_transaction() as session:
        assert "user_id" not in session
        assert session["_flashes"] == [("warning", SESSION_EXPIRED_MESSAGE)]

    login_page = client.get("/auth/login")
    assert login_page.status_code == 200
    flash_script = re.search(
        r'<script id="flash-messages" type="application/json">\s*(.*?)\s*</script>',
        login_page.get_data(as_text=True),
        re.DOTALL,
    )
    assert flash_script
    assert json.loads(flash_script.group(1)) == [
        ["warning", SESSION_EXPIRED_MESSAGE]
    ]


def test_active_session_is_permanent_and_exposes_timeout_configuration():
    app = create_app()
    app.config.update(TESTING=True)
    client = app.test_client()

    with client.session_transaction() as session:
        session["user_id"] = "test-user"

    response = client.get("/panel")

    assert response.status_code == 200
    timeout_ms = app.permanent_session_lifetime.total_seconds() * 1000
    assert f'data-session-timeout-ms="{timeout_ms}"'.encode() in response.data
    with client.session_transaction() as session:
        assert session.permanent
        assert "_last_activity" in session
