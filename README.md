# Vitrina: CRUD con API REST + Flutter

**Vitrina** es una app móvil hecha en **Flutter** para gestionar el inventario de una tienda. Se conecta a una **API REST en Node.js + Express** con **inicio de sesión (JWT)**.

Con ella puedes **crear, listar, ver, editar y eliminar** productos con **fotos reales**: las tomas con la cámara o las eliges de la galería, y se suben al servidor.

<p align="center">
  <img src="docs/capturas/01-login.png" width="190"/>
  <img src="docs/capturas/02-inicio.png" width="190"/>
  <img src="docs/capturas/04-detalle.png" width="190"/>
  <img src="docs/capturas/07-resumen.png" width="190"/>
</p>

## Funcionalidades

- **Inicio de sesión y registro**:
  - pantallas con foto de fondo animada
  - token JWT guardado en el teléfono
  - la sesión se recupera al volver a abrir la app
- **Catálogo**:
  - encabezado con foto y el valor total del inventario
  - búsqueda en vivo, filtro por categoría y orden (recientes, nombre, precio, stock)
  - carrusel de destacados
- **CRUD completo**:
  - crear y editar con foto (galería o cámara)
  - ver el detalle
  - eliminar con confirmación y opción **Deshacer**
- **Stock rápido**: botones **+ / −** en el detalle (PATCH) y etiquetas de *stock bajo* y *agotado*.
- **Favoritos**: se marcan con un toque y tienen su propia pestaña.
- **Resumen**:
  - valor del inventario
  - gráfico de dona del estado del stock
  - valor por categoría
  - top 5
- **Perfil**:
  - tema claro, oscuro o del sistema
  - URL del servidor configurable
  - restaurar datos de ejemplo
  - cerrar sesión
- **Diseño propio**:
  - paleta crema, terracota y verde bosque
  - tipografías Fraunces y Manrope
  - transiciones Hero y efecto vidrio (glass)

## Arquitectura

```
┌──────────────────────┐  HTTP + JSON + JWT  ┌────────────────────────┐
│  App Flutter (móvil) │ ──────────────────▶ │  API REST (Express)    │
│  pantallas + http    │ ◀────────────────── │  auth + CRUD + fotos   │
└──────────────────────┘                     └────────────────────────┘
```

| Carpeta / archivo | Contenido |
|---|---|
| `lib/` | **Código de la app Flutter** (pantallas, modelos, servicio de la API y widgets) |
| `pubspec.yaml` | Dependencias del proyecto Flutter |
| `android/` | Proyecto Android de Flutter |
| `assets/` | Fotos de fondo y tipografías |
| `test/` | Pruebas de la app |
| `api/` | API REST en Node.js + Express (datos en `data/*.json`, fotos en `public/images` y `data/uploads`) |
| `docs/capturas/` | Capturas de pantalla |

```
lib/
├── main.dart                  # Punto de entrada, tema y navegación
├── theme.dart                 # Colores, tipografías y estilos
├── models/product.dart        # Modelos: Producto, Usuario, Estadísticas
├── services/api_service.dart  # Conexión con la API (http + token JWT)
├── screens/                   # Login, registro, catálogo, detalle, formulario, resumen, favoritos, perfil
└── widgets/                   # Tarjeta de producto, componentes comunes, selector de servidor
```

## Endpoints de la API

Todas las rutas de productos requieren el encabezado `Authorization: Bearer <token>`.

| Método | Ruta | Descripción |
|---|---|---|
| `POST` | `/api/auth/register` | Crear cuenta → `{ token, user }` |
| `POST` | `/api/auth/login` | Iniciar sesión → `{ token, user }` |
| `GET` | `/api/auth/me` | Usuario de la sesión actual |
| `GET` | `/api/products?search=&category=&sort=&order=&favorites=` | **Read**: lista con búsqueda, filtro y orden |
| `GET` | `/api/products/:id` | **Read**: un producto |
| `POST` | `/api/products` | **Create** |
| `PUT` | `/api/products/:id` | **Update** completo |
| `PATCH` | `/api/products/:id` | **Update** parcial (stock, favorito) |
| `DELETE` | `/api/products/:id` | **Delete** |
| `POST` | `/api/upload` | Subir foto (multipart, campo `image`) → `{ url }` |
| `GET` | `/api/stats` | Estadísticas del inventario |
| `POST` | `/api/reset` | Restaurar los 19 productos de ejemplo |

## Cuenta demo

| Correo | Contraseña |
|---|---|
| `demo@vitrina.pe` | `Vitrina2026` |

En el login también está el botón **"Entrar con la cuenta demo"**.

## Cómo ejecutarlo

### 1. API

```bash
cd api
npm install
npm start        # http://localhost:3000
npm test         # 18 pruebas automáticas
```

### 2. App Flutter (desde la raíz del repositorio)

```bash
flutter pub get
flutter run
```

- En el **emulador de Android**, la app usa `http://10.0.2.2:3000`, que apunta al `localhost` de la PC.
- En un **celular físico**, conéctalo a la misma red Wi-Fi que la PC. Luego, en la app, toca **Servidor** (en el login o en Perfil) y escribe la IP de la PC, por ejemplo `http://192.168.1.50:3000`.

Para generar el APK:

```bash
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

## Capturas

| Login | Catálogo | Detalle | Editar |
|---|---|---|---|
| <img src="docs/capturas/01-login.png" width="180"/> | <img src="docs/capturas/03-catalogo.png" width="180"/> | <img src="docs/capturas/04-detalle.png" width="180"/> | <img src="docs/capturas/05-editar.png" width="180"/> |
| **Eliminar** | **Favoritos** | **Perfil** | **Modo oscuro** |
| <img src="docs/capturas/06-eliminar.png" width="180"/> | <img src="docs/capturas/08-favoritos.png" width="180"/> | <img src="docs/capturas/09-perfil.png" width="180"/> | <img src="docs/capturas/10-oscuro.png" width="180"/> |
| **Nuevo producto** | **Registro** | **Resumen** | **Inicio** |
| <img src="docs/capturas/11-nuevo.png" width="180"/> | <img src="docs/capturas/12-registro.png" width="180"/> | <img src="docs/capturas/07-resumen.png" width="180"/> | <img src="docs/capturas/02-inicio.png" width="180"/> |

## Tecnologías

- **App**: Flutter 3 · Dart · Material 3 · `http` · `shared_preferences` · `image_picker`
- **API**: Node.js · Express · `jsonwebtoken` · `multer` · contraseñas con `scrypt`
- **Fotos**: productos de [DummyJSON](https://dummyjson.com) · fondos de [Unsplash](https://unsplash.com)
