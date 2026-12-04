import test from 'node:test'
import assert from 'node:assert/strict'
import { createRequire } from 'node:module'
import fs from 'node:fs/promises'
import vm from 'node:vm'
const require = createRequire(import.meta.url)
const express = require('../backend/node_modules/express')
const { configurarModoPublico } = require('../backend/modo-publico.cjs')

async function apiCase(provider, task) {
  const keys = ['CASABLANCA_PUBLICO', 'CASABLANCA_TUNEL_PROVEEDOR', 'CASABLANCA_PUBLICACION_ID']
  const saved = keys.map(key => process.env[key])
  process.env.CASABLANCA_PUBLICO = 'true'; process.env.CASABLANCA_TUNEL_PROVEEDOR = provider; process.env.CASABLANCA_PUBLICACION_ID = 'instancia-actual'
  const app = express()
  configurarModoPublico(app, { query: async () => ({ rows: [] }) })
  app.get('/api/prueba', (req, res) => res.json({ ip: req.ip }))
  const server = await new Promise(resolve => { const s = app.listen(0, '127.0.0.1', () => resolve(s)) })
  try { await task('http://127.0.0.1:' + server.address().port) }
  finally {
    await new Promise(resolve => server.close(resolve))
    keys.forEach((key, i) => { if (saved[i] === undefined) delete process.env[key]; else process.env[key] = saved[i] })
  }
}

test('ngrok admite el preflight del frontend con su cabecera documentada', () => apiCase('ngrok', async base => {
  const response = await fetch(base + '/api/prueba', { method: 'OPTIONS', headers: { Origin: 'https://zero0ka.github.io', 'Access-Control-Request-Method': 'POST', 'Access-Control-Request-Headers': 'content-type, authorization, ngrok-skip-browser-warning' } })
  assert.equal(response.status, 204)
  assert.equal(response.headers.get('access-control-allow-origin'), 'https://zero0ka.github.io')
  assert.match(response.headers.get('access-control-allow-headers'), /ngrok-skip-browser-warning/)
}))
test('ngrok sigue rechazando otros orígenes y cabeceras no autorizadas', () => apiCase('ngrok', async base => {
  const other = await fetch(base + '/api/prueba', { headers: { Origin: 'https://evil.example' } })
  assert.equal(other.status, 403); assert.equal(other.headers.get('access-control-allow-origin'), null)
  const extra = await fetch(base + '/api/prueba', { method: 'OPTIONS', headers: { Origin: 'https://zero0ka.github.io', 'Access-Control-Request-Method': 'GET', 'Access-Control-Request-Headers': 'x-admin' } })
  assert.equal(extra.status, 403)
}))
test('Cloudflare conserva la política de cabeceras anterior', () => apiCase('cloudflare', async base => {
  const response = await fetch(base + '/api/prueba', { method: 'OPTIONS', headers: { Origin: 'https://zero0ka.github.io', 'Access-Control-Request-Method': 'GET', 'Access-Control-Request-Headers': 'ngrok-skip-browser-warning' } })
  assert.equal(response.status, 403)
}))
test('ngrok utiliza la última IP añadida por el proxy e ignora cf-connecting-ip', () => apiCase('ngrok', async base => {
  const response = await fetch(base + '/api/prueba', { headers: { Origin: 'https://zero0ka.github.io', 'X-Forwarded-For': '1.1.1.1, 198.51.100.4', 'CF-Connecting-IP': '2.2.2.2' } })
  assert.equal((await response.json()).ip, '198.51.100.4')
}))
test('La comprobación pública identifica la instancia sin credenciales de BD ni de usuario', () => apiCase('ngrok', async base => {
  const response = await fetch(base + '/api/publico/estado', { headers: { Origin: 'https://zero0ka.github.io' } })
  assert.deepEqual(await response.json(), { conectado: true, modo: 'github-pages', publicacion_id: 'instancia-actual' })
}))

test('El transporte de navegador conserva Bearer y omite cookies a través de ngrok', async () => {
  const source = (await fs.readFile(new URL('../src/components/demoTransport.js', import.meta.url), 'utf8'))
    .replace(/^import .*\n/gm, '').replaceAll('import.meta.env.BASE_URL', JSON.stringify('/proyecto_casablanca/'))
    .replaceAll('import.meta.env.DEV', 'false').replace('export async function fetchApi', 'async function fetchApi')
  const { publicApiDestination } = await import('../src/services/publicApiPolicy.js')
  const policy = { proveedor: 'ngrok', origen: 'https://mi-demo.ngrok-free.dev' }
  const storage = new Map(), requests = []
  const token = 'a'.repeat(64), vence = new Date(Date.now() + 60000).toISOString()
  const context = vm.createContext({
    URL, Headers, Date, Map, JSON, Error, publicApiPolicy: policy, publicApiDestination,
    window: { location: { hostname: 'zero0ka.github.io' }, sessionStorage: { getItem: key => storage.get(key) || null, setItem: (key, value) => storage.set(key, value), removeItem: key => storage.delete(key) } },
    fetch: async (url, options) => {
      requests.push({ url, options })
      if (url.includes('demo-api.json')) return Response.json({ activo: true, api_url: policy.origen + '/api' })
      if (url.endsWith('/login')) return Response.json({ token_sesion: token, vence_en: vence })
      return Response.json({ ok: true })
    },
  })
  vm.runInContext(source + '\nglobalThis.sendApi = fetchApi', context)
  await context.sendApi('/proyecto_casablanca/api/login', { method: 'POST', body: '{}' })
  await context.sendApi('/proyecto_casablanca/api/admin/usuarios')
  const req = requests.at(-1)
  assert.equal(req.url, policy.origen + '/api/admin/usuarios')
  assert.equal(req.options.headers.get('ngrok-skip-browser-warning'), '1')
  assert.equal(req.options.headers.get('Authorization'), 'Bearer ' + token)
  assert.equal(req.options.credentials, 'omit'); assert.equal(req.options.redirect, 'error')
})
