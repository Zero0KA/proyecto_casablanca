import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import { spawn } from 'node:child_process'
import { createRequire } from 'node:module'
const require = createRequire(import.meta.url)
const { configurePublication } = require('../configurar-publicacion.cjs')
const sourceRoot = path.resolve(import.meta.dirname, '..')

async function publicationCase(mode) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'casablanca-flujo-'))
  const bin = path.join(root, 'tools'); fs.mkdirSync(bin)
  for (const name of ['compartir-demo.cjs', 'configurar-publicacion.cjs', 'backend/publicacion-lock.cjs', 'backend/publicacion-tunel.cjs', 'src/data/publicApiPolicy.json']) {
    const target = path.join(root, name); fs.mkdirSync(path.dirname(target), { recursive: true }); fs.copyFileSync(path.join(sourceRoot, name), target)
  }
  // Cada escenario usa su propia política; no hereda el dominio real configurado en el proyecto.
  fs.writeFileSync(path.join(root, 'src/data/publicApiPolicy.json'), JSON.stringify({ proveedor: null, origen: null }))
  fs.writeFileSync(path.join(root, 'package.json'), JSON.stringify({ name: 'proyecto_casablanca' }))
  fs.writeFileSync(path.join(root, 'backend/.env'), 'FIXTURE_ONLY=sin_credenciales\n')
  fs.mkdirSync(path.join(root, 'backend/node_modules/pg'), { recursive: true })
  fs.mkdirSync(path.join(root, 'public')); fs.writeFileSync(path.join(root, 'public/demo-api.json'), '{"activo":false}\n')
  const record = path.join(root, 'commands.jsonl')
  function executable(name, body) {
    const target = path.join(bin, name)
    fs.writeFileSync(target, '#!' + process.execPath + '\n' + body); fs.chmodSync(target, 0o700)
  }
  const logging = `const fs=require('fs');fs.appendFileSync(${JSON.stringify(record)},JSON.stringify({exe:require('path').basename(process.argv[1]),args:process.argv.slice(2)})+'\\n');`
  executable('git', logging + `const a=process.argv.slice(2);if(a[0]==='branch')console.log('main');else if(a[0]==='remote')console.log('https://github.com/Zero0KA/proyecto_casablanca.git');else if(a[0]==='rev-parse')console.log('a'.repeat(40));else if(a[0]==='diff')console.log('public/demo-api.json');`)
  executable('gh', logging)
  executable('cloudflared', logging + `if(process.argv.includes('--version'))console.log('cloudflared fixture');else{console.error('quick tunnel provisioning failed with status 429: [10000] Tunnelstore request failed');process.exitCode=1;}`)
  executable('ngrok', logging + `if(process.argv.includes('--version'))console.log('ngrok fixture');else{console.log(JSON.stringify({msg:'started tunnel',url:'https://mi-demo.ngrok-free.dev'}));setInterval(()=>{},1000);}`)
  fs.writeFileSync(path.join(root, 'backend/server.cjs'), `const fs=require('fs'),http=require('http');fs.writeFileSync('../instance.txt',process.env.CASABLANCA_PUBLICACION_ID);const s=http.createServer((req,res)=>{res.setHeader('Content-Type','application/json');res.end(JSON.stringify({conectado:true,modo:'github-pages',publicacion_id:process.env.CASABLANCA_PUBLICACION_ID}))});s.listen(3001,'127.0.0.1',()=>console.log('API fixture lista'));process.on('SIGTERM',()=>{s.close(()=>process.exit(0));});`)
  if (mode !== '429') configurePublication(root, { proveedor: 'ngrok', origen: 'https://mi-demo.ngrok-free.dev' })
  const preload = path.join(root, 'preload.cjs')
  fs.writeFileSync(preload, `const fs=require('fs');const originalFetch=global.fetch;const originalTimer=global.setTimeout;global.setTimeout=(fn,ms,...args)=>originalTimer(fn,ms===1000||ms===5000?20:ms,...args);global.fetch=async(url,opts)=>{if(String(url).startsWith('http://127.0.0.1:3001'))return originalFetch(url,opts);if(String(url).startsWith('https://mi-demo.ngrok-free.dev/'))return Response.json({conectado:true,modo:'github-pages',publicacion_id:${mode === 'nonce_incorrecto' ? "'otra-instancia'" : "fs.readFileSync('instance.txt','utf8')"}},{headers:{'Access-Control-Allow-Origin':'https://zero0ka.github.io'}});if(String(url).startsWith('https://zero0ka.github.io/'))return Response.json(JSON.parse(fs.readFileSync('public/demo-api.json','utf8')));throw Error('Red externa no permitida en la prueba');};`)
  let child
  try {
    const result = await new Promise((resolve, reject) => {
      let output = '', stopped = false
      child = spawn(process.execPath, ['--require', preload, 'compartir-demo.cjs'], { cwd: root, env: { ...process.env, PATH: bin + path.delimiter + process.env.PATH }, stdio: ['ignore', 'pipe', 'pipe'] })
      const timeout = setTimeout(() => { child.kill('SIGTERM'); reject(new Error('El flujo simulado no terminó:\n' + output)) }, 12000)
      function read(chunk) {
        output += chunk.toString()
        if (output.includes('LISTO:') && !stopped) { stopped = true; child.kill('SIGINT') }
      }
      child.stdout.on('data', read); child.stderr.on('data', read)
      child.once('error', error => { clearTimeout(timeout); reject(error) })
      child.once('close', code => { clearTimeout(timeout); resolve({ code, output }) })
    })
    const commands = fs.readFileSync(record, 'utf8').trim().split('\n').map(line => JSON.parse(line))
    const writes = commands.filter(c => c.exe === 'git' && ['add', 'commit', 'push'].includes(c.args[0]))
    assert.equal(fs.existsSync(path.join(root, '.demo-publica.lock')), false)
    assert.equal(fs.readFileSync(path.join(root, 'backend/.env'), 'utf8'), 'FIXTURE_ONLY=sin_credenciales\n')
    if (mode === '429') {
      assert.equal(result.code, 1); assert.match(result.output, /HTTP 429/); assert.match(result.output, /Tunnelstore request failed/)
      assert.equal(writes.length, 0); assert.equal(commands.filter(c => c.exe === 'cloudflared' && c.args[0] === 'tunnel').length, 1)
      assert.equal(fs.readFileSync(path.join(root, 'public/demo-api.json'), 'utf8'), '{"activo":false}\n')
    } else if (mode === 'nonce_incorrecto') {
      assert.equal(result.code, 1); assert.match(result.output, /no llegó a la API de esta ejecución/)
      assert.equal(writes.length, 0); assert.equal(fs.readFileSync(path.join(root, 'public/demo-api.json'), 'utf8'), '{"activo":false}\n')
    } else {
      assert.equal(result.code, 0); assert.match(result.output, /LISTO: https:\/\/zero0ka.github.io/)
      assert.deepEqual(writes.map(c => c.args[0]), ['add', 'commit', 'push'])
      const config = JSON.parse(fs.readFileSync(path.join(root, 'public/demo-api.json'), 'utf8'))
      assert.equal(config.api_url, 'https://mi-demo.ngrok-free.dev/api')
      assert.equal(config.publicacion_id, fs.readFileSync(path.join(root, 'instance.txt'), 'utf8'))
      assert.ok(!commands.some(c => c.exe === 'cloudflared'))
    }
  } finally {
    if (child && child.exitCode === null) child.kill('SIGTERM')
    fs.rmSync(root, { recursive: true, force: true })
  }
}

// Los ejecutables simulados usan shebang de Unix; la aceptación de los CMD en Windows se realiza en el equipo de destino.
test('Flujo simulado: 429 no modifica la conexión pública ni ejecuta commit/push', { skip: process.platform === 'win32' }, () => publicationCase('429'))
test('Flujo simulado: ngrok verifica la instancia, prepara solo el enlace y limpia al salir', { skip: process.platform === 'win32' }, () => publicationCase('ngrok'))
test('Flujo simulado: un túnel dirigido a otra instancia no se publica', { skip: process.platform === 'win32' }, () => publicationCase('nonce_incorrecto'))
