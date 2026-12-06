// Vitrina API - Inventario con autenticación JWT, CRUD de productos y subida de imágenes
// Express + persistencia en archivos JSON (no requiere instalar base de datos)
const express = require('express');
const cors = require('cors');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const multer = require('multer');

const PORT = process.env.PORT || 3000;
const DATA_DIR = process.env.DATA_DIR || path.join(__dirname, 'data');
const PRODUCTS_FILE = path.join(DATA_DIR, 'products.json');
const USERS_FILE = path.join(DATA_DIR, 'users.json');
const SEED_FILE = path.join(__dirname, 'data', 'seed.json');
const UPLOADS_DIR = path.join(DATA_DIR, 'uploads');
const JWT_SECRET = process.env.JWT_SECRET || 'vitrina-secreto-de-desarrollo';

const CATEGORIES = ['Tecnología', 'Moda', 'Hogar', 'Belleza', 'Deportes', 'Alimentos'];

// Cuenta de demostración (se crea si no existe ningún usuario)
const DEMO_USER = { name: 'Sarai Soto', email: 'demo@vitrina.pe', password: 'Vitrina2026' };

// ---------- Persistencia ----------
function readJson(file, fallback) {
  if (!fs.existsSync(file)) return fallback();
  return JSON.parse(fs.readFileSync(file, 'utf8'));
}

function writeJson(file, data) {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  const tmp = file + '.tmp';
  fs.writeFileSync(tmp, JSON.stringify(data, null, 2));
  fs.renameSync(tmp, file); // escritura atómica
}

const loadSeed = () => JSON.parse(fs.readFileSync(SEED_FILE, 'utf8'));

// ---------- Contraseñas (scrypt, incluido en Node) ----------
function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.scryptSync(password, salt, 64).toString('hex');
  return `${salt}:${hash}`;
}

function checkPassword(password, stored) {
  const [salt, hash] = stored.split(':');
  const test = crypto.scryptSync(password, salt, 64);
  return crypto.timingSafeEqual(test, Buffer.from(hash, 'hex'));
}

let products = readJson(PRODUCTS_FILE, () => {
  const seed = loadSeed();
  writeJson(PRODUCTS_FILE, seed);
  return seed;
});

let users = readJson(USERS_FILE, () => {
  const list = [{
    id: crypto.randomUUID(), name: DEMO_USER.name, email: DEMO_USER.email,
    password: hashPassword(DEMO_USER.password), createdAt: new Date().toISOString(),
  }];
  writeJson(USERS_FILE, list);
  return list;
});

const publicUser = ({ password, ...u }) => u;
const signToken = (u) => jwt.sign({ sub: u.id, name: u.name, email: u.email }, JWT_SECRET, { expiresIn: '7d' });

// ---------- Validación ----------
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

function validateProduct(body, partial = false) {
  const errors = {};
  const out = {};

  if (!partial || body.name !== undefined) {
    const name = typeof body.name === 'string' ? body.name.trim() : '';
    if (name.length < 2) errors.name = 'El nombre debe tener al menos 2 caracteres';
    else if (name.length > 60) errors.name = 'El nombre no debe superar 60 caracteres';
    else out.name = name;
  }
  if (!partial || body.category !== undefined) {
    if (!CATEGORIES.includes(body.category)) errors.category = `Categoría inválida (${CATEGORIES.join(', ')})`;
    else out.category = body.category;
  }
  if (!partial || body.price !== undefined) {
    const price = Number(body.price);
    if (!Number.isFinite(price) || price < 0) errors.price = 'El precio debe ser un número mayor o igual a 0';
    else out.price = Math.round(price * 100) / 100;
  }
  if (!partial || body.stock !== undefined) {
    const stock = Number(body.stock);
    if (!Number.isInteger(stock) || stock < 0) errors.stock = 'El stock debe ser un entero mayor o igual a 0';
    else out.stock = stock;
  }
  if (body.description !== undefined) {
    const d = String(body.description).trim();
    if (d.length > 300) errors.description = 'La descripción no debe superar 300 caracteres';
    else out.description = d;
  } else if (!partial) out.description = '';

  if (body.image !== undefined) out.image = body.image ? String(body.image) : '';
  else if (!partial) out.image = '';

  if (body.favorite !== undefined) out.favorite = Boolean(body.favorite);
  else if (!partial) out.favorite = false;

  return { errors, data: out, ok: Object.keys(errors).length === 0 };
}

// ---------- App ----------
const app = express();
app.use(cors());
app.use(express.json());

// Logger con colores
app.use((req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    if (req.path.startsWith('/images') || req.path.startsWith('/uploads')) return;
    const color = res.statusCode >= 400 ? 31 : res.statusCode >= 300 ? 33 : 32;
    console.log(`\x1b[${color}m${res.statusCode}\x1b[0m ${req.method.padEnd(6)} ${req.originalUrl} - ${Date.now() - start}ms`);
  });
  next();
});

// Imágenes: fotos de ejemplo y fotos subidas desde la app
app.use('/images', express.static(path.join(__dirname, 'public', 'images'), { maxAge: '7d' }));
app.use('/uploads', express.static(UPLOADS_DIR, { maxAge: '7d' }));

app.get('/', (req, res) => {
  res.json({
    name: 'Vitrina API',
    version: '2.0.0',
    auth: 'Bearer token (JWT) en el header Authorization',
    endpoints: {
      'POST /api/auth/register': 'Crear cuenta { name, email, password }',
      'POST /api/auth/login': 'Iniciar sesión { email, password } → { token, user }',
      'GET /api/auth/me': 'Usuario de la sesión 🔒',
      'GET /api/products': 'Listar 🔒 (?search=, ?category=, ?sort=name|price|stock|recent, ?favorites=true)',
      'GET /api/products/:id': 'Obtener uno 🔒',
      'POST /api/products': 'Crear 🔒',
      'PUT /api/products/:id': 'Actualizar completo 🔒',
      'PATCH /api/products/:id': 'Actualizar parcial 🔒',
      'DELETE /api/products/:id': 'Eliminar 🔒',
      'POST /api/upload': 'Subir imagen (multipart, campo "image") 🔒',
      'GET /api/stats': 'Estadísticas del inventario 🔒',
      'GET /api/categories': 'Categorías válidas',
    },
  });
});

app.get('/api/health', (req, res) => res.json({ status: 'ok', uptime: process.uptime() }));
app.get('/api/categories', (req, res) => res.json(CATEGORIES));

// ---------- Autenticación ----------
app.post('/api/auth/register', (req, res) => {
  const { name = '', email = '', password = '' } = req.body || {};
  const errors = {};
  if (String(name).trim().length < 2) errors.name = 'Ingresa tu nombre';
  if (!EMAIL_RE.test(String(email).trim())) errors.email = 'Correo inválido';
  if (String(password).length < 6) errors.password = 'La contraseña debe tener al menos 6 caracteres';
  const mail = String(email).trim().toLowerCase();
  if (!errors.email && users.some((u) => u.email === mail)) errors.email = 'Este correo ya está registrado';
  if (Object.keys(errors).length) return res.status(422).json({ message: 'Revisa los datos', errors });

  const user = {
    id: crypto.randomUUID(), name: String(name).trim(), email: mail,
    password: hashPassword(String(password)), createdAt: new Date().toISOString(),
  };
  users.push(user);
  writeJson(USERS_FILE, users);
  res.status(201).json({ token: signToken(user), user: publicUser(user) });
});

app.post('/api/auth/login', (req, res) => {
  const { email = '', password = '' } = req.body || {};
  const user = users.find((u) => u.email === String(email).trim().toLowerCase());
  if (!user || !checkPassword(String(password), user.password)) {
    return res.status(401).json({ message: 'Correo o contraseña incorrectos' });
  }
  res.json({ token: signToken(user), user: publicUser(user) });
});

// Middleware: exige un token válido
function auth(req, res, next) {
  const [type, token] = (req.headers.authorization || '').split(' ');
  if (type !== 'Bearer' || !token) return res.status(401).json({ message: 'Debes iniciar sesión' });
  try {
    const payload = jwt.verify(token, JWT_SECRET);
    const user = users.find((u) => u.id === payload.sub);
    if (!user) return res.status(401).json({ message: 'La sesión ya no es válida' });
    req.user = user;
    next();
  } catch {
    res.status(401).json({ message: 'La sesión expiró, vuelve a ingresar' });
  }
}

app.get('/api/auth/me', auth, (req, res) => res.json(publicUser(req.user)));

// ---------- CRUD de productos (protegido) ----------
app.get('/api/products', auth, (req, res) => {
  const { search = '', category, sort = 'recent', order, favorites } = req.query;
  const q = String(search).toLowerCase().trim();
  let list = products.filter((p) =>
    (!q || p.name.toLowerCase().includes(q) || p.description.toLowerCase().includes(q) || p.category.toLowerCase().includes(q)) &&
    (!category || category === 'Todos' || p.category === category) &&
    (favorites !== 'true' || p.favorite)
  );
  const dir = order === 'asc' ? 1 : order === 'desc' ? -1 : sort === 'name' ? 1 : -1;
  const key = { name: 'name', price: 'price', stock: 'stock', recent: 'updatedAt' }[sort] || 'updatedAt';
  list = [...list].sort((a, b) =>
    typeof a[key] === 'string' ? a[key].localeCompare(b[key]) * dir : (a[key] - b[key]) * dir
  );
  res.json(list);
});

app.get('/api/products/:id', auth, (req, res) => {
  const p = products.find((x) => x.id === req.params.id);
  if (!p) return res.status(404).json({ message: 'Producto no encontrado' });
  res.json(p);
});

app.post('/api/products', auth, (req, res) => {
  const { ok, errors, data } = validateProduct(req.body || {});
  if (!ok) return res.status(422).json({ message: 'Datos inválidos', errors });
  const now = new Date().toISOString();
  const product = { id: crypto.randomUUID(), ...data, createdBy: req.user.name, createdAt: now, updatedAt: now };
  products.unshift(product);
  writeJson(PRODUCTS_FILE, products);
  res.status(201).json(product);
});

function update(partial) {
  return (req, res) => {
    const idx = products.findIndex((x) => x.id === req.params.id);
    if (idx === -1) return res.status(404).json({ message: 'Producto no encontrado' });
    const { ok, errors, data } = validateProduct(req.body || {}, partial);
    if (!ok) return res.status(422).json({ message: 'Datos inválidos', errors });
    products[idx] = { ...products[idx], ...data, updatedAt: new Date().toISOString() };
    writeJson(PRODUCTS_FILE, products);
    res.json(products[idx]);
  };
}
app.put('/api/products/:id', auth, update(false));
app.patch('/api/products/:id', auth, update(true));

app.delete('/api/products/:id', auth, (req, res) => {
  const idx = products.findIndex((x) => x.id === req.params.id);
  if (idx === -1) return res.status(404).json({ message: 'Producto no encontrado' });
  const [removed] = products.splice(idx, 1);
  writeJson(PRODUCTS_FILE, products);
  res.json(removed);
});

// ---------- Subida de imágenes ----------
const upload = multer({
  storage: multer.diskStorage({
    destination: (req, file, cb) => {
      fs.mkdirSync(UPLOADS_DIR, { recursive: true });
      cb(null, UPLOADS_DIR);
    },
    filename: (req, file, cb) => {
      const ext = (path.extname(file.originalname) || '.jpg').toLowerCase();
      cb(null, `${Date.now()}-${crypto.randomBytes(4).toString('hex')}${ext}`);
    },
  }),
  limits: { fileSize: 8 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const okExt = /\.(jpe?g|png|webp|gif|heic)$/i.test(file.originalname);
    cb(null, okExt || file.mimetype.startsWith('image/'));
  },
});

app.post('/api/upload', auth, upload.single('image'), (req, res) => {
  if (!req.file) return res.status(422).json({ message: 'Envía una imagen válida (jpg, png o webp)' });
  res.status(201).json({ url: `/uploads/${req.file.filename}` });
});

// ---------- Estadísticas ----------
app.get('/api/stats', auth, (req, res) => {
  const byCategory = Object.fromEntries(CATEGORIES.map((c) => [c, { count: 0, units: 0, value: 0 }]));
  products.forEach((p) => {
    const c = byCategory[p.category] || (byCategory[p.category] = { count: 0, units: 0, value: 0 });
    c.count += 1;
    c.units += p.stock;
    c.value = Math.round((c.value + p.price * p.stock) * 100) / 100;
  });
  const top = [...products].sort((a, b) => b.price * b.stock - a.price * a.stock).slice(0, 5);
  res.json({
    total: products.length,
    units: products.reduce((s, p) => s + p.stock, 0),
    inventoryValue: Math.round(products.reduce((s, p) => s + p.price * p.stock, 0) * 100) / 100,
    inStock: products.filter((p) => p.stock > 5).length,
    lowStock: products.filter((p) => p.stock > 0 && p.stock <= 5).length,
    outOfStock: products.filter((p) => p.stock === 0).length,
    favorites: products.filter((p) => p.favorite).length,
    byCategory,
    top,
  });
});

app.post('/api/reset', auth, (req, res) => {
  products = loadSeed();
  writeJson(PRODUCTS_FILE, products);
  res.json({ message: 'Datos restaurados', total: products.length });
});

app.use((req, res) => res.status(404).json({ message: 'Ruta no encontrada' }));
app.use((err, req, res, next) => {
  if (err.type === 'entity.parse.failed') return res.status(400).json({ message: 'JSON mal formado' });
  if (err instanceof multer.MulterError) return res.status(422).json({ message: 'La imagen supera los 8 MB' });
  console.error(err);
  res.status(500).json({ message: 'Error interno del servidor' });
});

if (require.main === module) {
  app.listen(PORT, '0.0.0.0', () => {
    const nets = require('os').networkInterfaces();
    const ips = Object.values(nets).flat().filter((n) => n && n.family === 'IPv4' && !n.internal).map((n) => n.address);
    console.log('\n  \x1b[33m◆ Vitrina API\x1b[0m lista');
    console.log(`  Local:      http://localhost:${PORT}`);
    console.log(`  Emulador:   http://10.0.2.2:${PORT}`);
    ips.forEach((ip) => console.log(`  Celular:    http://${ip}:${PORT}`));
    console.log(`  Cuenta demo: ${DEMO_USER.email}\n`);
  });
}

module.exports = app;
module.exports.DEMO_USER = DEMO_USER;
