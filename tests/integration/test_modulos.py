import re
import uuid
from types import SimpleNamespace

import pytest
from flask import Blueprint

from app import create_app
from app.modules.configuracion.models.modulos import IamModulos
from app.modules.configuracion.models.permisos import IamPermisos
from app.modules.configuracion.routes import modulos as routes
from app.modules.configuracion.services import modulos as services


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
        "listar_modulos_paginado",
        lambda *_args, **_kwargs: Pagination([]),
    )
    with app.test_client() as test_client:
        with test_client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        yield test_client


def test_module_list_renders_edit_url_and_correct_template(client, monkeypatch):
    module = SimpleNamespace(
        id_modulo=12,
        nombre="Reportes",
        descripcion="Generación de reportes",
        icono="description",
        endpoint="reports.index",
        activo=True,
        permisos=[],
    )
    monkeypatch.setattr(
        routes.services,
        "listar_modulos_paginado",
        lambda *_args, **_kwargs: Pagination([module]),
    )

    response = client.get("/modulos/")
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'id="modulosPage"' in page
    assert 'data-modulo-url="/modulos/12/editar"' in page
    assert "reports.index" in page
    assert "/static/configuration/modulos/modulos.js" in page


def test_modules_can_only_be_added_by_blueprint_sync(client):
    page_response = client.get("/modulos/")
    page = page_response.get_data(as_text=True)
    post_response = client.post(
        "/modulos/",
        data={
            "nombre": "Reportes",
            "endpoint": "reports.index",
        },
    )

    assert page_response.status_code == 200
    assert "Sincronizar módulos" in page
    assert "Nuevo módulo" not in page
    assert 'id="crearModuloModal"' not in page
    assert post_response.status_code == 405


def test_edit_module_only_updates_active_status(client, monkeypatch):
    module = SimpleNamespace(
        id_modulo=12,
        nombre="Reportes",
        descripcion="Descripción original",
        icono="description",
        endpoint="reports.index",
    )
    calls = []
    monkeypatch.setattr(
        routes.services,
        "obtener_modulo",
        lambda modulo_id: module if modulo_id == 12 else None,
    )
    monkeypatch.setattr(
        routes.services,
        "editar_modulo",
        lambda *args: calls.append(args),
    )

    response = client.post(
        "/modulos/12/editar",
        data={
            "nombre": "No debe cambiar",
            "descripcion": "No debe cambiar",
            "icono": "no-debe-cambiar",
            "endpoint": "no_debe_cambiar.index",
        },
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert len(calls) == 1
    assert calls[0][:6] == (
        12,
        "Reportes",
        "Descripción original",
        "description",
        "reports.index",
        False,
    )
    uuid.UUID(calls[0][6])


def test_edit_module_redirects_back_to_current_page_and_search(client, monkeypatch):
    module = SimpleNamespace(
        id_modulo=12,
        nombre="Reportes",
        descripcion="Descripción original",
        icono="description",
        endpoint="reports.index",
    )
    monkeypatch.setattr(routes.services, "obtener_modulo", lambda _id: module)
    monkeypatch.setattr(routes.services, "editar_modulo", lambda *_args: None)

    response = client.post(
        "/modulos/12/editar?page=3&q=reportes",
        data={"activo": "y"},
    )

    assert response.status_code == 302
    assert response.headers["Location"].endswith("/modulos/?page=3&q=reportes")


def test_module_edit_url_keeps_current_page(client, monkeypatch):
    module = SimpleNamespace(
        id_modulo=12,
        nombre="Reportes",
        descripcion="Generación de reportes",
        icono="description",
        endpoint="reports.index",
        activo=True,
        permisos=[],
    )
    pagination = Pagination([module])
    pagination.page = 3
    monkeypatch.setattr(
        routes.services,
        "listar_modulos_paginado",
        lambda *_args, **_kwargs: pagination,
    )

    response = client.get("/modulos/?page=3&q=reportes")

    assert response.status_code == 200
    assert 'data-modulo-url="/modulos/12/editar?page=3&amp;q=reportes"' in response.get_data(as_text=True)


def test_edit_module_rerender_paginates_to_module_list(client, monkeypatch):
    module = SimpleNamespace(
        id_modulo=12,
        nombre="Reportes",
        descripcion="Descripción original",
        icono="description",
        endpoint="reports.index",
    )
    pagination = Pagination([])
    pagination.pages = 2
    pagination.has_next = True
    pagination.next_num = 2
    pagination.iter_pages = lambda **_kwargs: [1, 2]
    monkeypatch.setattr(
        routes.services,
        "listar_modulos_paginado",
        lambda *_args, **_kwargs: pagination,
    )
    monkeypatch.setattr(routes.services, "obtener_modulo", lambda _id: module)

    def fail_update(*_args):
        raise RuntimeError("fallo simulado")

    monkeypatch.setattr(
        routes.services,
        "editar_modulo",
        fail_update,
    )

    response = client.post(
        "/modulos/12/editar",
        data={"activo": "y"},
    )
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'href="/modulos/?page=2"' in page
    assert 'value="reports.index"' in page


def test_module_sync_route_reports_changes(client, monkeypatch):
    calls = []
    monkeypatch.setattr(
        routes.services,
        "sincronizar_modulos",
        lambda user_id: calls.append(user_id) or (3, 1),
    )

    response = client.post(
        "/modulos/sincronizar",
        data={"csrf_token": "test-token"},
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert len(calls) == 1
    uuid.UUID(calls[0])


def test_module_sync_route_requires_the_rendered_csrf_token(monkeypatch):
    app = create_app()
    app.config.update(TESTING=True, TEST_ACCESS_CONTROL_BYPASS=True)
    monkeypatch.setattr(
        routes.services,
        "listar_modulos_paginado",
        lambda *_args, **_kwargs: Pagination([]),
    )
    calls = []
    monkeypatch.setattr(
        routes.services,
        "sincronizar_modulos",
        lambda user_id: calls.append(user_id) or (0, 0),
    )

    with app.test_client() as test_client:
        with test_client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        page = test_client.get("/modulos/").get_data(as_text=True)
        csrf_token = re.search(
            r'name="csrf_token"[^>]*value="([^"]+)"',
            page,
        ).group(1)

        response = test_client.post(
            "/modulos/sincronizar",
            data={"csrf_token": csrf_token},
        )

    assert response.status_code == 302
    assert len(calls) == 1


def test_update_module_saves_fields_and_audit_user(monkeypatch):
    module = SimpleNamespace(
        id_modulo=12,
        nombre="Anterior",
        descripcion="Descripción anterior",
        icono="old",
        endpoint="old.index",
        activo=True,
    )
    app = create_app()
    user_id = uuid.uuid4()
    monkeypatch.setattr(
        services.repositories,
        "get_by_id",
        lambda _modulo_id: module,
    )
    monkeypatch.setattr(
        services.repositories,
        "get_by_nombre_y_endpoint",
        lambda _nombre, _endpoint: None,
    )
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    with app.app_context():
        result = services.editar_modulo(
            12,
            "Nuevo",
            "Descripción nueva",
            "new",
            "new.index",
            False,
            user_id,
        )

    assert result is module
    assert module.nombre == "Nuevo"
    assert module.descripcion == "Descripción nueva"
    assert module.icono == "new"
    assert module.endpoint == "new.index"
    assert module.activo is False
    assert module.updated_user == user_id


def test_module_primary_key_and_permission_foreign_key_match_database_column():
    create_app()

    assert IamModulos.id_modulo.name == "id_modulos"
    assert "id_modulos" in IamModulos.__table__.c
    foreign_key = next(iter(IamPermisos.modulo_id.property.columns[0].foreign_keys))
    assert foreign_key.target_fullname == "iam_modulos.id_modulos"


def test_editing_module_syncs_registered_actions_and_preserves_wildcard(
    monkeypatch,
):
    app = create_app()
    demo_blueprint = Blueprint("access_demo", __name__)
    demo_blueprint.add_url_rule("/items", "list_items", lambda: "ok")
    demo_blueprint.add_url_rule("/items/edit", "edit_item", lambda: "ok")
    app.register_blueprint(demo_blueprint)

    actor = uuid.uuid4()
    module = IamModulos(
        nombre="access_demo",
        endpoint="list_items",
        permisos=[
            IamPermisos(accion="old_action"),
            IamPermisos(accion="*"),
        ],
    )
    added = []
    removed = []
    monkeypatch.setattr(
        services.repositories,
        "agregar_permiso",
        added.append,
    )
    monkeypatch.setattr(
        services.repositories,
        "eliminar_permiso",
        removed.append,
    )

    with app.app_context():
        created_count, removed_count = services.sincronizar_acciones(
            module,
            actor,
        )

    assert created_count == 2
    assert removed_count == 1
    assert {permission.accion for permission in added} == {
        "list_items",
        "edit_item",
    }
    assert [permission.accion for permission in removed] == ["old_action"]


def test_module_sync_adds_new_blueprints_inactive_and_disables_stale_modules(
    monkeypatch,
):
    app = create_app()
    demo_blueprint = Blueprint("access_demo", __name__)
    demo_blueprint.add_url_rule("/items", "list_items", lambda: "ok")
    app.register_blueprint(demo_blueprint)

    stale_module = SimpleNamespace(
        nombre="removed",
        endpoint="removed.index",
        activo=True,
    )
    added = []
    commits = []
    monkeypatch.setattr(services.repositories, "listar", lambda: [stale_module])
    monkeypatch.setattr(services.repositories, "agregar", added.append)
    monkeypatch.setattr(
        services.repositories,
        "get_by_nombre",
        lambda _name: None,
    )
    global_permissions = []
    monkeypatch.setattr(
        services.repositories,
        "agregar_permiso",
        global_permissions.append,
    )
    monkeypatch.setattr(
        services.repositories,
        "commit",
        lambda: commits.append(True),
    )

    with app.app_context():
        created_count, deactivated_count = services.sincronizar_modulos(
            uuid.uuid4()
        )

    assert any(module.nombre == "access_demo" for module in added)
    assert all(
        not module.activo
        for module in added
        if module.nombre != "*"
    )
    assert any(module.nombre == "*" and module.activo for module in added)
    assert any(permission.accion == "*" for permission in global_permissions)
    assert any(permission.accion == "list_items" for permission in global_permissions)
    demo_actions = {
        permission.accion
        for permission in global_permissions
        if permission.modulo.nombre == "access_demo"
    }
    assert demo_actions == {"*", "list_items"}
    assert stale_module.activo is False
    assert created_count == len([module for module in added if module.nombre != "*"])
    assert deactivated_count == 1
    assert commits == [True]
