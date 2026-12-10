
from pathlib import Path

folders = [
    "app/core",
    "app/infrastructure",
    "app/modules",
    "app/templates/layout",
    "app/templates/errors",
    "app/static/css",
    "app/static/js",
    "app/static/img",
    "tests/unit",
    "tests/integration",
    "tests/e2e",
    "migrations",
    "scripts",
    "instance",
]

files = [
    "app/__init__.py",
    "app/config.py",
    "app/extensions.py",

    "app/core/__init__.py",
    "app/core/constants.py",
    "app/core/decorators.py",
    "app/core/exceptions.py",
    "app/core/permissions.py",
    "app/core/responses.py",

    "app/infrastructure/__init__.py",
    "app/infrastructure/database.py",
    "app/infrastructure/email.py",
    "app/infrastructure/logging.py",
    "app/infrastructure/storage.py",
    "app/infrastructure/cache.py",

    "tests/__init__.py",
    "tests/conftest.py",

    "scripts/__init__.py",
    "run.py",
    "wsgi.py",
    "README.md",
    ".env",
    ".env.example",
    ".gitignore",
    "requirements.txt",
]

modules = [
    "auth",
    "users",
    "roles",
    "organization",
    "periods",
    "evaluations",
    "results",
    "reports",
    "notifications",
    "audit",
    "dashboard",
]

module_files = [
    "__init__.py",
    "routes.py",
    "services.py",
    "repositories.py",
    "forms.py",
    "models.py",
]

for folder in folders:
    Path(folder).mkdir(parents=True, exist_ok=True)

for file in files:
    path = Path(file)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.touch(exist_ok=True)

for module in modules:
    module_path = Path("app/modules") / module
    module_path.mkdir(parents=True, exist_ok=True)

    for file in module_files:
        (module_path / file).touch(exist_ok=True)

    (module_path / "tests").mkdir(exist_ok=True)

print("Estructura SISGESDE creada correctamente.")

