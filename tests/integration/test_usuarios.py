from io import BytesIO
import re
import uuid
from types import SimpleNamespace
from urllib.parse import unquote

from PIL import Image
import pytest
from werkzeug.security import check_password_hash

import app as app_module
from app import create_app
from app.core.id_security import decode_id, encode_id
from app.core.session_security import SESSION_PASSWORD_KEY, firma_clave
from app.extensions import db
from app.models.usuarios import IamUsuarios
from app.modules.configuracion.routes import usuarios as routes
from app.modules.configuracion.services import usuarios as services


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
def client(monkeypatch, tmp_path):
    app = create_app()
    app.config.update(
        TESTING=True,
        WTF_CSRF_ENABLED=False,
        TEST_ACCESS_CONTROL_BYPASS=True,
        UPLOAD_FOLDER=str(tmp_path),
    )
    monkeypatch.setattr(
        routes.services,
        "listar_usuarios_paginado",
        lambda *_args, **_kwargs: Pagination([]),
    )
    monkeypatch.setattr(
        routes.services,
        "listar_personas_activas",
        lambda: [],
    )
    monkeypatch.setattr(routes.services, "hay_personas_activas", lambda: False)
    monkeypatch.setattr(routes.role_services.repositories, "listar", lambda: [])
    with app.app_context():
        active_user = (
            db.session.query(IamUsuarios)
            .filter(IamUsuarios.activo.is_(True))
            .first()
        )
        user_id = str(active_user.id_usuario)
        password_signature = firma_clave(active_user.clave)

        with app.test_client() as test_client:
            with test_client.session_transaction() as session:
                session["user_id"] = user_id
                session["_user_id"] = user_id
                session[SESSION_PASSWORD_KEY] = password_signature
            yield test_client


def _png_upload():
    image = Image.new("RGB", (4, 4), color="purple")
    stream = BytesIO()
    image.save(stream, format="PNG")
    stream.seek(0)
    return stream


def test_create_user_uses_default_avatar_without_assigning_roles(client, monkeypatch):
    calls = []
    created_user = SimpleNamespace(id_usuario=uuid.uuid4())
    monkeypatch.setattr(
        routes.services,
        "crear_usuario",
        lambda *args, **kwargs: (
            calls.append((args, kwargs)),
            created_user,
        )[1],
    )

    response = client.post(
        "/usuarios/",
        data={
            "usuario": "ana",
            "nombre": "Ana Pérez",
            "correo": "ana@example.com",
            "clave": "password",
            "confirmar_clave": "password",
            "activo": "y",
            "asociar_persona": "no",
        },
    )

    assert response.status_code == 302
    location = response.headers["Location"]
    assert location.startswith("/usuarios/?editar=")
    assert decode_id(unquote(location.split("editar=", 1)[1])) == created_user.id_usuario
    assert len(calls) == 1
    assert calls[0][0][:4] == ("Ana Pérez", "ana", "ana@example.com", "password")
    assert calls[0][0][4] is True
    assert uuid.UUID(calls[0][0][5])
    assert calls[0][1]["id_persona"] is None


def test_create_user_can_associate_an_active_person(client, monkeypatch):
    person_id = uuid.uuid4()
    person = SimpleNamespace(id_persona=person_id, nombre="Persona Activa")
    created_user = SimpleNamespace(id_usuario=uuid.uuid4())
    monkeypatch.setattr(
        routes.services,
        "listar_personas_activas",
        lambda: [person],
    )
    calls = []
    monkeypatch.setattr(
        routes.services,
        "crear_usuario",
        lambda *args, **kwargs: (
            calls.append((args, kwargs)),
            created_user,
        )[1],
    )

    response = client.post(
        "/usuarios/",
        data={
            "usuario": "ana",
            "nombre": "Ana Pérez",
            "correo": "ana@example.com",
            "clave": "password",
            "confirmar_clave": "password",
            "activo": "y",
            "asociar_persona": "si",
            "id_persona": str(person_id),
        },
    )

    assert response.status_code == 302
    location = response.headers["Location"]
    assert location.startswith("/usuarios/?editar=")
    assert decode_id(unquote(location.split("editar=", 1)[1])) == created_user.id_usuario
    assert calls[0][1]["id_persona"] == person_id


def test_created_user_edit_url_opens_prefilled_edit_modal(client, monkeypatch):
    user_id = uuid.uuid4()
    role = SimpleNamespace(id_rol=5, nombre="TIC", activo=True)
    user = SimpleNamespace(
        id_usuario=user_id,
        usuario="ana",
        nombre="Ana Pérez",
        correo="ana@example.com",
        imagen="avatar/avatar.png",
        activo=True,
        id_persona=None,
        usuario_roles=[SimpleNamespace(id_rol=5, activo=True)],
    )
    monkeypatch.setattr(routes.services, "obtener_usuario", lambda _id: user)
    monkeypatch.setattr(routes.role_services.repositories, "listar", lambda: [role])

    response = client.get(f"/usuarios/?editar={encode_id(user_id)}")
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'data-open-edit-modal="true"' in page
    edit_url = re.search(r'data-edit-url="([^"]+)"', page)
    assert edit_url is not None
    edit_path = unquote(edit_url.group(1)).split("?", 1)[0]
    assert edit_path.endswith("/editar")
    assert decode_id(edit_path.split("/")[-2]) == user_id
    assert 'value="ana"' in page
    assert 'value="Ana Pérez"' in page
    assert re.search(
        r'name="roles"\s+value="5"\s+data-choice\s+checked',
        page,
    )


def test_create_user_requires_person_when_association_is_selected(
    client,
    monkeypatch,
):
    person = SimpleNamespace(id_persona=uuid.uuid4(), nombre="Persona Activa")
    monkeypatch.setattr(
        routes.services,
        "listar_personas_activas",
        lambda: [person],
    )
    calls = []
    monkeypatch.setattr(
        routes.services,
        "crear_usuario",
        lambda *args, **kwargs: calls.append((args, kwargs)),
    )

    response = client.post(
        "/usuarios/",
        data={
            "usuario": "ana",
            "nombre": "Ana Pérez",
            "correo": "ana@example.com",
            "clave": "password",
            "confirmar_clave": "password",
            "asociar_persona": "si",
            "id_persona": "",
        },
    )

    assert response.status_code == 200
    assert "Selecciona la persona que deseas asociar." in response.get_data(as_text=True)
    assert calls == []


def test_user_list_shows_photo_upload_and_role_picker_only_in_edit_modal(client):
    page = client.get("/usuarios/").get_data(as_text=True)

    assert 'enctype="multipart/form-data"' in page
    assert 'id="crearUsuarioImagenPreview"' not in page
    assert 'id="crearUsuarioImagen"' not in page
    assert 'id="editarUsuarioImagenPreview"' in page
    assert "usuarios.js" in page
    assert 'id="crearUsuarioRolesPicker"' not in page
    assert 'id="editarUsuarioRolesPicker"' in page
    assert 'id="crearUsuarioConfirmarClave"' in page
    assert 'id="crearUsuarioAsociarPersona"' in page
    assert 'id="crearUsuarioBuscarPersona"' in page
    assert 'id="crearUsuarioIdPersona"' in page
    assert "No hay personas activas disponibles para asociar." in page
    assert "role-choice-list" in page
    assert page.count("modal-dialog-centered modal-lg user-form-dialog") == 2
    assert "modal-dialog-scrollable" not in page
    assert "<th>Estado</th>" in page
    assert 'colspan="6" class="tabla-empty"' in page


def test_create_user_rejects_mismatched_password_confirmation(client, monkeypatch):
    calls = []
    monkeypatch.setattr(
        routes.services,
        "crear_usuario",
        lambda *args: calls.append(args),
    )

    response = client.post(
        "/usuarios/",
        data={
            "usuario": "ana",
            "nombre": "Ana Pérez",
            "correo": "ana@example.com",
            "clave": "password-one",
            "confirmar_clave": "password-two",
        },
    )
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert "Las contraseñas no coinciden." in page
    assert calls == []


def test_user_page_highlights_only_configuration_menu(client, monkeypatch):
    monkeypatch.setattr(
        app_module,
        "visible_modules",
        lambda: [
            SimpleNamespace(
                nombre="paises",
                endpoint="paises.list_paises",
                descripcion="Países",
            )
        ],
    )

    page = client.get("/usuarios/").get_data(as_text=True)
    document_menu = re.search(
        r'<button\s+class="([^"]*)"[^>]*aria-controls="documentalSubmenu"',
        page,
    )
    configuration_menu = re.search(
        r'<button\s+class="([^"]*)"[^>]*aria-controls="configSubmenu"',
        page,
    )

    assert document_menu is not None
    assert "active" not in document_menu.group(1).split()
    assert configuration_menu is not None
    assert "active" in configuration_menu.group(1).split()


def test_user_list_shows_current_photo_in_edit_modal(client, monkeypatch):
    role = SimpleNamespace(id_rol=4, nombre="Consulta", activo=True)
    user = SimpleNamespace(
        id_usuario=uuid.uuid4(),
        usuario="ana",
        nombre="Ana Pérez",
        correo="ana@example.com",
        imagen="avatar/ana.png",
        activo=True,
        usuario_roles=[
            SimpleNamespace(
                id_rol=4,
                activo=True,
                rol=role,
            )
        ],
    )
    monkeypatch.setattr(routes.role_services.repositories, "listar", lambda: [role])
    monkeypatch.setattr(
        routes.services,
        "listar_usuarios_paginado",
        lambda *_args, **_kwargs: Pagination([user]),
    )

    page = client.get("/usuarios/").get_data(as_text=True)

    assert 'data-usuario-imagen-url="/static/uploads/avatar/ana.png"' in page
    assert 'src="/static/uploads/avatar/ana.png"' in page
    assert "Consulta" in page
    assert "data-usuario-roles='[4]'" in page


def test_user_list_exposes_current_person_for_edit_modal(client, monkeypatch):
    person_id = uuid.uuid4()
    person = SimpleNamespace(
        id_persona=person_id,
        nombre="Persona Asociada",
        activo=True,
    )
    user = SimpleNamespace(
        id_usuario=uuid.uuid4(),
        usuario="ana",
        nombre="Persona Asociada",
        correo="ana@example.com",
        imagen="avatar/ana.png",
        activo=True,
        id_persona=person_id,
        persona=person,
        usuario_roles=[],
    )
    monkeypatch.setattr(
        routes.services,
        "listar_usuarios_paginado",
        lambda *_args, **_kwargs: Pagination([user]),
    )

    page = client.get("/usuarios/").get_data(as_text=True)

    assert f'data-usuario-persona-id="{person_id}"' in page
    assert 'data-usuario-persona-name="Persona Asociada"' in page


def test_edit_user_passes_selected_person_to_service(client, monkeypatch):
    user_id = uuid.uuid4()
    person_id = uuid.uuid4()
    user = SimpleNamespace(
        id_usuario=user_id,
        usuario="ana",
        nombre="Ana Pérez",
        correo="ana@example.com",
        imagen="avatar/ana.png",
        activo=True,
        id_persona=None,
    )
    person = SimpleNamespace(id_persona=person_id, nombre="Persona Asociada")
    calls = []
    monkeypatch.setattr(routes.services, "obtener_usuario", lambda _id: user)
    monkeypatch.setattr(
        routes.services,
        "listar_personas_activas",
        lambda: [person],
    )
    monkeypatch.setattr(
        routes.services,
        "editar_usuario",
        lambda *args: calls.append(args),
    )

    response = client.post(
        f"/usuarios/{encode_id(user_id)}/editar",
        data={
            "usuario": "ana",
            "nombre": "Persona Asociada",
            "correo": "ana@example.com",
            "activo": "y",
            "id_persona": str(person_id),
            "roles": [],
        },
    )

    assert response.status_code == 302
    assert calls[0][-2] == person_id


def test_edit_user_rejects_non_image_upload(client, monkeypatch):
    calls = []
    user_id = uuid.uuid4()
    user = SimpleNamespace(
        id_usuario=user_id,
        usuario="ana",
        nombre="Ana Pérez",
        correo="ana@example.com",
        imagen="avatar/current.png",
        activo=True,
        usuario_roles=[],
    )
    monkeypatch.setattr(routes.services, "obtener_usuario", lambda _id: user)
    monkeypatch.setattr(
        routes.services,
        "editar_usuario",
        lambda *args: calls.append(args),
    )

    response = client.post(
        f"/usuarios/{encode_id(user_id)}/editar",
        data={
            "usuario": "ana",
            "nombre": "Ana Pérez",
            "correo": "ana@example.com",
            "roles": [],
            "imagen": (BytesIO(b"not an image"), "avatar.png"),
        },
        content_type="multipart/form-data",
    )

    page = response.get_data(as_text=True)
    assert response.status_code == 200
    assert "El archivo seleccionado no es una imagen válida." in page
    assert calls == []


def test_edit_user_accepts_uuid_and_preserves_photo_when_no_new_file(client, monkeypatch):
    role = SimpleNamespace(id_rol=4, nombre="Consulta", activo=True)
    monkeypatch.setattr(routes.role_services.repositories, "listar", lambda: [role])
    user_id = uuid.uuid4()
    user = SimpleNamespace(
        id_usuario=user_id,
        usuario="ana",
        nombre="Ana Pérez",
        correo="ana@example.com",
        imagen="avatar/current.png",
        activo=True,
    )
    calls = []
    monkeypatch.setattr(routes.services, "obtener_usuario", lambda _id: user)
    monkeypatch.setattr(
        routes.services,
        "editar_usuario",
        lambda *args: calls.append(args),
    )

    response = client.post(
        f"/usuarios/{encode_id(user_id)}/editar?page=3&q=ana",
        data={
            "usuario": "ana",
            "nombre": "Ana María Pérez",
            "correo": "ana@example.com",
            "activo": "y",
            "roles": ["4"],
        },
    )

    assert response.status_code == 302
    assert response.headers["Location"].endswith("/usuarios/?page=3&q=ana")
    assert calls[0][0] == user_id
    assert calls[0][4] is None
    assert calls[0][6] == [4]


@pytest.mark.parametrize(
    ("current_image", "old_image_should_remain"),
    [
        ("avatar/current.png", False),
        ("avatar/avatar.png", True),
    ],
)
def test_edit_user_replaces_uploaded_photo_but_keeps_default_avatar(
    client,
    monkeypatch,
    tmp_path,
    current_image,
    old_image_should_remain,
):
    user_id = uuid.uuid4()
    user = SimpleNamespace(
        id_usuario=user_id,
        usuario="ana",
        nombre="Ana Pérez",
        correo="ana@example.com",
        imagen=current_image,
        activo=True,
    )
    old_image_path = tmp_path / current_image
    old_image_path.parent.mkdir(parents=True, exist_ok=True)
    old_image_path.write_bytes(b"old avatar")
    monkeypatch.setattr(routes.services, "obtener_usuario", lambda _id: user)
    monkeypatch.setattr(routes.services, "editar_usuario", lambda *_args: user)

    response = client.post(
        f"/usuarios/{encode_id(user_id)}/editar",
        data={
            "usuario": "ana",
            "nombre": "Ana Pérez",
            "correo": "ana@example.com",
            "activo": "y",
            "roles": [],
            "imagen": (_png_upload(), "new-avatar.png"),
        },
        content_type="multipart/form-data",
    )

    assert response.status_code == 302
    assert response.headers["Location"].endswith("/usuarios/")
    assert old_image_path.exists() is old_image_should_remain
    assert len(list((tmp_path / "avatar").glob("*.png"))) == (
        2 if old_image_should_remain else 1
    )


def test_create_user_hashes_password_and_sets_audit_fields(monkeypatch):
    app = create_app()
    actor_id = uuid.uuid4()
    created = []
    committed = []
    monkeypatch.setattr(services.repositories, "get_by_usuario", lambda _value: None)
    monkeypatch.setattr(services.repositories, "get_by_correo", lambda _value: None)
    monkeypatch.setattr(services.repositories, "agregar", created.append)
    monkeypatch.setattr(
        services.role_services,
        "asignar_roles_a_usuario",
        lambda *_args, **_kwargs: pytest.fail("No se asignan roles al crear."),
    )
    monkeypatch.setattr(services.repositories, "commit", lambda: committed.append(True))

    with app.app_context():
        user = services.crear_usuario(
            "Ana Pérez",
            "ana",
            "ana@example.com",
            "password",
            True,
            actor_id,
        )

    assert user is created[0]
    assert check_password_hash(user.clave, "password")
    assert user.imagen == "avatar/avatar.png"
    assert user.created_user == actor_id
    assert user.updated_user == actor_id
    assert committed == [True]


def test_create_user_saves_selected_person_association(monkeypatch):
    app = create_app()
    actor_id = uuid.uuid4()
    person_id = uuid.uuid4()
    created = []
    monkeypatch.setattr(services.repositories, "get_by_usuario", lambda _value: None)
    monkeypatch.setattr(services.repositories, "get_by_correo", lambda _value: None)
    person = SimpleNamespace(nombre="Persona Seleccionada")
    monkeypatch.setattr(
        services.repositories,
        "get_persona_activa",
        lambda value: person if value == person_id else None,
    )
    monkeypatch.setattr(services.repositories, "agregar", created.append)
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    with app.app_context():
        user = services.crear_usuario(
            "Ana Pérez",
            "ana",
            "ana@example.com",
            "password",
            True,
            actor_id,
            id_persona=person_id,
        )

    assert user is created[0]
    assert user.id_persona == person_id
    assert user.nombre == "Persona Seleccionada"


def test_edit_user_updates_or_removes_person_association(monkeypatch):
    app = create_app()
    actor_id = uuid.uuid4()
    user_id = uuid.uuid4()
    person_id = uuid.uuid4()
    person = SimpleNamespace(nombre="Persona Seleccionada")
    user = SimpleNamespace(
        id_usuario=user_id,
        id_persona=None,
        nombre="Nombre anterior",
        usuario="ana",
        correo="ana@example.com",
        imagen="avatar/ana.png",
        activo=True,
    )
    monkeypatch.setattr(services, "obtener_usuario", lambda _id: user)
    monkeypatch.setattr(services.repositories, "get_by_usuario", lambda _value: None)
    monkeypatch.setattr(services.repositories, "get_by_correo", lambda _value: None)
    monkeypatch.setattr(
        services.repositories,
        "get_persona_activa",
        lambda value: person if value == person_id else None,
    )
    monkeypatch.setattr(services.repositories, "commit", lambda: None)
    monkeypatch.setattr(
        services.role_services,
        "asignar_roles_a_usuario",
        lambda *_args, **_kwargs: None,
    )

    with app.app_context():
        services.editar_usuario(
            user_id,
            "Nombre escrito",
            "ana",
            "ana@example.com",
            None,
            True,
            [],
            actor_id,
            person_id,
        )

    assert user.id_persona == person_id
    assert user.nombre == "Persona Seleccionada"


def test_edit_user_keeps_existing_inactive_person_association(monkeypatch):
    app = create_app()
    actor_id = uuid.uuid4()
    user_id = uuid.uuid4()
    person_id = uuid.uuid4()
    inactive_person = SimpleNamespace(nombre="Persona Inactiva")
    user = SimpleNamespace(
        id_usuario=user_id,
        id_persona=person_id,
        nombre="Nombre anterior",
        usuario="ana",
        correo="ana@example.com",
        imagen="avatar/ana.png",
        activo=True,
    )
    monkeypatch.setattr(services, "obtener_usuario", lambda _id: user)
    monkeypatch.setattr(services.repositories, "get_by_usuario", lambda _value: None)
    monkeypatch.setattr(services.repositories, "get_by_correo", lambda _value: None)
    monkeypatch.setattr(
        services.repositories,
        "get_persona_activa",
        lambda _value: None,
    )
    monkeypatch.setattr(
        services.repositories,
        "get_persona",
        lambda value: inactive_person if value == person_id else None,
    )
    monkeypatch.setattr(services.repositories, "commit", lambda: None)
    monkeypatch.setattr(
        services.role_services,
        "asignar_roles_a_usuario",
        lambda *_args, **_kwargs: None,
    )

    with app.app_context():
        services.editar_usuario(
            user_id,
            "Nombre escrito",
            "ana",
            "ana@example.com",
            None,
            True,
            [],
            actor_id,
            person_id,
        )

    assert user.id_persona == person_id
    assert user.nombre == "Persona Inactiva"


def test_edit_user_can_remove_person_association(monkeypatch):
    app = create_app()
    actor_id = uuid.uuid4()
    user_id = uuid.uuid4()
    user = SimpleNamespace(
        id_usuario=user_id,
        id_persona=uuid.uuid4(),
        nombre="Nombre anterior",
        usuario="ana",
        correo="ana@example.com",
        imagen="avatar/ana.png",
        activo=True,
    )
    monkeypatch.setattr(services, "obtener_usuario", lambda _id: user)
    monkeypatch.setattr(services.repositories, "get_by_usuario", lambda _value: None)
    monkeypatch.setattr(services.repositories, "get_by_correo", lambda _value: None)
    monkeypatch.setattr(services.repositories, "commit", lambda: None)
    monkeypatch.setattr(
        services.role_services,
        "asignar_roles_a_usuario",
        lambda *_args, **_kwargs: None,
    )

    with app.app_context():
        services.editar_usuario(
            user_id,
            "Nombre actualizado",
            "ana",
            "ana@example.com",
            None,
            True,
            [],
            actor_id,
            None,
        )

    assert user.id_persona is None


def test_create_user_rejects_person_that_is_no_longer_active(monkeypatch):
    app = create_app()
    created = []
    monkeypatch.setattr(services.repositories, "get_by_usuario", lambda _value: None)
    monkeypatch.setattr(services.repositories, "get_by_correo", lambda _value: None)
    monkeypatch.setattr(
        services.repositories,
        "get_persona_activa",
        lambda _persona_id: None,
    )
    monkeypatch.setattr(services.repositories, "agregar", created.append)

    with app.app_context(), pytest.raises(services.PersonaNoDisponible):
        services.crear_usuario(
            "Ana Pérez",
            "ana",
            "ana@example.com",
            "password",
            True,
            uuid.uuid4(),
            id_persona=uuid.uuid4(),
        )

    assert created == []


def test_create_user_rolls_back_when_commit_fails(monkeypatch):
    app = create_app()
    actor_id = uuid.uuid4()
    created = []
    rollbacks = []
    def fail_commit():
        raise RuntimeError("database unavailable")

    monkeypatch.setattr(services.repositories, "get_by_usuario", lambda _value: None)
    monkeypatch.setattr(services.repositories, "get_by_correo", lambda _value: None)
    monkeypatch.setattr(services.repositories, "agregar", created.append)
    monkeypatch.setattr(
        services.repositories,
        "commit",
        fail_commit,
    )
    monkeypatch.setattr(
        services.repositories,
        "rollback",
        lambda: rollbacks.append(True),
    )

    with app.app_context(), pytest.raises(RuntimeError, match="database unavailable"):
        services.crear_usuario(
            "Ana Pérez",
            "ana",
            "ana@example.com",
            "password",
            True,
            actor_id,
        )

    assert len(created) == 1
    assert rollbacks == [True]


def test_edit_user_saves_user_and_roles_in_one_commit(monkeypatch):
    app = create_app()
    actor_id = uuid.uuid4()
    user_id = uuid.uuid4()
    user = SimpleNamespace(
        id_usuario=user_id,
        nombre="Ana Pérez",
        usuario="ana",
        correo="ana@example.com",
        imagen="avatar/ana.png",
        activo=True,
    )
    assignments = []
    committed = []
    monkeypatch.setattr(services, "obtener_usuario", lambda _user_id: user)
    monkeypatch.setattr(services.repositories, "get_by_usuario", lambda _value: None)
    monkeypatch.setattr(services.repositories, "get_by_correo", lambda _value: None)
    monkeypatch.setattr(
        services.role_services,
        "asignar_roles_a_usuario",
        lambda *args, **kwargs: assignments.append((args, kwargs)),
    )
    monkeypatch.setattr(
        services.repositories,
        "commit",
        lambda: committed.append(True),
    )

    with app.app_context():
        result = services.editar_usuario(
            user_id,
            "Ana María Pérez",
            "ana",
            "ana@example.com",
            None,
            False,
            [4],
            actor_id,
        )

    assert result is user
    assert user.nombre == "Ana María Pérez"
    assert user.activo is False
    assert assignments == [
        ((user_id, [4], actor_id), {"commit": False})
    ]
    assert committed == [True]
