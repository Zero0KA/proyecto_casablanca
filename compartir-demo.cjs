'use strict';
const fs = require('node:fs');
const path = require('node:path');
const net = require('node:net');
const { spawn, spawnSync } = require('node:child_process');
const { randomUUID } = require('node:crypto');
const { acquirePublicLock } = require('./backend/publicacion-lock.cjs');
const { readSettings, openTunnel, expectedHealth } = require('./backend/publicacion-tunel.cjs');

const ROOT = __dirname;
const REPO = 'Zero0KA/proyecto_casablanca';
const PAGES = 'https://zero0ka.github.io/proyecto_casablanca/';
const CONFIG = 'public/demo-api.json';
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
let api, tunel, cerrado = false, terminando = false;
let releasePublicLock;
let publicationId, settings;

function command(exe, args, visible = false) {
  const r = spawnSync(exe, args, { cwd: ROOT, encoding: 'utf8', stdio: visible ? 'inherit' : 'pipe', windowsHide: true });
  if (r.error || r.status !== 0) throw new Error(`${exe} ${args[0] || ''} falló. ${visible ? 'Revisa el mensaje anterior.' : 'Comprueba que esté instalado y autorizado.'}`);
  return (r.stdout || '').trim();
}
function mainBranch() {
  if (command('git', ['branch', '--show-current']) !== 'main') throw new Error('Abre la versión publicada en la rama main. La preparación en demo-tunel debe terminar antes.');
  const remote = command('git', ['remote', 'get-url', 'origin']);
  if (!/^https:\/\/github\.com\/Zero0KA\/proyecto_casablanca(?:\.git)?\/?$/i.test(remote)) throw new Error('origin no corresponde al repositorio Casablanca esperado.');
  if (command('git', ['status', '--porcelain'])) throw new Error('Hay cambios locales sin guardar. Haz el commit de preparación antes de iniciar; no se publicarán archivos adicionales automáticamente.');
}
function freePort() {
  return new Promise((resolve, reject) => {
    const s = net.createServer();
    s.once('error', () => reject(new Error('El puerto 3001 está ocupado. Detén la API anterior con Ctrl+C y repite.')));
    s.listen(3001, '127.0.0.1', () => s.close(resolve));
  });
}
function takeLock() { releasePublicLock = acquirePublicLock(ROOT); }
function stop() {
  if (terminando) return;
  terminando = true;
  cerrado = true;
  for (const child of [tunel, api]) if (child && child.exitCode === null) child.kill();
  if (releasePublicLock) { releasePublicLock(); releasePublicLock = undefined; }
}
async function dbReady() {
  for (let i = 0; i < 30; i++) {
    if (api.exitCode !== null || cerrado) throw new Error('La API se detuvo antes de estar lista.');
    try {
      const r = await fetch('http://127.0.0.1:3001/api/publico/estado', { signal: AbortSignal.timeout(3000) });
      if (r.ok && expectedHealth(await r.json(), publicationId)) return;
    } catch { /* Espera la primera conexión local. */ }
    await sleep(1000);
  }
  throw new Error('No se pudo conectar con PostgreSQL. Comprueba el servicio y backend/.env.');
}
function quickTunnel() {
  const handle = openTunnel(settings, {
    cwd: ROOT,
    onUnexpectedExit(error) {
      if (!terminando) { console.error(error.message); process.exitCode = 1; stop(); }
    },
  });
  tunel = handle.child;
  return handle.ready;
}
async function externalReady(origin) {
  for (let i = 0; i < 30; i++) {
    if (cerrado) throw new Error('Se detuvo el lanzador.');
    try {
      const headers = { Origin: 'https://zero0ka.github.io' };
      if (settings.proveedor === 'ngrok') headers['ngrok-skip-browser-warning'] = '1';
      const r = await fetch(origin + '/api/publico/estado', { headers, redirect: 'error', signal: AbortSignal.timeout(4000) });
      if (r.ok && r.headers.get('access-control-allow-origin') === 'https://zero0ka.github.io' && expectedHealth(await r.json(), publicationId)) return;
    } catch { /* DNS y conexión del túnel pueden tardar. */ }
    await sleep(1000);
  }
  throw new Error('El enlace público no llegó a la API de esta ejecución. Comprueba que el túnel dirige a http://127.0.0.1:3001 y que la dirección configurada es correcta. No se actualizó GitHub.');
}
async function waitPages(config) {
  for (let i = 0; i < 100; i++) {
    if (cerrado) throw new Error('Se detuvo el lanzador.');
    try {
      const r = await fetch(PAGES + 'demo-api.json?verificar=' + Date.now(), { cache: 'no-store', signal: AbortSignal.timeout(5000) });
      if (r.ok) {
        const current = await r.json();
        if (current.publicacion_id === config.publicacion_id && current.api_url === config.api_url) return;
      }
    } catch { /* Espera el despliegue de Pages. */ }
    if (i % 5 === 0) console.log('Esperando que GitHub Pages publique la conexión...');
    await sleep(5000);
  }
  throw new Error('GitHub Pages todavía no publicó el cambio. Revisa Actions; no se considera lista la presentación.');
}
function openBrowser(url) {
  if (process.platform === 'win32') {
    const child = spawn('rundll32.exe', ['url.dll,FileProtocolHandler', url], { detached: true, stdio: 'ignore', windowsHide: true });
    child.on('error', () => console.log('Abre manualmente: ' + url)); child.unref();
  }
}
async function main() {
  settings = readSettings(ROOT);
  if (settings.proveedor !== 'externo') command(settings.proveedor === 'ngrok' ? 'ngrok' : 'cloudflared', ['--version']);
  command('gh', ['auth', 'status']);
  mainBranch();
  command('git', ['fetch', 'origin', 'main']);
  if (command('git', ['rev-parse', 'HEAD']) !== command('git', ['rev-parse', 'origin/main'])) throw new Error('La copia local y GitHub main difieren. Actualiza/revisa antes de iniciar; no se hará una fusión automática.');
  if (!fs.existsSync(path.join(ROOT, 'backend', '.env'))) throw new Error('Falta backend/.env privado. Cópialo una vez desde la versión integrada.');
  if (!fs.existsSync(path.join(ROOT, 'backend', 'node_modules', 'pg'))) throw new Error('Faltan dependencias del backend. Ejecuta npm.cmd ci dentro de backend una vez.');
  takeLock();
  await freePort();
  publicationId = randomUUID();
  console.log('Iniciando API para GitHub Pages...');
  api = spawn(process.execPath, ['server.cjs'], { cwd: path.join(ROOT, 'backend'), env: { ...process.env, CASABLANCA_PUBLICO: 'true', CASABLANCA_PUBLICACION_ID: publicationId, CASABLANCA_TUNEL_PROVEEDOR: settings.proveedor, PORT: '3001' }, stdio: ['ignore', 'inherit', 'inherit'], windowsHide: true });
  api.once('error', () => { console.error('No se pudo iniciar Node para la API.'); process.exitCode = 1; stop(); });
  api.once('exit', () => { if (!terminando) { console.error('La API se cerró. La presentación dejó de estar conectada.'); process.exitCode = 1; stop(); } });
  await dbReady();
  console.log(settings.proveedor === 'cloudflare' ? 'Abriendo túnel temporal de Cloudflare...' : settings.proveedor === 'ngrok' ? 'Abriendo túnel de ngrok con la cuenta configurada...' : 'Comprobando el túnel HTTPS externo ya abierto...');
  const origin = await quickTunnel();
  await externalReady(origin);
  const config = { activo: true, api_url: origin + '/api', publicacion_id: publicationId, actualizado_en: new Date().toISOString() };
  fs.writeFileSync(path.join(ROOT, CONFIG), JSON.stringify(config, null, 2) + '\n');
  command('git', ['add', '--', CONFIG]);
  // Revisa nuevamente que el commit solo contenga la dirección pública.
  if (command('git', ['diff', '--cached', '--name-only']) !== CONFIG) throw new Error('Hay otros archivos preparados. Se detuvo la publicación para no mezclarlos.');
  command('git', ['commit', '-m', 'Actualizar conexión de API para presentación'], true);
  command('git', ['push', 'origin', 'HEAD:main'], true);
  await waitPages(config);
  console.log('\nLISTO: ' + PAGES);
  console.log('Comparte ese enlace habitual. Mantén esta ventana y PostgreSQL activos.');
  console.log(settings.proveedor === 'externo' ? 'Ctrl+C detiene la API. El túnel externo se detiene desde su propia ventana.' : 'Ctrl+C detiene la API y el túnel. No elimina registros ni cambia roles.');
  openBrowser(PAGES);
}
if (require.main === module) {
  process.once('SIGINT', () => { console.log('\nDeteniendo presentación...'); stop(); });
  process.once('SIGTERM', stop);
  process.once('exit', stop);
  main().catch(error => { if (!terminando) { console.error('\n' + error.message); process.exitCode = 1; } stop(); });
}
