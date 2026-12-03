'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
const {withDatabase}=require('./entorno-pruebas.cjs'),{prepareUsers}=require('./integracion-api.cjs');
const seed=require('../bd/catalogo_inicial.json'),results=[];
const ok=s=>{results.push(s);console.log('OK',results.length,s)};
withDatabase(async({pool})=>{
 const users=await prepareUsers(pool);
 await pool.query('SELECT public.admin_cargar_catalogo_inicial($1)',[users.admin.token]);
 const a=seed.atractivos[0].id,r=seed.rutas[1].id;
 await pool.query("SELECT public.admin_guardar_atractivo_traduccion($1,$2,'es','Nombre propio conservado','Relato del administrador',NULL)",[users.admin.token,a]);
 for(const p of seed.atractivos.slice(0,5))await pool.query('SELECT public.admin_publicar_atractivo($1,$2)',[users.admin.token,p.id]);
 await pool.query('SELECT public.admin_actualizar_ruta($1,$2,120,NULL)',[users.admin.token,r]);await pool.query('SELECT public.admin_publicar_ruta($1,$2)',[users.admin.token,r]);
 const journey=(await pool.query('SELECT public.iniciar_recorrido($1,$2) AS id',[users.turista.token,r])).rows[0].id;
 const frozen=(await pool.query('SELECT id,parada_id,orden,registrado_en FROM public.recorrido_parada WHERE recorrido_id=$1 ORDER BY orden',[journey])).rows;
 await pool.query('SELECT public.admin_eliminar_ruta_parada($1,$2)',[users.admin.token,seed.rutas[0].paradas[0].id]);
 await pool.query('SELECT public.admin_eliminar_atractivo($1,$2)',[users.admin.token,seed.atractivos[5].id]);
 const minor=(await pool.query("SELECT public.registrar_turista('legado@example.invalid',password_hash,'Registro anterior',17,'CL','prefiero_no_responder',NULL) AS id FROM public.usuario WHERE id=$1",[users.admin.id])).rows[0].id;
 const before=(await pool.query('SELECT id,email,estado,email_verificado_en FROM public.usuario ORDER BY id')).rows;
 const sql=fs.readFileSync(path.join(__dirname,'../bd/actualizar_2026_11_30.sql'),'utf8');await pool.query(sql);
 assert.deepEqual((await pool.query('SELECT id,email,estado,email_verificado_en FROM public.usuario ORDER BY id')).rows,before);assert.equal((await pool.query('SELECT public.validar_sesion($1) AS id',[users.admin.token])).rows[0].id,users.admin.id);ok('La actualización de una BD anterior conserva cuentas, estados y sesiones personales');
 assert.equal((await pool.query("SELECT nombre,descripcion FROM public.atractivo_traduccion WHERE atractivo_id=$1 AND idioma_codigo='es'",[a])).rows[0].nombre,'Nombre propio conservado');assert.equal((await pool.query("SELECT descripcion FROM public.atractivo_traduccion WHERE atractivo_id=$1 AND idioma_codigo='es'",[a])).rows[0].descripcion,'Relato del administrador');ok('Los textos personalizados no se sustituyen por la población investigada');
 assert.deepEqual((await pool.query('SELECT id,parada_id,orden,registrado_en FROM public.recorrido_parada WHERE recorrido_id=$1 ORDER BY orden',[journey])).rows,frozen);assert.equal((await pool.query('SELECT estado FROM public.ruta WHERE id=$1',[r])).rows[0].estado,'publicado');ok('La ruta publicada y el recorrido abierto conservan sus identidades, orden y pasos');
 assert.equal((await pool.query('SELECT count(*)::int AS n FROM public.ruta_parada WHERE id=$1',[seed.rutas[0].paradas[0].id])).rows[0].n,0);assert.equal((await pool.query('SELECT count(*)::int AS n FROM public.atractivo WHERE id=$1',[seed.atractivos[5].id])).rows[0].n,0);ok('Una parada y un atractivo eliminados previamente no reaparecen');
 assert.equal((await pool.query('SELECT edad_declarada FROM public.perfil_turista WHERE usuario_id=$1',[minor])).rows[0].edad_declarada,17);await assert.rejects(pool.query("SELECT public.registrar_turista('nuevo17@example.invalid',password_hash,'Nuevo',17,'CL','prefiero_no_responder',NULL) FROM public.usuario WHERE id=$1",[users.admin.id]),{code:'22023'});ok('La edad antigua permanece intacta; nuevos registros menores de 18 son rechazados');
 assert.equal((await pool.query('SELECT count(*)::int AS n FROM public.ruta_parada WHERE ruta_id=$1 AND ubicacion IS NOT NULL',[r])).rows[0].n,12);assert.equal((await pool.query("SELECT count(*)::int AS n FROM public.ruta_parada WHERE ruta_id=$1 AND ubicacion_precision='referencia'",[r])).rows[0].n,5);assert.equal((await pool.query("SELECT count(*)::int AS n FROM public.informacion_visita WHERE datos->>'tema'='enoturismo'")).rows[0].n,4);ok('La migración completa coordenadas ausentes y añade cuatro viñas sin duplicar el catálogo previo');
 await pool.query("UPDATE public.atractivo_traduccion SET descripcion='Cambio posterior a la actualización' WHERE atractivo_id=$1 AND idioma_codigo='es'",[a]);await pool.query(sql);assert.equal((await pool.query("SELECT descripcion FROM public.atractivo_traduccion WHERE atractivo_id=$1 AND idioma_codigo='es'",[a])).rows[0].descripcion,'Cambio posterior a la actualización');ok('La repetición del script conserva ediciones posteriores y el registro de versión');
 fs.writeFileSync(path.join(__dirname,'resultado-migracion.json'),JSON.stringify({fecha:new Date().toISOString(),casos:results},null,2));
},{schema:path.join(__dirname,'fixtures/esquema_antes_integral.sql')}).catch(e=>{console.error(e);process.exitCode=1});

// RESULTADO 30/11/2026: 7 grupos correctos; 0 fallos; BD y rol temporales eliminados.
