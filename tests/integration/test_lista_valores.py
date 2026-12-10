from types import SimpleNamespace
import uuid

import pytest
from sqlalchemy.orm import configure_mappers

from app import create_app
from app.modules.configuracion.routes import lista_valores as routes
from app.modules.configuracion.services import lista_valores as services


def test_app_models_configure_mappers():
    create_app()
    configure_mappers()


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
        "listar_categorias",
        lambda: [SimpleNamespace(id_categoria=5, nombre="General")],
    )
    monkeypatch.setattr(
        routes.services,
        "listar_valores_paginado",
        lambda **_kwargs: Pagination([]),
    )
    with app.test_client() as test_client:
        with test_client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        yield test_client


def test_list_renders_values_page_and_correct_edit_endpoint(client, monkeypatch):
    value = SimpleNamespace(
        id_valor=42,
        id_categoria=5,
        nombre="Valor de prueba",
        codigo="TST",
        descripcion="Descripción",
        orden=0,
        activo=True,
        categoria=SimpleNamespace(nombre="General"),
    )
    monkeypatch.setattr(
        routes.services,
        "listar_valores_paginado",
        lambda **_kwargs: Pagination([value]),
    )

    response = client.get("/lista_valores/")
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'id="listaValoresPage"' in page
    assert 'data-lista-valores-url="/lista_valores/42/editar"' in page
    assert 'data-lista-valores-orden="0"' in page
    assert "Valor de prueba" in page
    assert 'id="crearListaValoresModal"' in page
    assert 'id="editarListaValoresModal"' in page


def test_create_value_passes_all_fields(client, monkeypatch):
    calls = []
    monkeypatch.setattr(
        routes.services,
        "crear_valor",
        lambda **kwargs: calls.append(kwargs),
    )

    response = client.post(
        "/lista_valores/",
        data={
            "nombre": "Valor nuevo",
            "id_categoria": "5",
            "codigo": "NEW",
            "descripcion": "Descripción nueva",
            "orden": "3",
            "activo": "y",
        },
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert len(calls) == 1
    assert calls[0]["nombre"] == "Valor nuevo"
    assert calls[0]["id_categoria"] == 5
    assert calls[0]["codigo"] == "NEW"
    assert calls[0]["descripcion"] == "Descripción nueva"
    assert calls[0]["orden"] == 3
    assert calls[0]["activo"] is True
    uuid.UUID(calls[0]["usuario_id"])


def test_edit_value_passes_all_fields(client, monkeypatch):
    value = SimpleNamespace(id_valor=42)
    calls = []
    monkeypatch.setattr(
        routes.services,
        "obtener_valor",
        lambda _valor_id: value,
    )
    monkeypatch.setattr(
        routes.services,
        "editar_valor",
        lambda **kwargs: calls.append(kwargs),
    )

    response = client.post(
        "/lista_valores/42/editar",
        data={
            "nombre": "Valor editado",
            "id_categoria": "5",
            "codigo": "UPD",
            "descripcion": "Descripción editada",
            "orden": "4",
            "activo": "y",
        },
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert calls[0]["valor_id"] == 42
    assert calls[0]["nombre"] == "Valor editado"
    assert calls[0]["codigo"] == "UPD"
    assert calls[0]["descripcion"] == "Descripción editada"
    assert calls[0]["orden"] == 4
    assert calls[0]["id_categoria"] == 5


def test_create_value_persists_optional_fields(monkeypatch):
    added = []
    monkeypatch.setattr(
        services.repositories,
        "get_by_categoria_y_nombre",
        lambda _categoria_id, _nombre: None,
    )
    monkeypatch.setattr(services.repositories, "agregar", added.append)
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    user_id = uuid.uuid4()
    value = services.crear_valor(
        "  Valor  ",
        5,
        "COD",
        "  ",
        1,
        True,
        user_id,
    )

    assert value is added[0]
    assert value.nombre == "Valor"
    assert value.id_categoria == 5
    assert value.codigo == "COD"
    assert value.descripcion is None
    assert value.orden == 1
    assert value.created_user == user_id


def test_update_value_persists_fields_and_audit_user(monkeypatch):
    value = SimpleNamespace(
        id_valor=42,
        nombre="Anterior",
        id_categoria=3,
        codigo="OLD",
        descripcion="Descripción anterior",
        orden=1,
        activo=True,
    )
    user_id = uuid.uuid4()
    monkeypatch.setattr(
        services.repositories,
        "get_by_id",
        lambda _valor_id: value,
    )
    monkeypatch.setattr(
        services.repositories,
        "get_by_categoria_y_nombre",
        lambda _categoria_id, _nombre: None,
    )
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    result = services.editar_valor(
        42,
        "  Nuevo  ",
        5,
        "NEW",
        "Descripción nueva",
        2,
        False,
        user_id,
    )

    assert result is value
    assert value.nombre == "Nuevo"
    assert value.id_categoria == 5
    assert value.codigo == "NEW"
    assert value.descripcion == "Descripción nueva"
    assert value.orden == 2
    assert value.activo is False
    assert value.updated_user == user_id
