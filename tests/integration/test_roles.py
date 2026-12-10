from types import SimpleNamespace
import uuid

import pytest

from app import create_app
from app.modules.configuracion.routes import rol as routes
from app.modules.configuracion.services import rol as services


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
    monkeypatch.setattr(routes.services.repositories, "listar_permisos", lambda: [])
    monkeypatch.setattr(
        routes.services,
        "listar_roles_paginado",
        lambda *_args, **_kwargs: Pagination([]),
    )
    with app.test_client() as test_client:
        with test_client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        yield test_client


def test_roles_page_renders_under_canonical_endpoint(client):
    response = client.get("/roles/")
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'id="rolesPage"' in page
    assert 'data-open-create-modal="false"' in page
    assert 'action="/roles/"' in page
    assert "/static/css/modal.css" in page
    assert "Usuarios asignados" not in page
    assert "/static/configuration/rol/rol.js" in page


def test_roles_page_renders_searchable_permission_checkboxes(client, monkeypatch):
    module = SimpleNamespace(
        nombre="categorias",
        endpoint="categorias.list_categorias",
        activo=True,
    )
    monkeypatch.setattr(
        routes.services.repositories,
        "listar_permisos",
        lambda: [
            SimpleNamespace(
                id_permiso=12,
                accion="create_categoria",
                activo=True,
                modulo=module,
            )
        ],
    )

    response = client.get("/roles/")
    page = response.get_data(as_text=True)

    assert response.status_code == 200
    assert 'name="permisos"' in page
    assert 'value="12"' in page
    assert "data-choice" in page
    assert "Buscar por módulo o acción..." in page
    assert '<option value="all">Todos</option>' in page
    assert '<option value="active">Solo activos</option>' in page
    assert '<option value="inactive">Solo inactivos</option>' in page
    assert "/static/configuration/rol/role_choices.js" in page


def test_create_role_passes_audit_user(client, monkeypatch):
    calls = []
    module = SimpleNamespace(
        nombre="categorias",
        endpoint="categorias.list_categorias",
        activo=True,
    )
    monkeypatch.setattr(
        routes.services.repositories,
        "listar_permisos",
        lambda: [
            SimpleNamespace(
                id_permiso=2,
                accion="create_categoria",
                activo=True,
                modulo=module,
            ),
            SimpleNamespace(
                id_permiso=3,
                accion="edit_categoria",
                activo=True,
                modulo=module,
            ),
        ],
    )
    monkeypatch.setattr(
        routes.services,
        "crear_rol",
        lambda *args: calls.append(args),
    )

    response = client.post(
        "/roles/",
        data={
            "nombre": "Operador",
            "descripcion": "Acceso operativo",
            "activo": "y",
            "permisos": ["2", "3"],
        },
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert len(calls) == 1
    assert calls[0][:3] == ("Operador", "Acceso operativo", True)
    assert calls[0][4] == [2, 3]
    uuid.UUID(calls[0][3])


def test_edit_role_uses_integer_id_and_passes_audit_user(client, monkeypatch):
    role = SimpleNamespace(id_rol=42)
    calls = []
    monkeypatch.setattr(
        routes.services,
        "obtener_rol",
        lambda rol_id: role if rol_id == 42 else None,
    )
    monkeypatch.setattr(
        routes.services,
        "editar_rol",
        lambda *args: calls.append(args),
    )

    response = client.post(
        "/roles/42/editar",
        data={
            "nombre": "Administrador",
            "descripcion": "Administración completa",
            "activo": "y",
        },
        follow_redirects=True,
    )

    assert response.status_code == 200
    assert len(calls) == 1
    assert calls[0][:4] == (
        42,
        "Administrador",
        "Administración completa",
        True,
    )
    uuid.UUID(calls[0][4])


def test_create_role_sets_database_audit_fields_without_assigning_primary_key(monkeypatch):
    create_app()
    added = []
    monkeypatch.setattr(services.repositories, "get_by_nombre", lambda _nombre: None)
    monkeypatch.setattr(services.repositories, "agregar", added.append)
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    user_id = uuid.uuid4()
    role = services.crear_rol(
        "  Operador  ",
        "  Acceso operativo  ",
        True,
        user_id,
    )

    assert role is added[0]
    assert role.id_rol is None
    assert role.nombre == "Operador"
    assert role.descripcion == "Acceso operativo"
    assert role.created_user == user_id
    assert role.updated_user == user_id


def test_update_role_changes_fields_and_audit_user(monkeypatch):
    create_app()
    role = SimpleNamespace(
        id_rol=42,
        nombre="Anterior",
        descripcion="Descripción anterior",
        activo=True,
    )
    user_id = uuid.uuid4()
    monkeypatch.setattr(
        services.repositories,
        "get_by_id",
        lambda _rol_id: role,
    )
    monkeypatch.setattr(services.repositories, "get_by_nombre", lambda _nombre: None)
    monkeypatch.setattr(services.repositories, "commit", lambda: None)

    result = services.editar_rol(
        42,
        "  Nuevo  ",
        "Descripción nueva",
        False,
        user_id,
    )

    assert result is role
    assert role.nombre == "Nuevo"
    assert role.descripcion == "Descripción nueva"
    assert role.activo is False
    assert role.updated_user == user_id


def test_role_permission_assignments_toggle_without_deleting_associations(
    monkeypatch,
):
    app = create_app()
    actor = uuid.uuid4()
    previous_permission = SimpleNamespace(
        permiso_id=10,
        activo=True,
        updated_user=None,
    )
    role = SimpleNamespace(rol_permisos=[previous_permission])
    monkeypatch.setattr(
        services.repositories,
        "listar_permisos",
        lambda: [
            SimpleNamespace(id_permiso=10),
            SimpleNamespace(id_permiso=20),
        ],
    )

    with app.app_context():
        services._actualizar_asignaciones(
            role,
            [20],
            actor,
        )

    assert previous_permission.activo is False
    new_permission = next(
        assignment for assignment in role.rol_permisos
        if assignment.permiso_id == 20
    )
    assert new_permission.activo is True
    assert new_permission.created_user == actor


def test_tic_role_cannot_be_renamed_or_deactivated(monkeypatch):
    role = SimpleNamespace(id_rol=1, nombre="TIC")
    monkeypatch.setattr(services, "obtener_rol", lambda _role_id: role)

    with pytest.raises(services.RolTICReservado):
        services.editar_rol(1, "Soporte", "", False, uuid.uuid4())


def test_role_form_lists_global_and_inactive_permissions(monkeypatch):
    form = SimpleNamespace(permisos=SimpleNamespace(choices=[]))
    global_module = SimpleNamespace(nombre="*", endpoint="*", activo=True)
    active_module = SimpleNamespace(
        nombre="inventario",
        endpoint="list_products",
        activo=True,
    )
    inactive_module = SimpleNamespace(
        nombre="legacy",
        endpoint="legacy.list",
        activo=False,
    )
    hidden_admin_module = SimpleNamespace(
        nombre="roles",
        endpoint="list_roles",
        activo=True,
    )
    hidden_assignment_module = SimpleNamespace(
        nombre="asignacion_roles",
        endpoint="asignacion_roles.list_assignments",
        activo=True,
    )
    monkeypatch.setattr(
        services.repositories,
        "listar_permisos",
        lambda: [
            SimpleNamespace(
                id_permiso=1,
                accion="*",
                activo=True,
                modulo=global_module,
            ),
            SimpleNamespace(
                id_permiso=2,
                accion="listar",
                activo=True,
                modulo=active_module,
            ),
            SimpleNamespace(
                id_permiso=3,
                accion="editar",
                activo=True,
                modulo=inactive_module,
            ),
            SimpleNamespace(
                id_permiso=4,
                accion="list_roles",
                activo=True,
                modulo=hidden_admin_module,
            ),
            SimpleNamespace(
                id_permiso=5,
                accion="list_assignments",
                activo=True,
                modulo=hidden_assignment_module,
            ),
        ],
    )
    services.preparar_formulario(form)

    assert form.permisos.choices == [
        (1, "Acceso total a todos los módulos (*)"),
        (2, "inventario: Listar (listar)"),
        (3, "legacy: Editar (editar) (inactivo)"),
    ]


def test_role_form_labels_crud_actions_and_module_wildcard(monkeypatch):
    module = SimpleNamespace(
        nombre="ciudades",
        endpoint="ciudades.list_ciudades",
        activo=True,
    )
    global_module = SimpleNamespace(nombre="*", endpoint="*", activo=True)
    form = SimpleNamespace(permisos=SimpleNamespace(choices=[]))
    monkeypatch.setattr(
        services.repositories,
        "listar_permisos",
        lambda: [
            SimpleNamespace(
                id_permiso=5,
                accion="create_categoria",
                activo=True,
                modulo=global_module,
            ),
            SimpleNamespace(
                id_permiso=1,
                accion="list_ciudades",
                activo=True,
                modulo=module,
            ),
            SimpleNamespace(
                id_permiso=2,
                accion="create_ciudad",
                activo=True,
                modulo=module,
            ),
            SimpleNamespace(
                id_permiso=3,
                accion="edit_ciudad",
                activo=True,
                modulo=module,
            ),
            SimpleNamespace(
                id_permiso=4,
                accion="*",
                activo=True,
                modulo=module,
            ),
        ],
    )

    services.preparar_formulario(form)

    assert form.permisos.choices == [
        (5, "Cualquier módulo: Insertar (create_categoria)"),
        (1, "ciudades: Listar (list_ciudades)"),
        (2, "ciudades: Insertar (create_ciudad)"),
        (3, "ciudades: Editar (edit_ciudad)"),
        (4, "ciudades: Acceso total al módulo (*)"),
    ]
