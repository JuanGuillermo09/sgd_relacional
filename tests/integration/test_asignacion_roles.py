import uuid
from types import SimpleNamespace

import pytest

from app import create_app
from app.core import access_control
from app.routes import asignacion_roles as routes
from app.services import asignacion_roles as services


class Pagination:
    def __init__(self, items):
        self.items = items
        self.total = len(items)
        self.first = 1 if items else 0
        self.last = len(items)
        self.pages = 1
        self.page = 1
        self.has_prev = False
        self.has_next = False

    def iter_pages(self, **_kwargs):
        return [1] if self.total else []


@pytest.fixture
def client(monkeypatch):
    app = create_app()
    app.config.update(
        TESTING=True,
        WTF_CSRF_ENABLED=False,
        TEST_ACCESS_CONTROL_BYPASS=True,
    )
    monkeypatch.setattr(
        routes.services,
        "listar_usuarios_paginado",
        lambda *_args, **_kwargs: Pagination([]),
    )
    monkeypatch.setattr(routes.services.repositories, "listar", lambda: [])
    with app.test_client() as test_client:
        with test_client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        yield test_client


def test_legacy_assignment_page_redirects_to_user_module(client):
    response = client.get("/asignacion_roles/")

    assert response.status_code == 302
    assert response.headers["Location"].endswith("/usuarios/")


def test_assignment_route_saves_selected_roles(client, monkeypatch):
    roles = [
        SimpleNamespace(id_rol=4, nombre="Consulta", activo=True),
        SimpleNamespace(id_rol=5, nombre="Edición", activo=True),
    ]
    monkeypatch.setattr(
        routes.services.repositories,
        "listar",
        lambda: roles,
    )
    calls = []
    monkeypatch.setattr(
        routes.services,
        "asignar_roles_a_usuario",
        lambda *args: calls.append(args),
    )
    user_id = uuid.uuid4()
    actor_id = uuid.uuid4()
    with client.session_transaction() as session:
        session["user_id"] = str(actor_id)

    response = client.post(
        f"/asignacion_roles/{user_id}/roles",
        data={"roles": ["4", "5"]},
    )

    assert response.status_code == 302
    assert calls == [(user_id, [4, 5], str(actor_id))]


def test_assignment_url_is_forbidden_to_non_tic_users(client, monkeypatch):
    client.application.config["TEST_ACCESS_CONTROL_BYPASS"] = False
    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": {"asignacion_roles"},
            "permissions": {"*:*"},
            "is_tic": False,
        },
    )

    response = client.get("/asignacion_roles/")

    assert response.status_code == 403


def test_assignment_updates_relations_without_deleting_old_roles(monkeypatch):
    user_id = uuid.uuid4()
    actor_id = uuid.uuid4()
    old_assignment = SimpleNamespace(
        id_rol=1,
        activo=True,
        updated_user=None,
    )
    user = SimpleNamespace(
        id_usuario=user_id,
        activo=True,
        usuario_roles=[old_assignment],
    )
    roles = [
        SimpleNamespace(id_rol=1, nombre="Anterior", activo=True),
        SimpleNamespace(id_rol=2, nombre="Consulta", activo=True),
    ]
    commits = []
    monkeypatch.setattr(
        services.repositories,
        "get_usuario_by_id",
        lambda _user_id: user,
    )
    monkeypatch.setattr(services.repositories, "listar", lambda: roles)
    monkeypatch.setattr(
        services.repositories,
        "commit",
        lambda: commits.append(True),
    )

    result = services.asignar_roles_a_usuario(user_id, [2], actor_id)

    assert result is user
    assert old_assignment.activo is False
    assert old_assignment.updated_user == actor_id
    new_assignment = next(
        assignment for assignment in user.usuario_roles
        if assignment.id_rol == 2
    )
    assert new_assignment.activo is True
    assert new_assignment.created_user == actor_id
    assert commits == [True]


def test_assignment_cannot_remove_the_last_active_tic_role(monkeypatch):
    user_id = uuid.uuid4()
    user = SimpleNamespace(
        id_usuario=user_id,
        activo=True,
        usuario_roles=[
            SimpleNamespace(
                id_rol=1,
                activo=True,
                updated_user=None,
            )
        ],
    )
    tic_role = SimpleNamespace(id_rol=1, nombre="TIC", activo=True)
    monkeypatch.setattr(
        services.repositories,
        "get_usuario_by_id",
        lambda _user_id: user,
    )
    monkeypatch.setattr(
        services.repositories,
        "listar",
        lambda: [tic_role],
    )
    monkeypatch.setattr(
        services.repositories,
        "existe_usuario_activo_con_rol",
        lambda *_args: False,
    )
    monkeypatch.setattr(
        services.repositories,
        "bloquear_rol",
        lambda _role_id: None,
    )

    with pytest.raises(services.UltimoAdministradorTIC):
        services.asignar_roles_a_usuario(user_id, [], uuid.uuid4())

    assert user.usuario_roles[0].activo is True


def test_assignment_rejects_role_ids_that_do_not_exist(monkeypatch):
    user = SimpleNamespace(
        id_usuario=uuid.uuid4(),
        activo=True,
        usuario_roles=[],
    )
    monkeypatch.setattr(
        services.repositories,
        "get_usuario_by_id",
        lambda _user_id: user,
    )
    monkeypatch.setattr(services.repositories, "listar", lambda: [])

    with pytest.raises(services.RolesInvalidos):
        services.asignar_roles_a_usuario(
            user.id_usuario,
            [999],
            uuid.uuid4(),
        )
