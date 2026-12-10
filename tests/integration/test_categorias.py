from types import SimpleNamespace
import uuid

import pytest

from app import create_app
from app.modules.configuracion.routes import categorias as routes
from app.services import categorias as services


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
        "listar_categorias_paginado",
        lambda *_args, **_kwargs: Pagination([]),
    )
    with app.test_client() as test_client:
        with test_client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        yield test_client


def test_create_category_passes_code_and_redirect_renders_list(client, monkeypatch):
    created = []
    monkeypatch.setattr(
        routes.services,
        "crear_categoria",
        lambda *args: created.append(args),
    )

    response = client.post(
        "/categorias/",
        data={
            "nombre": "Área nueva",
            "codigo": "ARE",
            "descripcion": "Descripción",
            "activo": "y",
        },
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert created
    assert created[0][1] == "ARE"
    assert b'id="categoriaPage"' in response.data


def test_list_renders_edit_url_for_existing_category(client, monkeypatch):
    category = SimpleNamespace(
        id_categoria=42,
        nombre="Categoría de prueba",
        codigo="TST",
        descripcion="Descripción",
        activo=True,
    )
    monkeypatch.setattr(
        routes.services,
        "listar_categorias_paginado",
        lambda *_args, **_kwargs: Pagination([category]),
    )

    response = client.get("/categorias/")

    assert response.status_code == 200
    assert b'data-open-create-modal="false"' in response.data
    assert b'data-categoria-url="/categorias/editar/42"' in response.data
    assert b'data-categoria-row' in response.data


def test_invalid_create_reopens_modal_to_show_validation_errors(client):
    response = client.post(
        "/categorias/",
        data={"nombre": "", "codigo": "", "descripcion": ""},
    )
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'data-open-create-modal="true"' in page
    assert "Este campo es obligatorio." in page


def test_edit_route_renders_modal_with_edit_url(client, monkeypatch):
    category = SimpleNamespace(
        id_categoria=42,
        nombre="Categoría de prueba",
        codigo="TST",
        descripcion="Descripción",
        activo=True,
    )
    monkeypatch.setattr(
        routes.services,
        "obtener_categoria",
        lambda _categoria_id: category,
    )

    response = client.get("/categorias/editar/42")
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'id="categoriaPage"' in page
    assert 'data-open-edit-modal="true"' in page
    assert 'data-edit-url="/categorias/editar/42"' in page
    assert page.count("<textarea") == 2


def test_edit_route_returns_404_when_category_does_not_exist(client, monkeypatch):
    def missing_category(_categoria_id):
        raise services.CategoriaNoEncontrada()

    monkeypatch.setattr(routes.services, "obtener_categoria", missing_category)

    response = client.get("/categorias/editar/999")

    assert response.status_code == 404


def test_edit_category_updates_all_form_fields(client, monkeypatch):
    category = SimpleNamespace(
        id_categoria=42,
        nombre="Categoría original",
        codigo="OLD",
        descripcion="Descripción original",
        activo=True,
    )
    calls = []
    monkeypatch.setattr(
        routes.services,
        "obtener_categoria",
        lambda _categoria_id: category,
    )
    monkeypatch.setattr(
        routes.services,
        "actualizar_categoria",
        lambda *args: calls.append(args),
    )

    response = client.post(
        "/categorias/editar/42",
        data={
            "nombre": "Categoría actualizada",
            "codigo": "NEW",
            "descripcion": "Descripción actualizada",
            "activo": "y",
        },
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert calls
    assert calls[0][1:5] == (
        "Categoría actualizada",
        "NEW",
        "Descripción actualizada",
        True,
    )


def test_create_category_persists_code_and_normalizes_optional_fields(monkeypatch):
    added = []
    monkeypatch.setattr(services.repositories, "get_by_nombre", lambda _nombre: None)
    monkeypatch.setattr(services.repositories, "agregar", added.append)
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    user_id = uuid.uuid4()
    category = services.crear_categoria(
        "  Capacitación  ",
        "CAP",
        "  ",
        True,
        user_id,
    )

    assert category is added[0]
    assert category.nombre == "Capacitación"
    assert category.codigo == "CAP"
    assert category.descripcion is None
    assert category.created_user == user_id


def test_update_category_persists_code_and_audit_user(monkeypatch):
    category = SimpleNamespace(
        id_categoria=42,
        nombre="Nombre anterior",
        codigo="OLD",
        descripcion="Descripción anterior",
        activo=True,
    )
    user_id = uuid.uuid4()
    monkeypatch.setattr(
        services.repositories,
        "get_by_id",
        lambda _categoria_id: category,
    )
    monkeypatch.setattr(services.repositories, "get_by_nombre", lambda _nombre: None)
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    result = services.actualizar_categoria(
        42,
        "  Nombre nuevo  ",
        "NEW",
        "Descripción nueva",
        False,
        user_id,
    )

    assert result is category
    assert category.nombre == "Nombre nuevo"
    assert category.codigo == "NEW"
    assert category.descripcion == "Descripción nueva"
    assert category.activo is False
    assert category.updated_user == user_id
