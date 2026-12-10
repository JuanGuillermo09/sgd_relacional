# Permisos, roles y módulos

El acceso a las rutas de la aplicación se determina con los roles y permisos
activos asociados a cada usuario. El sidebar refleja esos mismos permisos,
pero ocultar una opción no reemplaza la comprobación que hace el servidor.

## Administración TIC

Solo los usuarios con una asignación activa al rol `TIC` pueden abrir y
modificar las pantallas de Roles, Módulos y Asignación a usuarios. El rol `TIC`
no se puede renombrar, desactivar ni dejar sin usuarios activos desde la
aplicación.

La primera asignación del rol `TIC` debe provisionarse mediante el mecanismo
administrativo ya autorizado para la base de datos. No se concede acceso
administrativo automáticamente a la primera cuenta que inicia sesión.

## Módulos y acciones

Los módulos no se crean manualmente. En **Módulos**, la acción
**Sincronizar módulos** compara los Blueprints y las rutas registradas con los
módulos guardados:

- Los módulos nuevos se agregan inactivos.
- Los módulos cuyo Blueprint ya no existe se inactivan, pero no se borran.
- Se mantiene un módulo especial `*` para los permisos globales.

Al sincronizar los módulos también se sincronizan las acciones de cada
Blueprint. Guardar la edición de un módulo vuelve a sincronizar sus acciones.
Las acciones nuevas y `*` se agregan como permisos activos; las acciones
obsoletas y sus asignaciones se eliminan. `*` es el comodín de ese módulo y
permite conceder acceso a todas sus acciones sin abrir otros módulos.

Las rutas de consulta, inserción y edición tienen endpoints distintos y se
pueden asignar por separado a un rol. Las acciones sincronizadas para los
módulos CRUD son:

- Países: `list_paises`, `create_pais`, `edit_pais` y `*`.
- Departamentos: `list_departamentos`, `create_departamento`,
  `edit_departamento` y `*`.
- Ciudades: `list_ciudades`, `create_ciudad`, `edit_ciudad` y `*`.
- Categorías: `list_categorias`, `create_categoria`, `edit_categoria` y `*`.
- Lista de Valores: `lista_valores`, `create_valor`, `editar_valor` y `*`.
- Unidades: `list_units`, `create_unidad`, `edit_unidad` y `*`.
- Períodos: `list_periods`, `create_period`, `edit_period` y `*`.

Por ejemplo, `ciudades:list_ciudades`, `ciudades:create_ciudad` y
`ciudades:edit_ciudad` se pueden asignar por separado. `ciudades:*` concede
las tres acciones y las demás acciones registradas en Ciudades, pero no
concede acceso a otros módulos.

## Roles y asignación a usuarios

En **Roles** se configuran los permisos que pertenecen a cada rol; la lista
identifica las acciones como listar, insertar, editar o acceso total al módulo.
En **Asignación a usuarios** se elige uno o más roles para cada usuario. Los
permisos efectivos del usuario se heredan de sus roles activos; no se asignan
permisos directos a la cuenta. Las asignaciones desmarcadas se inactivan sin
borrar el historial. Los permisos, módulos o roles inactivos se identifican en
la lista. El nombre `*` está reservado y no se puede usar como nombre de rol.

El acceso efectivo requiere que el usuario, la asignación usuario-rol, el rol,
la asignación rol-permiso, el permiso y el módulo estén activos. Las cuentas
inactivas no reciben permisos.

Antes de ejecutar una ruta protegida, el servidor valida el módulo activo y la
acción de la ruta. Si la acción no está concedida, responde con HTTP 403 aunque
se intente entrar escribiendo la URL directamente. Inicio, autenticación y
panel conservan sus reglas de acceso propias.

## Comodines

- `modulo:accion`: permite esa acción en ese módulo.
- `modulo:*`: permite todas las acciones del módulo.
- `*:accion`: permite esa acción en módulos activos.
- `*:*`: permite todas las acciones de todos los módulos activos.

Un módulo inactivo siempre bloquea sus rutas, incluso cuando hay un comodín.
El permiso `*:accion` puede autorizar una ruta, pero no muestra por sí solo
todos los módulos en el sidebar.
En la selección de permisos de un rol, las acciones `*:accion` se identifican
como **Cualquier módulo** para distinguirlas de la misma acción limitada a un
módulo específico.

## Implementación

- `app/core/access_control.py`: permisos efectivos, visibilidad del sidebar y
  validación de acceso antes de ejecutar una ruta.
- `app/services/asignacion_roles.py`: asignación de roles a usuarios y
  protección para conservar al menos un usuario activo con rol `TIC`.
- `app/services/modulos.py`: sincronización de módulos y acciones.
- `app/services/rol.py`: edición de roles y asignaciones.
- `app/templates/partials/sidebar.html`: enlaces filtrados por permiso.
