RECORDS_PER_PAGE = 7
SESSION_EXPIRED_MESSAGE = "Tu sesión se cerró por inactividad. Inicia sesión nuevamente."
# Blueprints que pueden entrar sin permisos IAM y los que administra solo TIC.
PUBLIC_BLUEPRINTS = {"auth", "inicio", "panel", "perfil"}
ADMIN_BLUEPRINTS = {"roles", "modulos", "asignacion_roles", "usuarios"}
ADMIN_ROLE_NAME = "TIC"
# Estos módulos se gestionan desde grupos fijos del menú, no desde la lista dinámica.
SIDEBAR_STATIC_BLUEPRINTS = {
    "categorias",
    "ciudades",
    "departamentos",
    "lista_valores",
    "modulos",
    "paises",
    "people",
    "periods",
    "roles",
    "asignacion_roles",
    "units",
    "usuarios",
}
