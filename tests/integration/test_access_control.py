import uuid
from types import SimpleNamespace

import pytest

from app import create_app
from app.core import access_control
from app.modules.configuracion.models.permisos import IamPermisos, IamRolPermiso
from app.modules.configuracion.routes import modulos as module_routes


@pytest.fixture
def client():
    app = create_app()
    app.config.update(TESTING=True, WTF_CSRF_ENABLED=False)
    with app.test_client() as test_client:
        with test_client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        yield test_client


@pytest.mark.parametrize(
    ("grants", "blueprint", "action", "expected"),
    [
        ({"paises:list_paises"}, "paises", "list_paises", True),
        ({"paises:*"}, "paises", "edit_pais", True),
        ({"*:list_paises"}, "paises", "list_paises", True),
        ({"*:*"}, "paises", "edit_pais", True),
        ({"paises:edit_pais"}, "paises", "list_paises", False),
    ],
)
def test_permission_matching_supports_documented_wildcards(
    grants,
    blueprint,
    action,
    expected,
):
    assert access_control._matches_permission(grants, blueprint, action) is expected


def test_permission_models_map_plural_database_primary_keys():
    assert IamPermisos.__table__.primary_key.columns.keys() == ["id_permisos"]
    assert (
        IamRolPermiso.__table__.primary_key.columns.keys()
        == ["id_rol_permisos"]
    )
    permission_foreign_key = next(
        iter(IamRolPermiso.__table__.c.permiso_id.foreign_keys)
    )
    assert permission_foreign_key.target_fullname == "iam_permisos.id_permisos"


def test_inactive_module_blocks_permission_even_when_granted(monkeypatch):
    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": set(),
            "permissions": {"paises:*"},
            "is_tic": False,
        },
    )

    assert not access_control.can_access("paises", "list_paises")


def test_list_insert_edit_permissions_are_independent(monkeypatch):
    state = {
        "active_modules": {"ciudades"},
        "permissions": {"ciudades:list_ciudades"},
        "is_tic": False,
    }
    monkeypatch.setattr(access_control, "access_state", lambda: state)

    assert access_control.can_access("ciudades", "list_ciudades")
    assert not access_control.can_access("ciudades", "create_ciudad")
    assert not access_control.can_access("ciudades", "edit_ciudad")

    state["permissions"] = {"ciudades:create_ciudad"}
    assert not access_control.can_access("ciudades", "list_ciudades")
    assert access_control.can_access("ciudades", "create_ciudad")

    state["permissions"] = {"ciudades:edit_ciudad"}
    assert access_control.can_access("ciudades", "edit_ciudad")

    state["permissions"] = {"ciudades:*"}
    assert access_control.can_access("ciudades", "list_ciudades")
    assert access_control.can_access("ciudades", "create_ciudad")
    assert access_control.can_access("ciudades", "edit_ciudad")


def test_admin_routes_are_reserved_for_tic_role(monkeypatch):
    state = {
        "active_modules": {"roles"},
        "permissions": {"*:*"},
        "is_tic": False,
    }
    monkeypatch.setattr(access_control, "access_state", lambda: state)

    assert not access_control.can_access("roles", "list_roles")
    assert not access_control.can_access(
        "asignacion_roles",
        "list_assignments",
    )
    state["is_tic"] = True
    assert access_control.can_access("roles", "list_roles")
    assert access_control.can_access(
        "asignacion_roles",
        "list_assignments",
    )


def test_global_action_wildcard_does_not_expose_every_module(monkeypatch):
    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": {"paises"},
            "permissions": {"*:list_paises"},
            "is_tic": False,
        },
    )

    assert not access_control.can_view_module("ciudades")
    assert not access_control.can_view_module("paises")

    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": {"paises", "ciudades"},
            "permissions": {"*:*"},
            "is_tic": False,
        },
    )
    assert access_control.can_view_module("ciudades")


def test_configuration_user_module_is_not_added_to_document_management_menu(
    monkeypatch,
):
    app = create_app()
    usuario_module = SimpleNamespace(
        nombre="usuarios",
        endpoint="list_usuarios",
        activo=True,
    )

    class ModuleQuery:
        def filter(self, *_args):
            return self

        def order_by(self, *_args):
            return self

        def all(self):
            return [usuario_module]

    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": {"usuarios"},
            "permissions": set(),
            "is_tic": True,
        },
    )

    with app.app_context():
        monkeypatch.setattr(access_control.IamModulos, "query", ModuleQuery())
        assert access_control.visible_modules() == []


def test_people_module_is_not_duplicated_in_document_management_menu(monkeypatch):
    app = create_app()
    people_module = SimpleNamespace(
        nombre="people",
        endpoint="people.list_people",
        activo=True,
    )

    class ModuleQuery:
        def filter(self, *_args):
            return self

        def order_by(self, *_args):
            return self

        def all(self):
            return [people_module]

    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": {"people"},
            "permissions": {"people:list_people"},
            "is_tic": False,
        },
    )

    with app.app_context():
        monkeypatch.setattr(access_control.IamModulos, "query", ModuleQuery())
        assert access_control.visible_modules() == []


def test_direct_url_without_matching_permission_returns_forbidden(
    client,
    monkeypatch,
):
    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": {"paises"},
            "permissions": {"paises:edit_pais"},
            "is_tic": False,
        },
    )

    response = client.get("/paises/")

    assert response.status_code == 403


def test_roles_url_denies_users_without_tic_role_even_with_wildcard(
    client,
    monkeypatch,
):
    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": {"roles"},
            "permissions": {"*:*"},
            "is_tic": False,
        },
    )

    response = client.get("/roles/")

    assert response.status_code == 403


def test_tic_user_can_reach_module_administration_without_module_grant(
    client,
    monkeypatch,
):
    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": set(),
            "permissions": set(),
            "is_tic": True,
        },
    )
    sync_calls = []

    def sincronizar_modulos(user_id):
        sync_calls.append(user_id)
        return 0, 0

    monkeypatch.setattr(
        module_routes.services,
        "sincronizar_modulos",
        sincronizar_modulos,
    )

    response = client.post("/modulos/sincronizar")

    assert response.status_code == 302
    assert len(sync_calls) == 1
