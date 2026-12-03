import test from 'node:test'
import assert from 'node:assert/strict'
import { createRequire } from 'node:module'
import fs from 'node:fs'
import { distanceMetres,nearbyServices } from '../src/services/nearby.js'
import { newVisit } from '../src/data/visitForm.js'
import { normalizeCatalog } from '../src/services/catalogModel.js'
const require=createRequire(import.meta.url)
const {validateExperience}=require('../backend/experiencias.cjs')
const {validarRegistro}=require('../backend/registro.cjs')
const {mensajeContenido}=require('../backend/errores-contenido.cjs')
const extras=JSON.parse(fs.readFileSync(new URL('../bd/experiencias_iniciales.json',import.meta.url)))
const sample=kind=>{const x=structuredClone(extras[kind][0]);delete x.id;delete x.atractivo_id;return x}
const user={email:'prueba@example.invalid',password:'12345678',nombre:'Prueba',edad:25,nacionalidad_codigo:'CL',genero_codigo:'prefiero_no_responder'}
for(const edad of [18,25,90])test(`Registro admite edad ${edad}`,()=>assert.equal(validarRegistro({...user,edad}).edad,edad))
for(const edad of [null,0,17,91,120,18.5,'18',NaN])test(`Registro rechaza edad ${String(edad)} sin sustituirla`,()=>assert.throws(()=>validarRegistro({...user,edad}),/18 y 90/))
test('El formulario no inventa una edad ni transforma 17 en 18',()=>{const ui=fs.readFileSync(new URL('../src/pages/Register.jsx',import.meta.url),'utf8');assert.match(ui,/edad: ''/);assert.match(ui,/min="18" max="90"/);assert.doesNotMatch(ui,/Math\.(max|min)\([^)]*edad/)})
for(const kind of ['visitas','servicios','eventos'])test(`Datos iniciales ${kind} cumplen validación de API`,()=>{for(const x of extras[kind]){const b=structuredClone(x);delete b.id;delete b.atractivo_id;assert.doesNotThrow(()=>validateExperience(kind,b))}})
for(const value of [null,[],{},'texto',33])test(`Una información de visita incorrecta se rechaza (${JSON.stringify(value)})`,()=>assert.throws(()=>validateExperience('visitas',value)))
for(const [label,change] of [
 ['fecha inexistente',{desde:'2026-02-30'}],['fecha final anterior',{hasta:'2026-01-01'}],['fecha como SQL',{desde:"2026-12-11';DROP TABLE usuario;--"}],['fuente JavaScript',{fuente:'javascript:alert(1)'}],['fuente con credenciales',{fuente:'https://nombre:clave@example.invalid'}],['idioma añadido',{textos:{fr:{nombre:'A',descripcion:'B'}}}],['estado desconocido',{estado:'aceptado'}],['latitud incompleta',{latitud:12,longitud:null}],['longitud fuera de rango',{longitud:181}],['coordenadas como texto',{latitud:'-33'}],['elevación de rol',{administrador:true}],['fecha nula',{desde:null}],
])test(`Eventos rechazan ${label}`,()=>assert.throws(()=>validateExperience('eventos',{...sample('eventos'),...change}),{code:'EXPERIENCE_VALIDATION'}))
test('Un texto con SQL o HTML conserva su valor literal',()=>{const x=sample('eventos');x.textos.es.nombre="<script>alert(1)</script>';DROP TABLE usuario;--";assert.equal(validateExperience('eventos',x).textos.es.nombre,x.textos.es.nombre)})
test('Aviso temporal requiere ambos idiomas e inicio',()=>{const x=newVisit();x.aviso.es.texto='Cerrado';assert.throws(()=>validateExperience('visitas',x),{code:'EXPERIENCE_VALIDATION'})})
test('Aviso rechaza fin anterior al inicio',()=>{const x=newVisit();x.cierre_desde='2026-12-02T10:00:00Z';x.cierre_hasta='2026-12-01T10:00:00Z';assert.throws(()=>validateExperience('visitas',x),{code:'EXPERIENCE_VALIDATION'})})
test('Las referencias de audio no admiten lectura de archivos locales',()=>{const x=newVisit();x.textos.es.audio_url='file:///backend/.env';assert.throws(()=>validateExperience('visitas',x),{code:'EXPERIENCE_VALIDATION'})})
test('Servicio visible sin ubicación es rechazado; oculto sin GPS es válido',()=>{const x=sample('servicios');x.latitud=null;x.longitud=null;assert.throws(()=>validateExperience('servicios',x),{code:'EXPERIENCE_VALIDATION'});x.activo=false;assert.equal(validateExperience('servicios',x).latitud,null)})
test('Servicios cercanos se filtran por distancia, tipo y visibilidad',()=>{const p={latitude:-33.3205,longitude:-71.4101};const items=[{id:'1',activo:true,tipo:'bano',latitud:-33.3206,longitud:-71.4102},{id:'2',activo:false,tipo:'bano',latitud:p.latitude,longitud:p.longitude},{id:'3',activo:true,tipo:'gastronomia',latitud:-33.31749,longitud:-71.43498}];assert.equal(distanceMetres(p,p),0);assert.equal(distanceMetres(null,p),Infinity);assert.deepEqual(nearbyServices(items,p,1200,'bano').map(s=>s.id),['1'])})
test('Los errores de publicación informan la regla concreta sin exponer SQL',()=>{assert.match(mensajeContenido({code:'23514',message:'La ruta requiere una duración mayor que cero'}),/duración/);assert.match(mensajeContenido({code:'23514',message:'Cada parada requiere una imagen para publicar'}),/imagen/);assert.equal(mensajeContenido({code:'XX000',message:'SELECT password_hash FROM usuario'}),null)})
test('Un catálogo nuevo conserva metadatos de precisión sin convertir el dibujo en GPS',()=>{const seed=JSON.parse(fs.readFileSync(new URL('../bd/catalogo_inicial.json',import.meta.url)));const r=seed.rutas[1];const payload={vista_previa:false,atractivos:[],categorias:[],rutas:[{ruta_id:r.id,nombre:r.nombre,descripcion:r.descripcion,duracion_estimada_minutos:120,paradas:r.paradas.map(s=>({parada_id:s.id,ruta_id:r.id,orden:s.order,nombre:s.name,descripcion:s.description,latitud:s.latitud,longitud:s.longitud}))}],experiencias:{ubicaciones:r.paradas.map(s=>({parada_id:s.id,precision:s.ubicacion_precision,referencia:s.ubicacion_referencia})),visitas:[],servicios:[],eventos:[]}};const result=normalizeCatalog(payload).routes[0];assert.equal(result.stops.filter(s=>s.coordinates.accuracy==='approximate').length,5);assert.equal(result.illustrated,true);assert.equal(result.stops.length,12)})

for (const [label,change] of [['fuente nula',{fuentes:[null]}],['fuente como texto',{fuentes:['https://ejemplo.invalid']}],['tema nulo',{guia:[null]}],['guía con campo extraño',{guia:[{id:'1',administrador:true,textos:{}}]}]]) test(`La visita rechaza ${label} con un error de validación`,()=>assert.throws(()=>validateExperience('visitas',{...newVisit(),...change}),{code:'EXPERIENCE_VALIDATION'}))
test('Una asociación UUID enviada como arreglo no se convierte a texto',()=>assert.throws(()=>validateExperience('eventos',{...sample('eventos'),atractivo_id:['a1111111-1111-4111-8111-111111111111']}),{code:'EXPERIENCE_VALIDATION'}))

// RESULTADO 30/11/2026: validación unitaria incluida en las 118 pruebas correctas; 0 fallos.
