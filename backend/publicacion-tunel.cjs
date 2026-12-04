'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { spawn } = require('node:child_process');

const SETTINGS = '.publicacion.local.json';
const POLICY = 'src/data/publicApiPolicy.json';
const QUICK_HOST = /^[a-z0-9-]+\.trycloudflare\.com$/;
const NGROK_HOST = /^[a-z0-9-]+\.ngrok-free\.(?:app|dev)$/;

function normalizeSettings(value) {
  if (!value || typeof value !== 'object' || Array.isArray(value) ||
      Object.keys(value).some(key => !['proveedor', 'origen'].includes(key))) {
    throw new Error('La configuración de publicación no es válida. Ejecuta configurar-publicacion.cmd.');
  }
  if (value.proveedor === 'cloudflare') {
    if (value.origen != null) throw new Error('El túnel temporal no utiliza una dirección fija.');
    return { proveedor: 'cloudflare', origen: null };
  }
  if (!['ngrok', 'externo'].includes(value.proveedor) || typeof value.origen !== 'string' ||
      value.origen !== value.origen.trim() || /[\s\\?#]/.test(value.origen)) {
    throw new Error('Se necesita una dirección HTTPS válida para el túnel fijo.');
  }
  let url;
  try { url = new URL(value.origen); } catch { throw new Error('La dirección del túnel no es válida.'); }
  const validHost = /^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$/.test(url.hostname) &&
    !/\.(?:local|internal|localhost|invalid|test)$/.test(url.hostname);
  if (url.protocol !== 'https:' || !validHost || url.port || url.username || url.password || url.pathname !== '/') {
    throw new Error('La dirección debe ser HTTPS, sin ruta, puerto, usuario ni contraseña.');
  }
  if (value.proveedor === 'ngrok' && !NGROK_HOST.test(url.hostname)) {
    throw new Error('ngrok requiere el dominio asignado a la cuenta: https://nombre.ngrok-free.app o .ngrok-free.dev.');
  }
  return { proveedor: value.proveedor, origen: url.origin };
}

function readJson(root, relative) {
  const file = path.join(root, relative);
  const info = fs.lstatSync(file);
  if (!info.isFile() || info.isSymbolicLink() || info.size > 8192) throw new Error('Archivo de publicación no válido.');
  return JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, ''));
}

function readSettings(root) {
  let settings;
  try { settings = normalizeSettings(readJson(root, SETTINGS)); }
  catch (error) {
    if (error.code !== 'ENOENT') throw error;
    settings = normalizeSettings({ proveedor: 'cloudflare' });
  }
  let policy;
  try { policy = readJson(root, POLICY); }
  catch { throw new Error('Falta la política de publicación. Aplica el parche completo.'); }
  const expected = settings.proveedor === 'cloudflare' ? { proveedor: null, origen: null } : settings;
  if (policy.proveedor !== expected.proveedor || policy.origen !== expected.origen) {
    throw new Error('La dirección local no coincide con la autorizada para la web. Ejecuta configurar-publicacion.cmd, guarda los cambios en Git y súbelos antes de publicar.');
  }
  return settings;
}

function redact(value) {
  return String(value)
    .replace(/\x1b\[[0-?]*[ -/]*[@-~]/g, '')
    .replace(/((?:authtoken|access_token|api_key|password|contrase[nñ]a|authorization|(?:--)?token)["']?\s*(?:[:=]\s*|\s+)["']?)(?:Bearer\s+)?[^\s"',;]+/gi, '$1[OCULTO]')
    .replace(/Bearer\s+[^\s"']+/gi, 'Bearer [OCULTO]')
    .replace(/https?:\/\/[^\s/@]+:[^\s/@]+@/gi, 'https://[OCULTO]@')
    .replace(/\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b/g, '[TOKEN OCULTO]')
    .replace(/[\x00-\x08\x0b-\x1f\x7f]/g, '');
}

function failureMessage(provider, output, code, signal) {
  const detail = redact(output).trim().split(/\r?\n/).filter(Boolean).slice(-12).join('\n');
  let message;
  if (provider === 'cloudflare' && /(?:status|HTTP)\s*[:=]?\s*429\b/i.test(output)) {
    message = 'Cloudflare rechazó la creación del túnel temporal (HTTP 429). El servicio está limitando esta solicitud; el registro no indica cuándo se retirará el límite. Reiniciar el PC no garantiza que cambie. Puede configurarse otro proveedor con configurar-publicacion.cmd.';
  } else if (provider === 'cloudflare' && /\b(?:config\.ya?ml|configuration file)\b/i.test(output) && /(?:error|failed|unsupported|invalid)/i.test(output)) {
    message = 'cloudflared informó un problema con su configuración. El detalle aparece debajo; no se modificó esa configuración.';
  } else if (provider === 'ngrok' && /(?:ERR_NGROK_4018|authentication failed|authtoken|verified account)/i.test(output)) {
    message = 'ngrok no pudo autenticar la cuenta. Completa una vez la configuración oficial del agente con el authtoken de la cuenta; ese token no se escribe en el proyecto ni se comparte.';
  } else {
    message = `${provider === 'ngrok' ? 'ngrok' : 'Cloudflare'} se cerró${code == null ? '' : ` con código ${code}`}${signal ? ` (${signal})` : ''}. Revisa el detalle del proveedor.`;
  }
  return detail ? `${message}\n\nDetalle del proveedor:\n${detail}` : `${message}\nEl proceso no entregó detalles adicionales.`;
}

function openTunnel(settings, { cwd, spawnImpl = spawn, timeoutMs = 90000, onUnexpectedExit = () => {} } = {}) {
  if (settings.proveedor === 'externo') return { child: null, ready: Promise.resolve(settings.origen) };
  const quick = settings.proveedor === 'cloudflare';
  const executable = quick ? 'cloudflared' : 'ngrok';
  const args = quick
    ? ['tunnel', '--url', 'http://127.0.0.1:3001']
    : ['http', 'http://127.0.0.1:3001', '--url', settings.origen, '--inspect=false', '--log=stdout', '--log-format=json'];
  let child;
  const ready = new Promise((resolve, reject) => {
    let settled = false, resolved = false, buffer = '', timer;
    function fail(error) {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      reject(error);
    }
    function succeed(origin) {
      if (settled) return;
      settled = resolved = true;
      clearTimeout(timer);
      resolve(origin);
    }
    try {
      child = spawnImpl(executable, args, { cwd, stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true, shell: false });
    } catch (error) {
      fail(new Error(`No se pudo iniciar ${executable}. Comprueba su instalación.`, { cause: error }));
      return;
    }
    timer = setTimeout(() => {
      fail(new Error(`El proveedor no entregó un enlace en ${Math.round(timeoutMs / 1000)} segundos.\n${redact(buffer).trim()}`));
      if (child.exitCode === null) child.kill();
    }, timeoutMs);
    function read(chunk) {
      buffer = (buffer + chunk.toString()).slice(-16000);
      if (!quick) return;
      const match = buffer.match(/https:\/\/([a-z0-9-]+\.trycloudflare\.com)(?=[\s/"'<>]|$)/);
      if (match && QUICK_HOST.test(match[1])) succeed('https://' + match[1]);
    }
    child.stdout.on('data', read);
    child.stderr.on('data', read);
    // La URL de ngrok ya está autorizada; la comprobación HTTPS posterior verifica la API de esta ejecución.
    if (!quick) child.once('spawn', () => succeed(settings.origen));
    child.once('error', error => {
      const message = `No se pudo ejecutar ${executable}. Comprueba ${executable} --version${quick ? '.' : ' y configura el agente con la cuenta elegida.'}`;
      if (resolved) onUnexpectedExit(new Error(message, { cause: error }));
      else fail(new Error(message, { cause: error }));
    });
    // close se recibe después de drenar stdout/stderr; así no se pierde la última línea de error.
    child.once('close', (code, signal) => {
      clearTimeout(timer);
      const error = new Error(failureMessage(settings.proveedor, buffer, code, signal));
      if (resolved) onUnexpectedExit(error);
      else fail(error);
    });
  });
  return { child, ready };
}

function expectedHealth(data, publicationId) {
  return Boolean(data && data.conectado === true && data.modo === 'github-pages' && data.publicacion_id === publicationId);
}

module.exports = { SETTINGS, POLICY, normalizeSettings, readSettings, redact, failureMessage, openTunnel, expectedHealth };
