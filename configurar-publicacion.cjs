'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { randomUUID } = require('node:crypto');
const { createInterface } = require('node:readline/promises');
const { SETTINGS, POLICY, normalizeSettings } = require('./backend/publicacion-tunel.cjs');

function configurePublication(root, input) {
  root = fs.realpathSync(root);
  const settings = normalizeSettings(input);
  const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
  if (pkg.name !== 'proyecto_casablanca') throw new Error('La carpeta no corresponde al proyecto Casablanca.');
  for (const name of ['src', 'src/data', 'backend']) {
    const info = fs.lstatSync(path.join(root, name));
    if (!info.isDirectory() || info.isSymbolicLink()) throw new Error('La estructura del proyecto no es válida.');
  }
  const policy = settings.proveedor === 'cloudflare' ? { proveedor: null, origen: null } : settings;
  const writes = [
    [SETTINGS, JSON.stringify(settings, null, 2) + '\n'],
    [POLICY, JSON.stringify(policy, null, 2) + '\n'],
  ];
  const old = writes.map(([name]) => {
    const file = path.join(root, name);
    try {
      const info = fs.lstatSync(file);
      if (!info.isFile() || info.isSymbolicLink()) throw new Error('Archivo de configuración no válido.');
      return fs.readFileSync(file);
    } catch (error) { if (error.code === 'ENOENT') return null; throw error; }
  });
  const backupRoot = path.join(root, '.respaldo-publicacion');
  if (fs.existsSync(backupRoot) && (fs.lstatSync(backupRoot).isSymbolicLink() || !fs.lstatSync(backupRoot).isDirectory())) {
    throw new Error('La ubicación del respaldo no es válida.');
  }
  const backup = path.join(backupRoot, new Date().toISOString().replace(/[:.]/g, '-') + '-' + randomUUID());
  fs.mkdirSync(backup, { recursive: true });
  const changes = [];
  try {
    for (let i = 0; i < writes.length; i++) {
      const [name, content] = writes[i];
      if (old[i] && old[i].equals(Buffer.from(content))) continue;
      if (old[i]) { const saved = path.join(backup, name); fs.mkdirSync(path.dirname(saved), { recursive: true }); fs.writeFileSync(saved, old[i], { flag: 'wx' }); }
      const file = path.join(root, name), temp = file + '.tmp-' + randomUUID();
      try { fs.writeFileSync(temp, content, { flag: 'wx', mode: 0o600 }); fs.renameSync(temp, file); }
      finally { fs.rmSync(temp, { force: true }); }
      changes.push(i);
    }
  } catch (error) {
    for (const i of changes.reverse()) {
      const file = path.join(root, writes[i][0]);
      if (old[i]) fs.writeFileSync(file, old[i]); else fs.rmSync(file, { force: true });
    }
    throw error;
  }
  return { settings, backup, changed: changes.length };
}

async function main() {
  const ui = createInterface({ input: process.stdin, output: process.stdout });
  try {
    console.log('\nCASABLANCA - CONEXIÓN PÚBLICA');
    console.log('1. Cloudflare temporal (opción anterior; depende de que Quick Tunnels acepte la solicitud).');
    console.log('2. ngrok con la dirección fija asignada a una cuenta.');
    console.log('3. Túnel propio de Cloudflare ya configurado y abierto aparte.');
    console.log('0. Salir sin cambios.');
    let choice;
    while (!['0', '1', '2', '3'].includes(choice)) {
      choice = (await ui.question('Elige 0, 1, 2 o 3: ')).trim();
      if (!['0', '1', '2', '3'].includes(choice)) console.log('Opción no válida. Solo se aceptan los números del menú.');
    }
    if (choice === '0') return;
    const proveedor = choice === '1' ? 'cloudflare' : choice === '2' ? 'ngrok' : 'externo';
    let settings;
    while (!settings) {
      const origen = proveedor === 'cloudflare' ? null : (await ui.question('Dirección HTTPS del túnel, sin /api (Enter cancela): ')).trim();
      if (proveedor !== 'cloudflare' && !origen) { console.log('Operación cancelada.'); return; }
      try { settings = normalizeSettings({ proveedor, origen }); }
      catch (error) { console.log(error.message); }
    }
    const result = configurePublication(__dirname, settings);
    console.log('\nConfiguración guardada. No se inició ni publicó el servicio.');
    console.log('Respaldo: ' + result.backup);
    if (proveedor === 'ngrok') console.log('Requisito: ngrok instalado y autenticado con la cuenta a la que pertenece esa dirección. Consulta docs/PUBLICACION_TUNELES.md.');
    if (proveedor === 'externo') console.log('El túnel debe iniciarse aparte y dirigir a http://127.0.0.1:3001. El lanzador no lo detiene al salir.');
    console.log('\nGuarda los cambios del proyecto en Git y súbelos a main antes de iniciar-publicacion.cmd.');
    console.log('La configuración local no contiene tokens y se excluye de Git; la dirección autorizada para la web sí se versiona.');
  } finally { ui.close(); }
}

if (require.main === module) main().catch(error => { console.error(error.message); process.exitCode = 1; });
module.exports = { configurePublication };
