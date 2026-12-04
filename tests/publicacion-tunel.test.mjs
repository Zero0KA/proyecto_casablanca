import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import { EventEmitter } from 'node:events'
import { PassThrough } from 'node:stream'
import { createRequire } from 'node:module'
import { publicApiDestination } from '../src/services/publicApiPolicy.js'
const require = createRequire(import.meta.url)
const { normalizeSettings, readSettings, redact, failureMessage, openTunnel, expectedHealth } = require('../backend/publicacion-tunel.cjs')
const { configurePublication } = require('../configurar-publicacion.cjs')

function fakeProcess() {
  const child = new EventEmitter()
  child.stdout = new PassThrough(); child.stderr = new PassThrough(); child.exitCode = null
  child.kill = () => { child.exitCode = 1; child.emit('close', 1, null) }
  return child
}
function fixture(task) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'casablanca-publicacion-'))
  fs.mkdirSync(path.join(root, 'src/data'), { recursive: true }); fs.mkdirSync(path.join(root, 'backend'))
  fs.writeFileSync(path.join(root, 'package.json'), JSON.stringify({ name: 'proyecto_casablanca' }))
  fs.writeFileSync(path.join(root, 'src/data/publicApiPolicy.json'), JSON.stringify({ proveedor: null, origen: null }))
  try { return task(root) } finally { fs.rmSync(root, { recursive: true, force: true }) }
}

test('Sin configuración local continúa Cloudflare temporal', () => fixture(root => {
  assert.deepEqual(readSettings(root), { proveedor: 'cloudflare', origen: null })
}))
test('Los dos dominios gratuitos de ngrok se normalizan a un origen HTTPS', () => {
  for (const suffix of ['app', 'dev']) assert.deepEqual(normalizeSettings({ proveedor: 'ngrok', origen: `https://mi-demo.ngrok-free.${suffix}/` }), { proveedor: 'ngrok', origen: `https://mi-demo.ngrok-free.${suffix}` })
})
test('La configuración rechaza comandos, credenciales, HTTP, puertos y rutas', () => {
  for (const origen of ['http://a.ngrok-free.app', 'https://a.ngrok-free.app:5432', 'https://user:pass@a.ngrok-free.app', 'https://a.ngrok-free.app/api', 'https://a.ngrok-free.app?x=1', 'https://a.ngrok-free.app#x', 'https://a.ngrok-free.app\\evil', 'https://a.ngrok-free.app & calc', 'https://127.0.0.1', 'https://localhost', 'https://a.ngrok-free.app.evil.com', 'https://evil.com']) {
    assert.throws(() => normalizeSettings({ proveedor: 'ngrok', origen }), undefined, origen)
  }
  assert.throws(() => normalizeSettings({ proveedor: 'ngrok', origen: 'https://a.ngrok-free.dev', authtoken: 'no' }))
})
test('La política publicada admite solo el origen fijo autorizado', () => {
  const policy = { proveedor: 'ngrok', origen: 'https://mi-demo.ngrok-free.dev' }
  assert.equal(publicApiDestination(policy.origen + '/api', policy).ngrok, true)
  for (const value of ['https://otro.ngrok-free.dev/api', 'http://mi-demo.ngrok-free.dev/api', policy.origen + '/api/extra', policy.origen + '/api?x=1', policy.origen + '/api#x', 'https://user@mi-demo.ngrok-free.dev/api', policy.origen + ':5432/api', policy.origen + '/api\\x']) assert.equal(publicApiDestination(value, policy), null, value)
  assert.equal(publicApiDestination(policy.origen + '/api'), null)
  assert.equal(publicApiDestination('https://antigua.trycloudflare.com/api', policy), null)
})
test('La política conserva Quick Tunnels y admite un dominio propio explícito', () => {
  assert.equal(publicApiDestination('https://casa-demo.trycloudflare.com/api').ngrok, false)
  assert.equal(publicApiDestination('https://casa.trycloudflare.com.evil.com/api'), null)
  assert.equal(publicApiDestination('https://api.example.com/api', { proveedor: 'externo', origen: 'https://api.example.com' }).api, 'https://api.example.com/api')
})
test('Configurar conserva archivos privados y respalda la política anterior', () => fixture(root => {
  fs.writeFileSync(path.join(root, 'backend/.env'), 'TEST_PRIVATE=conservar')
  fs.writeFileSync(path.join(root, 'otros.txt'), 'conservar')
  const result = configurePublication(root, { proveedor: 'ngrok', origen: 'https://mi-demo.ngrok-free.app' })
  assert.equal(fs.readFileSync(path.join(root, 'backend/.env'), 'utf8'), 'TEST_PRIVATE=conservar')
  assert.equal(fs.readFileSync(path.join(root, 'otros.txt'), 'utf8'), 'conservar')
  assert.ok(fs.existsSync(path.join(result.backup, 'src/data/publicApiPolicy.json')))
  assert.equal(readSettings(root).proveedor, 'ngrok')
  assert.equal(configurePublication(root, readSettings(root)).changed, 0)
}))
test('Una dirección local diferente de la versionada bloquea la publicación', () => fixture(root => {
  configurePublication(root, { proveedor: 'ngrok', origen: 'https://mi-demo.ngrok-free.app' })
  fs.writeFileSync(path.join(root, '.publicacion.local.json'), JSON.stringify({ proveedor: 'ngrok', origen: 'https://otra.ngrok-free.app' }))
  assert.throws(() => readSettings(root), /no coincide/)
}))
test('Una copia sin configuración local no publica por accidente un origen fijo ajeno', () => fixture(root => {
  fs.writeFileSync(path.join(root, 'src/data/publicApiPolicy.json'), JSON.stringify({ proveedor: 'ngrok', origen: 'https://mi-demo.ngrok-free.app' }))
  assert.throws(() => readSettings(root), /no coincide/)
}))
test('La configuración rechaza un archivo local enlazado', { skip: process.platform === 'win32' }, () => fixture(root => {
  fs.writeFileSync(path.join(root, 'fuera.json'), '{}')
  fs.symlinkSync(path.join(root, 'fuera.json'), path.join(root, '.publicacion.local.json'))
  assert.throws(() => readSettings(root), /no válido/)
}))
test('El diagnóstico 429 conserva el error de aprovisionamiento y no inventa un plazo', () => {
  const message = failureMessage('cloudflare', 'quick tunnel provisioning failed with status 429: [10000] Tunnelstore request failed', 1)
  assert.match(message, /HTTP 429/); assert.match(message, /Tunnelstore request failed/)
  assert.match(message, /no indica cuándo/); assert.doesNotMatch(message, /configuración propia|15 minutos/)
})
test('Un error genérico no se atribuye a configuración propia sin evidencia', () => {
  const message = failureMessage('cloudflare', 'network disconnected', 7)
  assert.match(message, /código 7/); assert.match(message, /network disconnected/); assert.doesNotMatch(message, /configuración propia/)
})
test('El diagnóstico elimina patrones de credenciales de las líneas retenidas', () => {
  const safe = redact('authtoken: secreto123 token=oculto456 Authorization: Bearer sesion789 https://admin:clave@example.com')
  for (const secret of ['secreto123', 'oculto456', 'sesion789', 'admin:clave']) assert.ok(!safe.includes(secret))
})
test('Se acepta una URL de Quick Tunnel dividida entre fragmentos de salida', async () => {
  const child = fakeProcess()
  const handle = openTunnel({ proveedor: 'cloudflare' }, { spawnImpl: () => child })
  child.stderr.write('Your tunnel: https://casabla'); child.stderr.write('nca.trycloudflare.com\n')
  assert.equal(await handle.ready, 'https://casablanca.trycloudflare.com')
  child.kill()
})
test('Un cierre 429 se diagnostica después de leer la última línea y no se reintenta', async () => {
  const child = fakeProcess(); let calls = 0
  const handle = openTunnel({ proveedor: 'cloudflare' }, { spawnImpl: () => { calls++; return child } })
  const check = assert.rejects(handle.ready, /HTTP 429/)
  child.emit('exit', 1); child.stderr.write('quick tunnel provisioning failed with status 429: [10000] Tunnelstore request failed\n'); child.emit('close', 1)
  await check; assert.equal(calls, 1)
})
test('La ausencia del ejecutable produce un diagnóstico y limpia el temporizador', async () => {
  const child = fakeProcess(); const handle = openTunnel({ proveedor: 'cloudflare' }, { spawnImpl: () => child })
  const check = assert.rejects(handle.ready, /No se pudo ejecutar cloudflared/)
  child.emit('error', Object.assign(new Error('missing'), { code: 'ENOENT' })); child.emit('close', -2)
  await check
})
test('Un timeout termina el hijo creado por el lanzador', async () => {
  const child = fakeProcess(); const handle = openTunnel({ proveedor: 'cloudflare' }, { spawnImpl: () => child, timeoutMs: 10 })
  await assert.rejects(handle.ready, /no entregó un enlace/); assert.equal(child.exitCode, 1)
})
test('El cierre de un túnel que ya dio URL informa la pérdida de conexión', async () => {
  const child = fakeProcess(); let reported
  const handle = openTunnel({ proveedor: 'cloudflare' }, { spawnImpl: () => child, onUnexpectedExit: error => { reported = error.message } })
  child.stderr.write('https://casablanca.trycloudflare.com\n'); await handle.ready
  child.stderr.write('lost connection\n'); child.kill(); assert.match(reported, /lost connection/)
})
test('ngrok se inicia con argumentos separados, sin shell ni token ni inspección local', async () => {
  const child = fakeProcess(); let args, options
  const settings = normalizeSettings({ proveedor: 'ngrok', origen: 'https://mi-demo.ngrok-free.dev' })
  const handle = openTunnel(settings, { spawnImpl: (exe, a, o) => { assert.equal(exe, 'ngrok'); args = a; options = o; return child } })
  child.emit('spawn'); assert.equal(await handle.ready, settings.origen)
  assert.ok(args.includes('--inspect=false')); assert.ok(args.includes(settings.origen)); assert.ok(!args.join(' ').includes('authtoken')); assert.equal(options.shell, false)
  child.kill()
})
test('El modo externo no crea ni termina procesos de otros lanzadores', async () => {
  const handle = openTunnel({ proveedor: 'externo', origen: 'https://api.example.com' }, { spawnImpl: () => { throw new Error('No debe llamarse') } })
  assert.equal(handle.child, null); assert.equal(await handle.ready, 'https://api.example.com')
})
test('La verificación pública rechaza otra instancia aunque diga conectado', () => {
  assert.equal(expectedHealth({ conectado: true, modo: 'github-pages', publicacion_id: 'otra' }, 'esta'), false)
  assert.equal(expectedHealth({ conectado: true, modo: 'github-pages' }, 'esta'), false)
  assert.equal(expectedHealth({ conectado: true, modo: 'github-pages', publicacion_id: 'esta' }, 'esta'), true)
})
