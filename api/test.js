// Prueba automática de todos los endpoints (autenticación + CRUD + imágenes)
// Uso: npm test   (levanta la API en un puerto temporal con datos temporales)
const os = require('os');
const fs = require('fs');
const path = require('path');
process.env.DATA_DIR = fs.mkdtempSync(path.join(os.tmpdir(), 'vitrina-test-'));
const app = require('./server');
const { DEMO_USER } = app;

const server = app.listen(0, async () => {
  const base = `http://127.0.0.1:${server.address().port}`;
  let passed = 0;
  let failed = 0;
  let token = '';
  const check = (name, cond) => {
    cond ? passed++ : failed++;
    console.log(`${cond ? '\x1b[32m✔' : '\x1b[31m✘'}\x1b[0m ${name}`);
  };
  const req = async (method, url, body, auth = true) => {
    const r = await fetch(base + '/api' + url, {
      method,
      headers: { 'Content-Type': 'application/json', ...(auth && token ? { Authorization: `Bearer ${token}` } : {}) },
      body: body ? JSON.stringify(body) : undefined,
    });
    return { status: r.status, body: await r.json() };
  };

  try {
    let r = await req('GET', '/products', null, false);
    check('Sin token → 401', r.status === 401);

    r = await req('POST', '/auth/login', { email: DEMO_USER.email, password: 'incorrecta' }, false);
    check('Login con contraseña incorrecta → 401', r.status === 401);

    r = await req('POST', '/auth/login', { email: DEMO_USER.email, password: DEMO_USER.password }, false);
    check('Login correcto devuelve token', r.status === 200 && !!r.body.token && !r.body.user.password);
    token = r.body.token;

    r = await req('POST', '/auth/register', { name: 'Ana', email: 'correo-malo', password: '123' }, false);
    check('Registro inválido → 422 con errores', r.status === 422 && r.body.errors.email && r.body.errors.password);

    r = await req('POST', '/auth/register', { name: 'Ana Pérez', email: 'ana@test.pe', password: 'secreta1' }, false);
    check('Registro correcto → 201 con token', r.status === 201 && !!r.body.token);

    r = await req('GET', '/auth/me');
    check('GET /auth/me devuelve el usuario', r.status === 200 && r.body.email === DEMO_USER.email);

    r = await req('GET', '/products');
    check('GET /products lista los 19 productos', r.status === 200 && r.body.length === 19);

    r = await req('POST', '/products', { name: 'Teclado mecánico', category: 'Tecnología', price: 199.99, stock: 7, image: '/images/x.webp' });
    check('POST /products crea un producto (201)', r.status === 201 && r.body.id && r.body.image === '/images/x.webp');
    const id = r.body.id;

    r = await req('POST', '/products', { name: 'X', category: 'Nada', price: -1, stock: 1.5 });
    check('POST con datos inválidos → 422', r.status === 422 && Object.keys(r.body.errors).length === 4);

    r = await req('PUT', `/products/${id}`, { name: 'Teclado RGB', category: 'Tecnología', price: 249, stock: 10 });
    check('PUT /products/:id actualiza', r.status === 200 && r.body.price === 249 && r.body.stock === 10);

    r = await req('PATCH', `/products/${id}`, { favorite: true });
    check('PATCH /products/:id actualiza parcialmente', r.status === 200 && r.body.favorite === true && r.body.price === 249);

    r = await req('GET', '/products?search=rgb');
    check('Búsqueda por texto', r.body.length === 1);

    r = await req('GET', '/products?category=Deportes&sort=price&order=asc');
    check('Filtro por categoría y orden', r.body.length === 2 && r.body[0].price <= r.body[1].price);

    r = await req('GET', '/stats');
    check('GET /stats calcula estadísticas', r.body.total === 20 && r.body.outOfStock === 1 && r.body.top.length === 5);

    const form = new FormData();
    form.append('image', new Blob([fs.readFileSync(path.join(__dirname, 'public/images/miel.webp'))], { type: 'image/webp' }), 'foto.webp');
    const up = await fetch(base + '/api/upload', { method: 'POST', headers: { Authorization: `Bearer ${token}` }, body: form });
    const upBody = await up.json();
    check('POST /upload guarda la imagen', up.status === 201 && upBody.url.startsWith('/uploads/'));
    const img = await fetch(base + upBody.url);
    check('La imagen subida se puede descargar', img.status === 200);

    r = await req('DELETE', `/products/${id}`);
    check('DELETE /products/:id elimina', r.status === 200);

    r = await req('GET', `/products/${id}`);
    check('El eliminado ya no existe (404)', r.status === 404);
  } catch (e) {
    failed++;
    console.error(e);
  }

  console.log(`\n${passed} pasaron, ${failed} fallaron`);
  fs.rmSync(process.env.DATA_DIR, { recursive: true, force: true });
  process.exitCode = failed ? 1 : 0;
  server.closeAllConnections();
  server.close();
});
