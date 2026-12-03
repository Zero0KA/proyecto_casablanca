'use strict';
const express = require('express');
const { exigirCookie } = require('./sesiones.cjs');
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const types = new Set(['visitas', 'servicios', 'eventos']);
function invalid(message) { const e = new Error(message); e.code = 'EXPERIENCE_VALIDATION'; throw e; }
function url(value, required = false) {
  if (!value && !required) return '';
  try { const u = new URL(value); if (u.protocol === 'https:' && !u.username && !u.password && value.length <= 2048) return value; } catch { /* Validación del campo. */ }
  invalid('La referencia debe ser una dirección HTTPS válida.');
}
function texts(value, fields, required = []) {
  if (!value || typeof value !== 'object' || Array.isArray(value) || Object.keys(value).some(k => !['es','en'].includes(k))) invalid('Los textos deben utilizar español o inglés.');
  const result = {};
  for (const lang of ['es','en']) {
    const row = value[lang] || {};
    if (typeof row !== 'object' || Array.isArray(row) || Object.keys(row).some(k => !fields.includes(k))) invalid('Hay campos de texto no admitidos.');
    result[lang] = {};
    for (const key of fields) {
      const t = row[key] ?? '';
      if (typeof t !== 'string' || Array.from(t).length > 12000 || t.includes('\0') || (required.includes(key) && !t.trim())) invalid(`Falta completar ${key} (${lang}) o supera la longitud permitida.`);
      result[lang][key] = key === 'audio_url' ? url(t.trim()) : t.trim();
    }
  }
  return result;
}
function validateExperience(type, body) {
  const fields = type === 'visitas' ? ['tema','direccion','web_url','textos','guia','fuentes','aviso','cierre_desde','cierre_hasta','tipo_aviso'] : type === 'servicios' ? ['tipo','activo','textos','direccion','web_url','latitud','longitud','fuente','atractivo_id'] : ['estado','textos','desde','hasta','horario','lugar','web_url','latitud','longitud','fuente','atractivo_id'];
  if (!types.has(type) || !body || typeof body !== 'object' || Array.isArray(body) || Object.keys(body).some(k => !fields.includes(k))) invalid('El formulario contiene campos no admitidos.');
  const b = { ...body };
  b.textos = texts(b.textos, type === 'visitas' ? ['historia','visita','horario','narracion','audio_url'] : ['nombre','descripcion'], type === 'visitas' ? [] : ['nombre','descripcion']);
  b.web_url = url(b.web_url || '');
  for (const k of ['direccion','horario','lugar']) if (fields.includes(k)) { if (b[k] != null && (typeof b[k] !== 'string' || b[k].length > 1000)) invalid(`El campo ${k} no es válido.`); b[k] = b[k]?.trim() || ''; }
  if (type === 'visitas') {
    if (!['general','museo','enoturismo','patrimonio','naturaleza'].includes(b.tema)) invalid('El tema de la ficha no es válido.');
    b.aviso = texts(b.aviso || {}, ['texto']);
    b.tipo_aviso = b.tipo_aviso || 'informacion';
    if (!['informacion','cierre_temporal','horario_especial'].includes(b.tipo_aviso)) invalid('El tipo de aviso no es válido.');
    for (const k of ['cierre_desde','cierre_hasta']) { if (b[k] && (typeof b[k] !== 'string' || !Number.isFinite(Date.parse(b[k])))) invalid('Las fechas del aviso no son válidas.'); b[k] = b[k] || null; }
    if ((b.aviso.es.texto || b.aviso.en.texto) && (!b.aviso.es.texto || !b.aviso.en.texto || !b.cierre_desde)) invalid('El aviso requiere texto en ambos idiomas y fecha de inicio.');
    if (b.cierre_hasta && (!b.cierre_desde || Date.parse(b.cierre_hasta) <= Date.parse(b.cierre_desde))) invalid('El fin del aviso debe ser posterior al inicio.');
    if (!Array.isArray(b.guia || []) || (b.guia || []).length > 30) invalid('La guía admite hasta 30 secciones.');
    b.guia = (b.guia || []).map((s,i) => { if (!s || typeof s !== 'object' || Array.isArray(s) || Object.keys(s).some(k=>!['id','textos'].includes(k))) invalid('Cada tema de la guía requiere textos válidos.'); return { id:String(i + 1),textos:texts(s.textos,['titulo','texto'],['titulo','texto']) }; });
    if (!Array.isArray(b.fuentes || []) || (b.fuentes || []).length > 20) invalid('Las fuentes no son válidas.');
    b.fuentes = (b.fuentes || []).map(f => { if (!f || typeof f !== 'object' || Array.isArray(f) || Object.keys(f).some(k=>!['titulo','url'].includes(k)) || typeof f.titulo !== 'string' || !f.titulo.trim() || f.titulo.length > 200) invalid('Cada fuente requiere un título.'); return { titulo:f.titulo.trim(),url:url(f.url,true) }; });
  } else {
    b.fuente = url(b.fuente,true);
    if (b.atractivo_id && (typeof b.atractivo_id !== 'string' || !UUID.test(b.atractivo_id))) invalid('El atractivo asociado no es válido.');
    b.atractivo_id = b.atractivo_id || null;
    if (b.latitud == null && b.longitud == null) { b.latitud = null; b.longitud = null; }
    else if (!Number.isFinite(b.latitud) || !Number.isFinite(b.longitud) || Math.abs(b.latitud) > 90 || Math.abs(b.longitud) > 180) invalid('La latitud y la longitud deben indicarse juntas y dentro de sus rangos.');
    if (type === 'servicios') {
      if (!['informacion','bano','gastronomia','alojamiento','naturaleza','compras'].includes(b.tipo) || typeof b.activo !== 'boolean') invalid('El tipo o la visibilidad del servicio no es válido.');
      if (b.activo && b.latitud == null) invalid('El servicio requiere una ubicación para aparecer en el mapa.');
    } else {
      if (!['borrador','publicado','archivado'].includes(b.estado)) invalid('El estado del evento no es válido.');
      for (const k of ['desde','hasta']) if (typeof b[k] !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(b[k]) || !Number.isFinite(Date.parse(b[k])) || new Date(b[k]).toISOString().slice(0,10) !== b[k]) invalid('Las fechas del evento no son válidas.');
      if (b.hasta < b.desde) invalid('El fin del evento debe ser igual o posterior al inicio.');
      if (!b.lugar) invalid('El evento requiere un lugar.');
    }
  }
  return b;
}
function failure(res,e) {
  console.error('Experiencias:',e.code || 'sin código');
  const status = e.code === '42501' ? 403 : e.code === 'P0002' ? 404 : ['EXPERIENCE_VALIDATION','22023','23514','22007','22008','22P02'].includes(e.code) ? 400 : ['23503','23505'].includes(e.code) ? 409 : 503;
  return res.status(status).json({mensaje:e.code === 'EXPERIENCE_VALIDATION' ? e.message : status === 403 ? 'Se requiere una sesión administrativa válida.' : status === 404 ? 'El registro ya no existe.' : status === 400 ? 'Los campos no cumplen las reglas de la información de visita. Se requieren fechas, textos y referencias válidas.' : status === 409 ? 'La asociación indicada ya no existe o tiene un conflicto.' : 'No se pudo cargar o guardar la información de visita.'});
}
function crearRouterExperiencias(pool) {
  const router = express.Router();
  router.get('/experiencias',async(_req,res) => { try { return res.json((await pool.query('SELECT public.leer_experiencias(NULL::text) AS datos')).rows[0].datos); } catch(e) { return failure(res,e); } });
  router.get('/admin/experiencias',exigirCookie,async(req,res) => { try { return res.json((await pool.query('SELECT public.leer_experiencias($1::text) AS datos',[req.tokenSesion])).rows[0].datos); } catch(e) { return failure(res,e); } });
  router.put('/admin/experiencias/:tipo/:id',exigirCookie,async(req,res) => {
    try {
      if (!UUID.test(req.params.id)) invalid('El identificador no es válido.');
      const body = validateExperience(req.params.tipo,req.body);
      const result = await pool.query('SELECT public.admin_guardar_experiencia($1::text,$2::text,$3::uuid,$4::jsonb) AS id',[req.tokenSesion,req.params.tipo,req.params.id,JSON.stringify(body)]);
      return res.json({id:result.rows[0].id,guardado:true});
    } catch(e) { return failure(res,e); }
  });
  router.delete('/admin/experiencias/:tipo/:id',exigirCookie,async(req,res) => {
    try {
      if (!UUID.test(req.params.id) || !['servicios','eventos'].includes(req.params.tipo)) invalid('El identificador o el tipo no es válido.');
      await pool.query('SELECT public.admin_eliminar_experiencia($1::text,$2::text,$3::uuid)',[req.tokenSesion,req.params.tipo,req.params.id]);
      return res.json({eliminado:true});
    } catch(e) { return failure(res,e); }
  });
  return router;
}
module.exports = { crearRouterExperiencias, validateExperience };
