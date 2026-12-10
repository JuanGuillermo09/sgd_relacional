import uuid

import pytest

from app import create_app
from app.core import access_control
from app.modules.configuracion.models.modulos import IamModulos
from app.modules.configuracion.models.permisos import IamPermisos
from app.modules.configuracion.services import modulos


CRUD_BLUEPRINTS = [
    ("paises", "list_paises", "create_pais", "edit_pais"),
    (
        "departamentos",
        "list_departamentos",
        "create_departamento",
        "edit_departamento",
    ),
    ("ciudades", "list_ciudades", "create_ciudad", "edit_ciudad"),
    ("categorias", "list_categorias", "create_categoria", "edit_categoria"),
    ("lista_valores", "lista_valores", "create_valor", "editar_valor"),
    ("units", "list_units", "create_unidad", "edit_unidad"),
    ("periods", "list_periods", "create_period", "edit_period"),
]


@pytest.mark.parametrize(
    ("blueprint", "list_action", "create_action", "edit_action"),
    CRUD_BLUEPRINTS,
)
def test_crud_operations_have_separate_permission_endpoints(
    blueprint,
    list_action,
    create_action,
    edit_action,
):
    app = create_app()
    methods_by_endpoint = {
        rule.endpoint: rule.methods - {"HEAD", "OPTIONS"}
        for rule in app.url_map.iter_rules()
    }

    assert methods_by_endpoint[f"{blueprint}.{list_action}"] == {"GET"}
    assert methods_by_endpoint[f"{blueprint}.{create_action}"] == {"POST"}
    assert "POST" in methods_by_endpoint[f"{blueprint}.{edit_action}"]


def test_module_sync_creates_view_insert_edit_and_module_wildcard_permissions(
    monkeypatch,
):
    app = create_app()
    module = IamModulos(
        nombre="ciudades",
        endpoint="ciudades.list_ciudades",
        permisos=[],
    )
    added_permissions = []
    monkeypatch.setattr(
        modulos.repositories,
        "agregar_permiso",
        added_permissions.append,
    )

    with app.app_context():
        modulos.sincronizar_acciones(module, uuid.uuid4())

    assert {
        permiso.accion for permiso in added_permissions
    } == {
        "*",
        "list_ciudades",
        "create_ciudad",
        "edit_ciudad",
    }
    assert all(permiso.modulo is module for permiso in added_permissions)


@pytest.mark.parametrize(
    ("method", "permission"),
    [
        ("GET", "ciudades:create_ciudad"),
        ("POST", "ciudades:list_ciudades"),
    ],
)
def test_list_permission_does_not_authorize_insert_and_vice_versa(
    method,
    permission,
    monkeypatch,
):
    app = create_app()
    app.config.update(TESTING=True, TEST_ACCESS_CONTROL_BYPASS=False)
    monkeypatch.setattr(
        access_control,
        "access_state",
        lambda: {
            "active_modules": {"ciudades"},
            "permissions": {permission},
            "is_tic": False,
        },
    )

    with app.test_client() as client:
        with client.session_transaction() as session:
            session["user_id"] = str(uuid.uuid4())
        response = client.open("/ciudades/", method=method)

    assert response.status_code == 403
