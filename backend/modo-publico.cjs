'use strict';
const { isIP } = require('node:net');

const modoPublico = () => process.env.CASABLANCA_PUBLICO === 'true';
const origenPublico = () => 'https://zero0ka.github.io';

function configurarModoPublico(app, pool) {
  if (!modoPublico()) return;
  app.disable('x-powered-by');
  app.set('trust proxy', 'loopback');
  app.use((req, res, next) => {
    // Cada proxy aporta la IP final; se ignoran los valores anteriores enviados por el cliente.
    const forwarded = String(req.headers['x-forwarded-for'] || '').split(',').at(-1).trim();
    const ip = process.env.CASABLANCA_TUNEL_PROVEEDOR === 'ngrok' ? forwarded : req.headers['cf-connecting-ip'];
    if (typeof ip === 'string' && isIP(ip)) req.headers['x-forwarded-for'] = ip;
    else delete req.headers['x-forwarded-for'];
    next();
  });
  app.get('/api/publico/estado', async (req, res) => {
    res.set('Cache-Control', 'no-store');
    if (req.headers.origin === origenPublico()) {
      res.vary('Origin');
      res.set('Access-Control-Allow-Origin', origenPublico());
    }
    try {
      await pool.query('SELECT 1');
      const id = process.env.CASABLANCA_PUBLICACION_ID;
      res.json({ conectado: true, modo: 'github-pages', ...(id ? { publicacion_id: id } : {}) });
    } catch {
      res.status(503).json({ conectado: false, modo: 'github-pages' });
    }
  });
  app.use('/api', (req, res, next) => {
    res.set('Cache-Control', 'no-store');
    // El diagnóstico local del administrador fijo no se publica.
    if (req.path === '/estado') return res.status(404).json({ mensaje: 'No disponible.' });
    if (req.headers.origin !== origenPublico()) {
      return res.status(403).json({ mensaje: 'Origen no permitido.' });
    }
    res.vary('Origin');
    res.set('Access-Control-Allow-Origin', origenPublico());
    res.set('Access-Control-Expose-Headers', 'Retry-After');
    if (req.method === 'OPTIONS') {
      const method = req.headers['access-control-request-method'];
      const headers = String(req.headers['access-control-request-headers'] || '')
        .toLowerCase().split(',').map(x => x.trim()).filter(Boolean);
      const allowed = ['content-type', 'authorization'];
      if (process.env.CASABLANCA_TUNEL_PROVEEDOR === 'ngrok') allowed.push('ngrok-skip-browser-warning');
      if (!['GET', 'POST', 'PATCH', 'PUT', 'DELETE'].includes(method) ||
          headers.some(x => !allowed.includes(x))) {
        return res.status(403).json({ mensaje: 'Solicitud no permitida.' });
      }
      return res.status(204)
        .set('Access-Control-Allow-Methods', 'GET, POST, PATCH, PUT, DELETE')
        .set('Access-Control-Allow-Headers', allowed.join(', '))
        .set('Access-Control-Max-Age', '300').end();
    }
    next();
  });
}

module.exports = { modoPublico, origenPublico, configurarModoPublico };
