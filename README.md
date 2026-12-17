**Repositorio para el proyecto final G3 para el curso Ambiente Web Cliente/Servidor SC-502Q32026.**

# NutriChoice
Repositorio para el proyecto final G3 para el curso Ambiente Web Cliente/Servidor SC-502Q32026.
Sistema web que ofrecer alternativas alimenticias con base al contexto gastronomico y comercial a nivel nacional para personas con dietas especiales.

## Descripción

NutriChoice propone un catalogo virtual que permita centralizar, consultar y organizar información sobre productos alimenticios, costos, recetas y establecimientos disponibles en Costa Rica, facilitando así la búsqueda de alternativas para personas con restricciones alimentarias.

## Usuarios del sistema

- **Administrador** —  
- **Colaborador** —  
- **Usuario** — 

## Funciones Especificas

1)	Registro e inicio de sesión con roles (usuario, colaborador, administrador).
2)	Perfil personalizado con tipo de condición: restricción por exclusión, diabetes, o ambas. 
3)	Catálogo de productos con filtros por restricción, marca, categoría, precio y lugar de compra.
4)	Filtros por carbohidratos y azúcares por porción, con rangos definidos por el usuario.
5)	Registro de información nutricional por producto y receta, con cálculo por porción.
6)	Etiquetas visuales en cada producto (por ejemplo, "bajo en azúcar", "sin gluten") calculadas a partir de los datos.
7)	Registro y consulta de recetas con sustituciones (incluidas las orientadas a reducir carbohidratos o azúcar) y listado de ingredientes disponibles en el país.
8)	Directorio de restaurantes con opciones aptas, ubicación, nivel de seguridad (por ejemplo, cocina separada o solo opciones adaptadas) y si ofrecen información nutricional.
9)	Envío de aportes de la comunidad (productos, recetas, restaurantes).
10)	Calificaciones, comentarios y reporte de información incorrecta.
11)	Módulo de moderación y verificación para el administrador.
12)	Sección "Primeros pasos" para diagnósticos recientes.
13)	Lista de favoritos y lista de compras personalizada.***En revision, propuesta tentativa***
14)	Aviso legal: la información es de apoyo y no sustituye la guía de un profesional de la salud ni la lectura de la etiqueta

## Tecnologías
HTML5 
CSS3 
javaScript (con jQuery 4.1.0, incluido localmente en `public/assets/js/`; AJAX con `$.ajax`)
PHP  con PDO
MySQL/MariaDB con procedimientos almacenados y XAMPP.


## Equipo
María Paula Salas Soto, 
Isaac Hernández Córdoba, 
Jeremy Acuña Murillo


## Instalación en XAMPP

1. **Copiar el proyecto** en `C:\xampp\htdocs\NutriChoice\`, de modo que queden `app\`, `config\`, `database\` y `public\`
   directamente dentro de esa carpeta. Verificar que se copió el archivo oculto `C:\xampp\htdocs\NutriChoice\.htaccess`.
2. **Iniciar Apache y MySQL** desde el XAMPP Control Panel.
3. **Importar la base de datos** en `http://localhost/phpmyadmin/` con una cuenta de administración (por ejemplo `root`):
   1. **Importar** → `database/nutrichoice.sql`. Crea la base `nutrichoice`, las 48 tablas, los 28 procedimientos,
      la función, los 10 triggers, los catálogos fijos y la cuenta limitada `nutrichoice_app`.
   2. **Importar** → `database/datos_prueba.sql`. Carga los productos, recetas, establecimientos, usuarios y aportes
      de demostración. Debe importarse **después** del esquema.

   >`nutrichoice.sql` **elimina y vuelve a crear** todas las tablas de la base `nutrichoice`. No lo importe sobre una
   > base con datos que quiera conservar. Para pruebas aisladas puede usar una copia de la base.
4. **Configurar la conexión** con la cuenta limitada
   Para una prueba rápida puede omitir este paso: sin configuración la aplicación usa `root` sin contraseña.
5. **Reiniciar Apache** y abrir **http://localhost/NutriChoice/**. Esa dirección redirige a `public/`.
6. **Opcional.** Para probar los enlaces de recuperación, siga los pasos de [Recuperación de contraseña en XAMPP](#recuperación-de-contraseña-en-xampp).

---

## Configuración 

`config/database.php` lee los datos de conexión de variables de entorno, para que no haya contraseñas en el repositorio:

| Variable | Uso | Valor si no se define |
|---|---|---|
| `DB_HOST` | Servidor de base de datos | `127.0.0.1` |
| `DB_PORT` | Puerto | `3306` |
| `DB_NAME` | Base de datos | `nutrichoice` |
| `DB_USER` | Usuario de la aplicación | `root` |
| `DB_PASSWORD` | Contraseña | vacía |
| `NUTRICHOICE_RECUPERACION_DIR` | Carpeta del buzón local de recuperación de contraseña | sin definir: la recuperación se desactiva |

- **Cuenta de la aplicación.** `nutrichoice_app` solo tiene permiso `EXECUTE`: puede llamar a los procedimientos almacenados,
  pero no leer tablas directamente, borrarlas ni administrar usuarios del motor. La contraseña `Nutrichoice2026!` es solo
  de laboratorio: para otro entorno cámbiela al final de `nutrichoice.sql` antes de importar, o con
  `ALTER USER 'nutrichoice_app'@'localhost' IDENTIFIED BY '...';`, y actualice `DB_PASSWORD`.

- Si no define `DB_USER` ni `DB_PASSWORD`, la aplicación se conecta como `root` sin contraseña. 
El uso previsto es con `nutrichoice_app`

### Recuperación de contraseña en XAMPP

En `localhost`, NutriChoice simula el correo de recuperación guardando el enlace en un archivo privado de la computadora.
Si ya aparece **¿Olvidó su contraseña?** en la pantalla de inicio de sesión, conserve la configuración actual.

1. Cree la carpeta `C:\xampp\buzon` fuera de `htdocs` y del proyecto. Apache debe poder escribir en ella.
2. Abra [config/recuperacion-xampp.conf](config/recuperacion-xampp.conf) y copie el bloque completo, desde `<Directory` hasta `</Directory>`.
3. En el panel de XAMPP, vaya a **Apache → Config → Apache (httpd.conf)**. Pegue el bloque al final y ajuste las rutas en esa copia.
   - La primera ruta debe apuntar a la carpeta `public` que contiene `index.php`. Si clonó el repositorio en `htdocs\NutriChoice-`, use `C:/xampp/htdocs/NutriChoice-/public`.
   - La segunda ruta indica dónde guardar los enlaces. Mantenga `C:/xampp/buzon` si usó la carpeta del paso 1.
4. Guarde `httpd.conf` y reinicie Apache desde XAMPP con **Stop** y **Start**.

**Cómo probarlo**

1. Abra el proyecto desde `localhost` en la misma computadora. Entre en **Iniciar sesión → ¿Olvidó su contraseña?**.
2. Ingrese el correo de una cuenta de prueba activa y pulse **Solicitar enlace**. El mensaje es el mismo aunque el correo no esté registrado.
3. Abra `C:\xampp\buzon\recuperacion.log` con el Bloc de notas. El archivo se crea con el primer enlace válido. Copie el enlace recién generado y ábralo en el navegador.
4. Guarde la nueva contraseña e inicie sesión con ella. El enlace vence a los 30 minutos y solo permite un cambio. Pedir otro para la misma cuenta anula el anterior.

Si falta la opción o aparece un error 404, revise las dos rutas, el acceso por `localhost` y los permisos de escritura.
Para desactivar el buzón, retire el bloque que agregó a `httpd.conf` y reinicie Apache.
Mantenga `recuperacion.log` y sus enlaces fuera de Git. Esta configuración local no requiere volver a importar la base de datos si ya tiene la versión actual.

---

## 

| # | Función | Implementación |
|---|---|---|
| 1 | Registro e inicio de sesión con roles | `AuthController`, `Auth`; roles usuario, colaborador y administrador validados en el servidor |
| 2 | Perfil con condición: exclusión, diabetes o ambas | Mi perfil → Mis restricciones / Mi perfil nutricional |
| 3 | Catálogo con filtros por restricción, marca, categoría, precio y lugar de compra | `ProductoController`, `sp_producto_consultar` |
| 4 | Filtros por carbohidratos y azúcares por porción | Rangos del perfil o del formulario de filtros |
| 5 | Información nutricional con cálculo por porción | Producto: calculadora por gramos. Receta: total ÷ porciones calculado en MySQL |
| 6 | Etiquetas visuales calculadas («sin gluten», «bajo en azúcar») | `Producto::etiquetas()`, `Receta::etiquetas()` |
| 7 | Recetas con sustituciones e ingredientes del país | `RecetaController`, catálogo de sustituciones |
| 8 | Restaurantes con nivel de seguridad e información nutricional | `RestauranteController` (cocina separada / opciones adaptadas) |
| 9 | Aportes de la comunidad | Sugerir producto, publicar receta, sugerir restaurante |
| 10 | Calificaciones, comentarios y reporte de errores | Una reseña por persona y elemento; «Reportar error» |
| 11 | Moderación y verificación | Colaborador y administrador (bandeja de moderación); el colaborador no modera sus propios aportes |
| 12 | Sección «Primeros pasos» | Guías por condición y sustituciones comunes |
| 13 | Favoritos y lista de compras | Mi perfil → Favoritos / Lista de compras. Agregar, quitar y marcar **sin recargar la página** (AJAX) |
| 14 | Aviso legal | Pie de todas las páginas y casilla obligatoria en el registro |
---


## Cuentas de demostración y matriz de roles

Cuentas de `datos_prueba.sql`, solo para uso local. Las contraseñas se guardan con `password_hash`:

| Rol | Correo | Contraseña | Perfil alimentario |
|---|---|---|---|
| Administrador | `admin@nutrichoice.com` | `Admin#2026!` | Sin condición |
| Colaborador | `colaborador@nutrichoice.com` | `Colab#2026!` | Sin gluten |
| Usuario | `carlosusuario@gmail.com` | `Usuario#2026!` | Sin lactosa y diabetes (máx. 30 g de carbohidratos y 6 g de azúcares por porción) |


### Matriz de roles

Los permisos se validan **en el servidor** en cada ruta: no solo se ocultan opciones del menú.

| Acción | Sin sesión | Usuario | Colaborador | Administrador |
|---|:---:|:---:|:---:|:---:|
| Inicio, Primeros pasos, buscar y ver productos, recetas y restaurantes | ✓ | ✓ | ✓ | ✓ |
| Mi perfil, favoritos, lista de compras, reseñas | — | ✓ | ✓ | ✓ |
| Sugerir producto o restaurante, publicar receta, reportar error, Mis aportes | — | ✓ | ✓ | ✓ |
| Moderar aportes: aprobar, editar antes de aprobar, rechazar | — | — | ✓ (solo de otras personas) | ✓ |
| Panel de administración e indicadores | — | — | — | ✓ |
| Gestión de usuarios (rol y bloqueo) | — | — | — | ✓ |
| CRUD de catálogos (productos, recetas, ingredientes, establecimientos, categorías, características) | — | — | — | ✓ |

Una ruta protegida sin sesión redirige al inicio de sesión. Con sesión pero sin el rol necesario responde **403 Acceso denegado**.

---

## Estructura del proyecto

```
NutriChoice/
├── .htaccess                     Redirige la raíz a public/ y bloquea todo lo demás
├── app/
│   ├── Controllers/              Un controlador por módulo del mapa del sitio
│   │   ├── AdminController.php       Panel, moderación, usuarios y CRUD de catálogos
│   │   ├── AuthController.php        Registro, inicio y cierre de sesión, recuperación de contraseña
│   │   ├── ComunidadController.php   Mis aportes, reportes y reseñas
│   │   ├── IndexController.php       Inicio y buscador rápido
│   │   ├── PerfilController.php      Restricciones, perfil nutricional, favoritos y lista de compras
│   │   ├── PrimerosPasosController.php
│   │   ├── ProductoController.php
│   │   ├── RecetaController.php
│   │   └── RestauranteController.php
│   ├── Core/
│   │   ├── Auth.php              Sesión, rol y perfil de la persona
│   │   ├── Database.php          Conexión PDO única por petición
│   │   ├── helpers.php           Escape, rutas, CSRF, lectura de formularios, validaciones y filtros del perfil
│   │   ├── HttpException.php     Errores HTTP con título por código (400–422)
│   │   ├── Procedimientos.php    Único punto de llamada a los procedimientos almacenados
│   │   ├── Router.php            Tabla de rutas "MÉTODO accion"
│   │   └── View.php              Renderiza layouts/header + vista + layouts/footer
│   ├── Models/                   Acceso a datos: solo procedimientos almacenados, nunca generan HTML
│   │   └── Aporte, Categoria, Establecimiento, Ingrediente, Producto, Receta, Resena, Restriccion, Usuario
│   └── Views/
│       ├── layouts/              header.php, footer.php, error.php
│       ├── admin/                index (panel), moderacion (colaborador), detalle (tablas), formulario
│       ├── auth/                 login, registro, recuperar, restablecer
│       ├── comunidad/            aportes, reportar
│       ├── index/                index (inicio), buscar
│       ├── perfil/               index, restricciones, nutricional, favoritos, compras
│       ├── primerospasos/        index, guia, sustituciones
│       ├── productos/            index, detalle, formulario
│       ├── recetas/              index, detalle, formulario
│       └── restaurantes/         index, detalle, formulario
├── config/
│   ├── database.php              Lee DB_HOST, DB_PORT, DB_NAME, DB_USER y DB_PASSWORD
│   └── recuperacion-xampp.conf   Plantilla de Apache para el buzón local de pruebas
├── database/
│   ├── nutrichoice.sql           
│   └── datos_prueba.sql          Datos de demostración
└── public/                       Única carpeta accesible desde el navegador
    ├── .htaccess
    ├── index.php                 Controlador front end.
    └── assets/
        ├── css/estilos.css
        └── js/app.js, jquery-4.1.0.min.js
```

---

## Arquitectura MVC y recorrido de una petición

Arquitectura de **tres capas**: presentación (HTML, CSS y JavaScript), lógica de negocio (PHP) y datos (MySQL),
organizada con **MVC**.

```
Navegador → public/index.php → Router → Controlador → Modelo → Procedimientos → MySQL (CALL sp_...)
                                              └→ View::render → header + vista + footer → HTML
```

Ejemplo con `index.php?accion=producto&id=4`:

1. **`public/index.php`** configura la sesión segura y las cabeceras, registra el autoload (`App\...` → `app/...`),
   carga `helpers.php`, llama a **`Auth::sincronizar()`** y ejecuta el `Router`. `sincronizar()` vuelve a leer de la base
   el rol y el estado de la persona con sesión abierta: un cambio de rol se aplica en la siguiente petición y una cuenta
   bloqueada pierde la sesión y vuelve al inicio de sesión con un aviso. Captura los errores: `HttpException` (400–422),
   `PDOException` (503) y cualquier otro error (500), y muestra `layouts/error.php` sin exponer detalles técnicos. Si la
   petición es AJAX, el mismo error se responde en JSON (`{ok: false, mensaje}`) con el código HTTP correspondiente.
2. **`Router`** busca `"GET producto"` y llama a `ProductoController::detalle()`. Si la acción existe con otro método
   responde 405; si no existe, 404.
3. **El controlador** valida el `id` y el rol cuando corresponde, consulta los modelos y obtiene el perfil con `Auth::perfil()`.
4. **El modelo** (`Producto::obtener()`) llama a `sp_producto_consultar` mediante `Procedimientos` con parámetros
   enlazados y convierte el resultado a tipos de PHP.
5. **La vista** muestra los datos escapados con `e()`. Las acciones que cambian datos usan POST con token CSRF y terminan
   en redirección con mensaje (patrón POST → Redirect → GET). Las cinco acciones con AJAX responden JSON en lugar de
   redirigir cuando la petición trae `X-Requested-With: XMLHttpRequest` 

---


## Módulos y rutas

Todas las URL tienen la forma `public/index.php?accion=...`.

| Módulo | Controlador | GET | POST | Acceso |
|---|---|---|---|---|
| 1. Inicio | `IndexController` | `inicio`, `buscar` | — | Público |
| 2. Acceso | `AuthController` | `login`, `registro`, `recuperar`, `restablecer` | `autenticar`, `registrar`, `recuperar_enviar`, `restablecer_guardar`, `logout` | Público |
| 3. Mi perfil | `PerfilController` | `perfil`, `restricciones`, `nutricional`, `favoritos`, `compras` | `restricciones_guardar`, `nutricional_guardar`, `favorito_alternar`ᴬ, `compras_agregar`ᴬ, `compras_marcar`ᴬ, `compras_quitar`ᴬ, `compras_vaciar` | Sesión |
| 4. Primeros pasos | `PrimerosPasosController` | `primeros_pasos`, `guia`, `sustituciones` | — | Público |
| 5. Productos | `ProductoController` | `productos`, `producto`, `producto_sugerir` | `producto_sugerir_enviar` | Público / sugerir con sesión |
| 6. Recetas | `RecetaController` | `recetas`, `receta`, `receta_publicar` | `receta_publicar_enviar` | Público / publicar con sesión |
| 7. Restaurantes | `RestauranteController` | `restaurantes`, `restaurante`, `restaurante_sugerir` | `restaurante_sugerir_enviar` | Público / sugerir con sesión |
| 8. Comunidad | `ComunidadController` | `aportes`, `reportar` | `reportar_enviar`, `resena_guardar` | Sesión |
| 9. Administración | `AdminController` | `admin`, `usuarios`, `catalogo`, `catalogo_form` | `usuario_actualizar`, `catalogo_guardar`, `catalogo_eliminar` | Administrador |
| 9. Moderación | `AdminController` | `moderacion`, `catalogo_form` (con `aporte`) | `aporte_resolver`, `catalogo_guardar` (con `aporte`) | Colaborador y administrador |

ᴬ Responde JSON si la petición es AJAX. `recuperar_enviar` también se envía con AJAX desde `auth/recuperar.php`.
En total hay **21 acciones POST**, todas con token CSRF.

---

## Interfaz: jQuery y AJAX

Todo el JavaScript está en **un solo archivo**, `public/assets/js/app.js`, dentro de un único `$(document).ready` y
organizado en 20 secciones numeradas. Las vistas no tienen JavaScript en línea: los comportamientos se activan con
atributos `data-*`. Sin JavaScript la aplicación sigue funcionando (la validación del servidor es la que cuenta).

| Sección de `app.js` | Uso | Técnica |
|---|---|---|
| 1–3 | Menú móvil, avisos cerrables (`hacerCerrable`), confirmación antes de acciones destructivas | jQuery |
| 4 | Validación de formularios con mensajes en español; incluye el envío de «Recuperar contraseña» sin recargar | jQuery + **AJAX** (`$.ajax` → `recuperar_enviar`) |
| 5–19 | Contador de caracteres, mostrar contraseña, registro según la condición, chips, filas dinámicas de ingredientes, calculadora del producto, vista previa nutricional de la receta, barra de carbohidratos y azúcares, filtro instantáneo, panel de filtros en móvil, orden automático, modal de rechazo, impresión de la lista, distritos según provincia y precio por comercio | jQuery |
| 20 | Favoritos y lista de compras sin recargar | **AJAX** (formularios `form[data-ajax]`) |

**Cómo funciona la sección 20 **

1. El formulario es un POST normal con token CSRF y atributo `data-ajax`. Sin JavaScript se envía y recarga como antes.
2. Con JavaScript, `app.js` intercepta el envío y lo manda con `$.ajax`. El servidor detecta la petición con `es_ajax()`
   y responde con `responder_json()`: `{ok, mensaje, tipo, activo}`.
3. El script actualiza solo lo necesario según los atributos de la vista: el texto y la clase del botón
   (`data-ajax-alternar`, `data-texto-activo/inactivo`), la tarjeta o fila (`data-ajax-quitar`, `data-ajax-item`,
   `data-ajax-fila`), el contador (`data-ajax-total`) y el mensaje de lista vacía (`data-ajax-vacio`). El aviso se
   muestra en una zona `aria-live` para lectores de pantalla.
4. Si la respuesta no es JSON (por ejemplo, la sesión venció y el servidor redirige al inicio de sesión), el formulario
   se envía de la forma tradicional. Los errores (403 por CSRF, 404 por un artículo ajeno o inexistente) se muestran
   como aviso sin cambiar la página.

| Acción | Vista | Qué se actualiza sin recargar |
|---|---|---|
| Agregar o quitar favorito | Detalle de producto, receta y restaurante | Texto y estilo del botón |
| Quitar favorito | Mi perfil → Favoritos | Se retira la tarjeta y se actualizan el contador y el mensaje de lista vacía |
| Agregar producto o ingredientes de una receta | Detalle de producto y de receta | Aviso con los ingredientes omitidos |
| Marcar o desmarcar artículo | Mi perfil → Lista de compras | Texto tachado (`.compra--hecha`) y botón |
| Quitar artículo | Mi perfil → Lista de compras | Se retira la fila y se actualiza el total |

«Vaciar lista» sigue con recarga a propósito porque pide confirmación y cambia toda la página.
El JSON solo existe en la respuesta HTTP: nunca se guarda en la base de datos.

---

## Flujos de negocio

### Flujo A → B: personalización y seguridad alimentaria

Las restricciones y los rangos del perfil se aplican **automáticamente** como filtros en productos, recetas y
restaurantes. `filtros_perfil()` los toma del perfil, salvo que se envíe el formulario de filtros. Los procedimientos
de consulta aplican esta política en MySQL:

1. Se excluye lo que **contiene** una restricción del perfil.
2. Se excluye lo que **puede contener trazas** cuando la restricción lo exige (`restricciones.evitar_trazas = 1`:
   celiaquía y alergias). Una intolerancia como la lactosa no excluye trazas.
3. Se excluyen los productos cuyos **ingredientes del catálogo** (`producto_ingredientes`) incumplen una restricción.
4. Con un perfil que excluye algo, **no se recomienda un producto con alérgenos sin verificar**: la ausencia de datos
   no se interpreta como seguridad.
5. Para diabetes se aplican los máximos de carbohidratos y azúcares por porción.

En el detalle se muestran por separado «Contiene», «Puede contener» y «Datos no verificados», junto con el aviso de
revisar el empaque.

### Flujo 1 → 2 → 3: colaboración y moderación

1. **Aporte.** La propuesta se guarda en su propia tabla con estado **pendiente**, así que no aparece en el catálogo.
   La tabla `aportes` registra el tipo (nuevo, corrección o reporte) con **llave foránea real** al producto, receta o
   establecimiento. Un trigger garantiza que cada aporte apunte como máximo a una entidad.
2. **Moderación.** Un colaborador (solo aportes de otras personas) o el administrador puede aprobar, editar antes de
   aprobar o rechazar con un motivo, que la persona ve en «Mis aportes».
3. **Publicación.** Una propuesta nueva pasa a **activa**. En una corrección (`corrige_id`), los datos se copian al
   registro original y la propuesta queda inactiva como historial. Un reporte se marca como atendido.

---


## Base de datos

Modelo normalizado hasta **tercera forma normal**. 

| Elemento | Cantidad | Detalle |
|---|---|---|
| Tablas | 48 | Catálogos (estados, roles, tipos de restricción, niveles de presencia y de seguridad, tipos de establecimiento y de comida, provincias, cantones, distritos, dificultades, unidades, tipos de aporte, categorías), usuarios y correos, productos, recetas, establecimientos, comunidad y guías |
| Procedimientos almacenados | 28 | Patrón `sp_<entidad>_consultar` / `sp_<entidad>_guardar`, más recuperación (`sp_recuperacion_crear/validar/usar`), favoritos, lista de compras, guías, sustituciones, catálogos y `sp_eliminar` |
| Función | 1 | `fn_estado`: obtiene el id de un estado por su nombre |
| Triggers | 10 | Aporte apunta a una sola entidad; solo comercios venden productos; solo restaurantes tienen opciones y restricciones atendidas; los límites de carbohidratos y azúcares solo aplican a condiciones de salud (en inserción y actualización) |
| Restricciones CHECK | 11 | Azúcares ≤ carbohidratos, porción > 0, precio ≥ 0, calificación de 1 a 5, cantidades positivas, entre otras |

Decisiones principales:

- **Sin ENUM ni SET ni JSON:** los valores fijos están en tablas catálogo con llave foránea. Un único catálogo
  `estados` (activo, inactivo, pendiente, aprobado, rechazado, bloqueado, completado) reemplaza a los indicadores sueltos.
- **Reseñas y favoritos separados por entidad** (`resenas_productos`, `favoritos_recetas`, etc.), con llaves foráneas reales.
- **Ubicación jerárquica:** distrito → cantón → provincia.
- **Precio por comercio** en `producto_tiendas`. Si se filtra por un comercio, se compara su precio; si el comercio no
  lo tiene, se usa el precio de referencia del producto.
- **Integridad:** `ON DELETE CASCADE` en datos dependientes (pasos, reseñas, favoritos, direcciones) y `RESTRICT` en
  catálogos, de modo que no se puede borrar una categoría o restricción en uso.

---

## Seguridad

- **Acceso web:** solo `public/` es accesible; el `.htaccess` de la raíz bloquea `app/`, `config/` y `database/`.
- **Base de datos:** cuenta `nutrichoice_app` solo con `EXECUTE`, credenciales en variables de entorno y consultas
  parametrizadas con PDO. Se valida el nombre del procedimiento (`sp_[a-z_]+`) y de la vista.
- **Contraseñas:** `password_hash` / `password_verify`; mínimo 8 caracteres con letras y números (máximo 72 bytes).
- **Sesión:** `session_regenerate_id` al iniciar y cerrar sesión; cookies `HttpOnly` y `SameSite=Lax`; modo estricto;
  límite de **5 intentos** de inicio de sesión cada 10 minutos; cuentas bloqueables.
- **Recuperación de contraseña:** token aleatorio de 256 bits (`random_bytes`); en la base solo se guarda su hash
  SHA-256, con vencimiento de **30 minutos** y uso único. La respuesta es la misma exista o no el correo, y solo funciona
  desde `localhost`.
- **Roles:** validados en el servidor en cada ruta; un colaborador no puede moderar sus propios aportes y el
  administrador no puede cambiar su propio rol ni bloquearse. `Auth::sincronizar()` aplica un cambio de rol o un bloqueo
  aunque la persona tenga la sesión abierta.
- **Cuentas bloqueadas:** no pueden iniciar sesión (403) ni solicitar recuperación de contraseña. El bloqueo solo lo
  quita el administrador; el límite de intentos fallidos es temporal (10 minutos).
- **AJAX:** las respuestas JSON usan las mismas validaciones, permisos y token CSRF que el envío normal; un artículo de
  otra persona responde 404.
- **Formularios:** token CSRF en todo POST; validación en el servidor y en el cliente.
- **Salida:** escape con `e()` (prevención de XSS) y cabeceras `X-Content-Type-Options`, `X-Frame-Options` y `Referrer-Policy`.
- **Errores:** `display_errors` desactivado; la persona ve un mensaje comprensible.

---

## Historias de usuario
### Módulo 1. Inicio y búsqueda
**HU-01 Conocer la plataforma**  
Como visitante, quiero ver cómo funciona NutriChoice para decidir si me registro.
Criterios de aceptación:
- La sección «¿Cómo funciona?» explica tres pasos y solo se muestra sin sesión iniciada.
- El inicio muestra los cuatro productos y las tres recetas más recientes.
**HU-02 Búsqueda rápida**  
Como visitante o usuario, quiero buscar una palabra en productos, recetas y restaurantes a la vez para encontrar opciones rápidamente.
Criterios de aceptación:
- Un solo campo de búsqueda devuelve resultados agrupados por tipo. Si está vacío, no se ejecuta la consulta.
- Los filtros del perfil se aplican en los listados (HU-13, HU-16 y HU-18), pero no en la búsqueda rápida.
**HU-03 Ver mis aportes aprobados en el inicio**  
Como usuario, quiero ver mis aportes aprobados para saber cuáles se han publicado.
Criterios de aceptación:
- Se muestran hasta cuatro aportes propios aprobados y un enlace a «Mis aportes».
- Si no hay resultados, se muestra «Aún no tienes aportes aprobados». Sin sesión, la sección permanece oculta.

### Módulo 2. Acceso
**HU-04 Registrarme**  
Como visitante, quiero crear una cuenta con mis restricciones para recibir resultados adaptados a mis necesidades.
Criterios de aceptación:
- Se exige un nombre de hasta 120 caracteres, un correo válido y único y la aceptación del aviso legal.
- La contraseña requiere al menos ocho caracteres con letras y números, y debe confirmarse. Se guarda con password_hash.
- Se admite exclusión, diabetes o ambas. La exclusión exige al menos una restricción. Para diabetes, el rango es de 0 a 200 g.
- Se asigna el rol de usuario y se inicia sesión automáticamente.
**HU-05 Iniciar sesión**  
Como usuario registrado, quiero ingresar con mi correo y contraseña para utilizar mi perfil.
Criterios de aceptación:
- Si los datos son incorrectos, el mensaje no revela si el correo existe. Tras cinco intentos fallidos, se exige una espera de diez minutos por sesión del navegador.
- Al ingresar, se regenera el identificador de sesión. El administrador accede al panel y los demás usuarios a su perfil o a la página solicitada.
**HU-06 Recuperar la contraseña**  
Como usuario, quiero restablecer mi contraseña si la olvido.
Criterios de aceptación:
- AJAX muestra el mismo mensaje sin recargar la página, exista o no el correo. Las cuentas bloqueadas no pueden recuperar la contraseña.
- Del token de 64 caracteres solo se guarda el hash SHA-256. El token vence a los 30 minutos y se usa una sola vez.
- El buzón simulado solo funciona en localhost si se configura la variable NUTRICHOICE_RECUPERACION_DIR.
**HU-07 Cerrar sesión**  
Como usuario, quiero cerrar mi sesión de forma segura.
Criterios de aceptación:
- El cierre se realiza mediante una solicitud POST con protección CSRF y se regenera el identificador de sesión.
**HU-08 Contactar a la administración**  
Como usuario, quiero saber cómo contactar a la administración incluso si mi cuenta está bloqueada.
Criterios de aceptación:
- El pie de todas las páginas muestra el horario de atención, el teléfono y el correo electrónico.
- Observación. El teléfono y el correo son de demostración. El correo corresponde a la cuenta del administrador.

### Módulo 3. Mi perfil
**HU-09 Gestionar mis restricciones**  
Como usuario, quiero editar mis restricciones por exclusión para que los filtros reflejen mis necesidades.
Criterios de aceptación:
- Si la restricción exige evitar trazas, como en el caso del gluten o el maní, se excluyen los productos con trazas y aquellos cuyos alérgenos no se han verificado.
- Si la restricción permite trazas, como en el caso de la lactosa, se admiten los productos que las contienen.

**HU-10 Perfil nutricional**  
Como usuario con diabetes, quiero definir los límites máximos de carbohidratos y azúcares por porción.
Criterios de aceptación:
- La barra deslizante se mantiene sincronizada con el valor numérico.
- La cantidad de azúcares no puede superar la de carbohidratos.
- Al definir los rangos, se activa el perfil de diabetes si estaba inactivo.

**HU-11 Favoritos sin recargar**  
Como usuario, quiero guardar productos, recetas y restaurantes como favoritos para encontrarlos después.
Criterios de aceptación:
- Un botón en cada ficha permite agregar o quitar favoritos sin recargar la página.
- En «Favoritos», la opción «Quitar» elimina el elemento y actualiza el contador sin recargar la página. Si la lista queda vacía, aparece «Aún no hay elementos guardados».
- Solo se admiten elementos publicados. Si el elemento no existe o está pendiente, se muestra un aviso de error HTTP 404.
- Sin JavaScript, la función sigue disponible con recarga de página.

**HU-12 Lista de compras sin recargar**  
Como usuario, quiero preparar mi lista de compras para llevarla al supermercado.
Criterios de aceptación:
- Se agregan productos desde sus fichas o desde una receta sin recargar la página. De cada receta se incluyen solo los ingredientes aptos para el perfil y se informa cuáles se omitieron.
- Se puede marcar, desmarcar o quitar un artículo sin recargar la página. Los artículos comprados se identifican con una marca de verificación y texto tachado.
- Modificar artículos de otra persona genera un error HTTP 404.
- La adición manual y las opciones «Quitar marcados», «Vaciar» e «Imprimir» usan el envío normal del formulario. «Vaciar» requiere confirmación.

### Módulo 4. Productos
**HU-13 Buscar productos aptos**  
Como usuario, quiero filtrar productos para ver solo aquellos que puedo consumir.
Criterios de aceptación:
- El perfil se aplica automáticamente. Se puede filtrar por categoría, restricciones, carbohidratos, azúcares, marca, tienda y precio máximo.
- El panel de filtros se pliega en dispositivos móviles. El orden de los resultados cambia al seleccionar otra opción.

**HU-14 Ver el detalle de un producto**  
Como usuario, quiero consultar los ingredientes, alérgenos, nutrientes y precios por tienda de un producto.
Criterios de aceptación:
- La ficha indica si los alérgenos están verificados y cuáles se detectan en los ingredientes.
- La calculadora recalcula los nutrientes al cambiar la cantidad. Por ejemplo, al duplicar una porción de 120 kcal, muestra 240 kcal.
**HU-15 Sugerir o corregir un producto**  
Como usuario, quiero proponer un producto nuevo o una corrección a uno existente.
Criterios de aceptación:
- La propuesta queda pendiente de revisión y oculta del catálogo.
- Solo se pueden ingresar precios para los comercios seleccionados.
- Si se aprueba una corrección, se actualiza el registro original.

### Módulo 5. Recetas
**HU-16 Buscar recetas aptas**  
Como usuario, quiero buscar recetas según mis restricciones y el tiempo de preparación.
Criterios de aceptación:
- El listado de recetas aplica automáticamente las restricciones del perfil del usuario.
**HU-17 Publicar una receta**  
Como usuario, quiero compartir una receta con ingredientes del catálogo.
Criterios de aceptación:
- Se pueden agregar y eliminar filas de ingredientes.
- Antes del envío se muestran los carbohidratos y azúcares por porción.
- La receta queda pendiente de revisión.

### Módulo 6. Restaurantes
**HU-18 Buscar restaurantes**  
Como usuario, quiero encontrar restaurantes con opciones compatibles con mis restricciones alimentarias.
Criterios de aceptación:
- Se puede filtrar por provincia, tipo de comida, nivel de seguridad, información nutricional y restricciones.
- La ficha muestra las opciones de menú, la ubicación y los datos de contacto. También advierte sobre el contacto cruzado en la cocina.
**HU-19 Sugerir o actualizar un restaurante**  
Como usuario, quiero sugerir un restaurante o actualizar su información.
Criterios de aceptación:
- Los distritos disponibles cambian según la provincia seleccionada.
- La propuesta queda pendiente de revisión.

### Módulo 7. Primeros pasos
**HU-20 Guía de transición**  
Como persona recién diagnosticada, quiero consultar una guía según mi condición para comenzar mi transición alimentaria con seguridad.
Criterios de aceptación:
- El sistema permite consultar la guía de transición que corresponde a la condición alimentaria del usuario.
**HU-21 Sustituciones**  
Como usuario, quiero consultar con qué puedo reemplazar un ingrediente que no puedo consumir.
Criterios de aceptación:
- El filtro actualiza los resultados al instante.
- Se muestra un contador de resultados y un botón para limpiar la búsqueda.

### Módulo 8. Comunidad
**HU-22 Mis aportes**  
Como usuario, quiero consultar la fecha, el tipo y el estado de mis aportes, así como el motivo de cualquier rechazo.
Criterios de aceptación:
- Cada usuario puede consultar únicamente sus propios aportes.
**HU-23 Reportar un error**  
Como usuario, quiero reportar un dato incorrecto de un producto, receta o restaurante.
Criterios de aceptación:
- El reporte se incorpora a la bandeja de moderación para su revisión.
**HU-24 Reseñar**  
Como usuario, quiero calificar los elementos del catálogo del 1 al 5 y dejar un comentario.
Criterios de aceptación:
- Se admite una reseña por persona y elemento. Si se vuelve a reseñar el mismo elemento, se actualiza la reseña anterior.
- El comentario admite de 5 a 600 caracteres e incluye un contador.
- Solo se pueden reseñar elementos publicados.

### Módulo 9. Moderación y administración
**HU-25 Moderar aportes**  
Como colaborador o administrador, quiero aprobar aportes pendientes, rechazarlos con un motivo o editarlos antes de aprobarlos.
Criterios de aceptación:
- Un colaborador no puede moderar sus propios aportes. El intento genera un error HTTP 403.
- El rechazo exige escribir un motivo de 5 a 300 caracteres en una ventana modal.
- Al aprobar un aporte nuevo, se publica. Al aprobar una corrección, se actualiza el registro original.
**HU-26 Gestionar usuarios**  
Como administrador, quiero cambiar roles y bloquear o desbloquear cuentas.
Criterios de aceptación:
- El administrador no puede cambiar su propio rol ni bloquear su cuenta.
- Una cuenta bloqueada no puede iniciar sesión (HTTP 403) ni recuperar la contraseña.
- Los cambios de rol actualizan los permisos de inmediato, incluso con una sesión abierta. El bloqueo cierra la sesión activa.
**HU-27 Gestionar catálogos**  
Como administrador, quiero crear, editar y eliminar productos, recetas, ingredientes, establecimientos, categorías y características alimentarias.
Criterios de aceptación:
- El sistema impide eliminar registros en uso.
- La eliminación de un registro requiere confirmación.
**HU-28 Panel de indicadores**  
Como administrador, quiero consultar los totales de usuarios, aportes pendientes y registros de los catálogos.
Criterios de aceptación:
- El panel muestra el total de usuarios, la cantidad de aportes pendientes y el número de registros de los catálogos.
**HU-29 Control de acceso por rol**  
Como responsable de la administración del sistema, quiero que cada rol tenga acceso solo a las funciones que le corresponden.
Criterios de aceptación:
- El usuario no puede acceder a moderación ni administración (HTTP 403).
- Dentro del módulo administrativo, el colaborador solo puede moderar aportes. El administrador tiene acceso completo.
- El servidor valida los permisos incluso ante solicitudes POST directas.