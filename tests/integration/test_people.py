from datetime import date
from types import SimpleNamespace
import uuid

import pytest

from app import create_app
from app.modules.people import routes
from app.modules.people import services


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
    choices = {
        "ciudades": [("11", "Medellín (Antioquia)")],
        "generos": [("21", "Femenino")],
        "grupos_sanguineos": [("31", "O+")],
        "estados_civiles": [("41", "Soltero")],
    }
    monkeypatch.setattr(
        routes.services,
        "opciones_formulario",
        lambda _persona=None: choices,
    )
    monkeypatch.setattr(
        routes.services,
        "listar_personas_paginado",
        lambda *_args: Pagination([]),
    )
    with app.test_client() as test_client:
        with test_client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        yield test_client


def test_people_list_renders_crud_page(client):
    response = client.get("/people/")
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert "Listado de personas" in page
    assert 'id="crearPersonaModal"' in page
    assert 'id="editarPersonaModal"' in page
    assert "people.js" in page


def test_create_person_passes_person_fields_to_service(client, monkeypatch):
    calls = []
    monkeypatch.setattr(
        routes.services,
        "crear_persona",
        lambda **kwargs: calls.append(kwargs),
    )

    response = client.post(
        "/people/",
        data={
            "p_nombre": "Ana",
            "s_nombre": "María",
            "p_apellido": "Pérez",
            "s_apellido": "López",
            "f_nacimiento": "1990-04-15",
            "l_nacimiento": "11",
            "genero": "21",
            "gs_rh": "31",
            "estado_civil": "41",
            "activo": "y",
        },
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert len(calls) == 1
    assert calls[0]["p_nombre"] == "Ana"
    assert calls[0]["f_nacimiento"] == date(1990, 4, 15)
    assert calls[0]["l_nacimiento"] == 11
    assert calls[0]["genero"] == 21
    assert calls[0]["activo"] is True
    uuid.UUID(calls[0]["usuario_id"])


def test_edit_person_updates_fields_and_preserves_return_page(client, monkeypatch):
    person_id = uuid.uuid4()
    person = SimpleNamespace(
        id_persona=person_id,
        p_nombre="Ana",
        s_nombre=None,
        p_apellido="Pérez",
        s_apellido=None,
        f_nacimiento=None,
        l_nacimiento=None,
        genero=None,
        gs_rh=None,
        estado_civil=None,
        activo=True,
    )
    calls = []
    monkeypatch.setattr(routes.services, "obtener_persona", lambda _id: person)
    monkeypatch.setattr(
        routes.services,
        "editar_persona",
        lambda *args, **kwargs: calls.append((args, kwargs)),
    )

    response = client.post(
        f"/people/{person_id}/editar?page=2&q=ana",
        data={
            "p_nombre": "Ana María",
            "s_nombre": "",
            "p_apellido": "Pérez",
            "s_apellido": "López",
            "f_nacimiento": "",
            "l_nacimiento": "",
            "genero": "",
            "gs_rh": "",
            "estado_civil": "",
            "activo": "y",
        },
        follow_redirects=False,
    )

    assert response.status_code == 302
    assert response.location.endswith("/people/?page=2&q=ana")
    assert calls[0][0][0] == person_id
    assert calls[0][1]["p_nombre"] == "Ana María"
    assert calls[0][1]["activo"] is True


def test_invalid_edit_passes_form_state_to_external_javascript(client, monkeypatch):
    person_id = uuid.uuid4()
    person = SimpleNamespace(
        id_persona=person_id,
        p_nombre="Ana",
        s_nombre=None,
        p_apellido="Pérez",
        s_apellido=None,
        f_nacimiento=None,
        l_nacimiento=None,
        genero=None,
        gs_rh=None,
        estado_civil=None,
        activo=True,
    )
    monkeypatch.setattr(routes.services, "obtener_persona", lambda _id: person)

    response = client.post(
        f"/people/{person_id}/editar?page=2",
        data={
            "p_nombre": "",
            "s_nombre": "María",
            "p_apellido": "Pérez",
            "s_apellido": "",
            "f_nacimiento": "",
            "l_nacimiento": "",
            "genero": "",
            "gs_rh": "",
            "estado_civil": "",
            "activo": "y",
        },
    )
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'id="peopleEditState"' in page
    assert f'data-edit-url="/people/{person_id}/editar' in page
    assert 'data-s-nombre="María"' in page
    assert "people.js" in page
    assert 'document.getElementById("editarPersonaPNombre").value =' not in page


def test_status_route_uses_soft_deactivation(client, monkeypatch):
    person_id = uuid.uuid4()
    calls = []
    monkeypatch.setattr(
        routes.services,
        "cambiar_estado_persona",
        lambda *args: calls.append(args),
    )

    response = client.post(
        f"/people/{person_id}/estado?pagina=1",
        data={"activo": "false"},
    )

    assert response.status_code == 302
    assert calls[0][0] == person_id
    assert calls[0][1] is False
    uuid.UUID(calls[0][2])


def test_create_person_composes_name_and_sets_audit_user(monkeypatch):
    added = []
    monkeypatch.setattr(services.repositories, "agregar", added.append)
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    user_id = uuid.uuid4()
    person = services.crear_persona(
        " Ana ",
        " María ",
        " Pérez ",
        " López ",
        date(1990, 4, 15),
        11,
        21,
        31,
        41,
        True,
        user_id,
    )

    assert person is added[0]
    assert person.nombre == "Ana María Pérez López"
    assert person.created_user == user_id
    assert person.updated_user == user_id
