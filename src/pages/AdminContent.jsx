import { useConfirmation } from '../components/ConfirmationContext.js'
import { useI18n } from "../hooks/useI18n.js"
import { useEffect, useRef, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { apiFetch } from '../components/SessionContext'
import VisitFields from '../components/VisitFields'
import { newVisit,cleanVisit } from '../data/visitForm'
import ContentFields from '../components/ContentFields'
import { contentPayload, newContent } from '../data/contentForm'
import './AdminContent.css'

const labels = { atractivo: ['Atractivos','atractivo','atractivos','atractivo_id'], ruta: ['Rutas','ruta','rutas','ruta_id'], parada: ['Paradas','parada','paradas','parada_id'] }
export default function AdminContent({ kind = 'atractivo' }) {
  const { t, message, language } = useI18n()
  const confirm=useConfirmation()
  const { id: routeId } = useParams()
  const [rows,setRows] = useState([]), [categories,setCategories] = useState([]), [attractions,setAttractions] = useState([])
  const [routeName,setRouteName] = useState(''), [routeState,setRouteState] = useState('')
  const [form,setForm] = useState(null), [editing,setEditing] = useState(null), [query,setQuery] = useState('')
  const [loading,setLoading] = useState(true), [busy,setBusy] = useState(false), [error,setError] = useState(''), [notice,setNotice] = useState(''), [revision,setRevision] = useState(0)
  const formTitle = useRef(null), requestBusy = useRef(false)
  const [title,singular,plural,key] = labels[kind]
  const base = kind === 'parada' ? `/admin/rutas/${routeId}/paradas` : `/admin/${plural}`
  useEffect(() => {
    const controller = new AbortController()
    async function load() {
      try {
        const result = await apiFetch(base,{ signal:controller.signal })
        let extra = null, routes = null
        if (kind === 'parada') [extra,routes] = await Promise.all([apiFetch('/admin/atractivos',{signal:controller.signal}),apiFetch('/admin/rutas',{signal:controller.signal})])
        if (controller.signal.aborted) return
        setRows(result[plural] || []); setCategories(result.categorias || []); setAttractions(extra?.atractivos || [])
        if (routes) { const route = routes.rutas.find(item => item.ruta_id === routeId); setRouteName(route?.traducciones?.[language]?.nombre || route?.nombre || ''); setRouteState(route?.estado || '') }
      } catch (failure) { if (!controller.signal.aborted && failure.name !== 'AbortError') setError(failure.message) }
      finally { if (!controller.signal.aborted) setLoading(false) }
    }
    load(); return () => controller.abort()
  },[base,kind,plural,revision,routeId,language])
  const formOpen = form !== null
  useEffect(() => { if (formOpen) formTitle.current?.focus() },[editing,formOpen])
  function refresh() { setLoading(true); setRevision(value => value + 1) }
  function open(row) { setError(''); setNotice(''); setEditing(row?.[key] || null); setForm(row ? { ...newContent(kind), ...structuredClone(row),visita:row.visita ? cleanVisit(row.visita) : newVisit(),englishExists:Boolean(row.traducciones.en.nombre || row.traducciones.en.descripcion) } : { ...newContent(kind),visita:newVisit(),orden:rows.length + 1 }) }
  async function run(task,message) {
    if (requestBusy.current) return
    requestBusy.current = true; setBusy(true); setError(''); setNotice('')
    try { await task(); setNotice(message); refresh() } catch (failure) { setError(failure.message) }
    finally { requestBusy.current = false; setBusy(false) }
  }
  async function save(event) {
    event.preventDefault()
    await run(async () => { await apiFetch(base + (editing ? `/${editing}` : ''),{ method:editing ? 'PUT' : 'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(contentPayload(form,kind)) }); setForm(null); setEditing(null) },editing ? 'Cambios guardados.' : kind === 'parada' ? 'Parada creada.' : `${singular === 'ruta' ? 'Ruta creada' : 'Atractivo creado'} como borrador de trabajo.`)
  }
  async function state(row,value) { await run(() => apiFetch(`${base}/${row[key]}/estado`,{method:'PATCH',headers:{'Content-Type':'application/json'},body:JSON.stringify({estado:value})}),'Estado actualizado.') }
  async function remove(row) {
    if (!await confirm(t('¿Eliminar definitivamente {name}? Se aplicarán las protecciones de asociaciones e historial.',{name:contentName(row)}))) return
    await run(async () => { await apiFetch(`${base}/${row[key]}`,{method:'DELETE',headers:{'Content-Type':'application/json'},body:'{}'}); if (editing === row[key]) { setForm(null); setEditing(null) } },'Registro eliminado.')
  }
  async function move(index,offset) {
    const ids = rows.map(row => row.parada_id); const next = index + offset
    if (next < 0 || next >= ids.length) return
    ;[ids[index],ids[next]] = [ids[next],ids[index]]
    await run(() => apiFetch(`/admin/rutas/${routeId}/orden`,{method:'PUT',headers:{'Content-Type':'application/json'},body:JSON.stringify({parada_ids:ids})}),'Orden actualizado.')
  }
  async function populate() {
    if (!await confirm(t('¿Agregar el catálogo inicial que falte? Se conservarán las ediciones existentes. Los registros nuevos quedarán en borrador.'))) return
    await run(async () => {
      const result = await apiFetch('/admin/catalogo-inicial',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({confirmacion:true})})
      setForm(null); setEditing(null)
      return result
    },'Catálogo inicial incorporado. Se conservaron los registros existentes.')
  }
  const normalize = value => (value || '').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase()
  const contentName=row=>row.traducciones?.[language]?.nombre || row.nombre || t('Sin nombre')
  const visible=rows.filter(row=>normalize(`${contentName(row)} ${t(row.estado||'')}`).includes(normalize(query.trim())))
  return <section className="page admin-content-panel">
    {kind === 'parada' && <Link className="home-link" to="/admin/rutas">{t("Volver a rutas")}</Link>}
    <header className="page-heading"><p className="page-eyebrow">{t("GESTIÓN DE CONTENIDO")}</p><h1>{kind==='parada'?t('Paradas de {name}',{name:routeName||t('Ruta')}):t(kind==='ruta'?'Administrar rutas':'Administrar atractivos')}</h1><p className="page-intro">{kind === 'parada' ? t("Gestión de los lugares y su orden en el recorrido.") : t(kind==='ruta'?'Gestión de rutas.':'Gestión de atractivos.')}</p>{kind === 'parada' && routeState && <p className="content-route-state">{t("Ruta: ")}<strong>{t(routeState)}</strong></p>}</header>

    <div className="content-admin-toolbar"><label>{t('Buscar')} {t(plural)}<input type="search" value={query} maxLength={200} onChange={event => setQuery(event.target.value)} /></label><div className="content-toolbar-actions"><Link className="btn btn-outline" to={kind === 'atractivo' ? '/attractions?vista_previa=1' : kind === 'parada' ? `/routes/${routeId}?vista_previa=1` : '/routes?vista_previa=1'}>{t("Vista previa")}</Link><button className="btn btn-primary" type="button" disabled={busy || loading} onClick={() => open(null)}>{t('Crear '+singular)}</button>{kind !== 'parada' && <button className="btn btn-outline" type="button" disabled={busy || loading} onClick={populate}>{t("Agregar catálogo inicial")}</button>}</div></div>
    {error && <div className="cuenta-error" role="alert"><p>{message(error)}</p><button className="btn btn-outline" type="button" disabled={busy} onClick={() => { setError(''); refresh() }}>{t("Actualizar listado")}</button></div>}
    {notice && <p className="content-success" role="status">{message(notice)}</p>}
    {form && <form className="content-edit-form" onSubmit={save}><h2 ref={formTitle} tabIndex={-1}>{t((editing?'Editar ':'Crear ')+singular)}</h2><fieldset disabled={busy}><ContentFields form={form} setForm={setForm} kind={kind} categories={categories} attractions={attractions} stopCount={rows.length} editing={Boolean(editing)} />{kind === 'atractivo' && <VisitFields value={form.visita} onChange={visita=>setForm(current=>({...current,visita}))}/>}<div className="content-form-actions"><button className="btn btn-primary" type="submit">{busy ? t("Guardando…") : t("Guardar")}</button><button className="btn btn-outline" type="button" onClick={() => { setForm(null); setEditing(null) }}>{t("Cancelar")}</button></div></fieldset></form>}
    {loading && <p role="status">{t('Cargando')} {t(plural)}…</p>}
    {!loading && !visible.length && <p>{t('No hay')} {t(plural)}{t(' que coincidan con la consulta.')}</p>}
    {visible.length > 0 && <div className="content-table-wrap"><table className="content-table"><caption className="content-sr-only">{t(title)}{t(' disponibles para administrar')}</caption><thead><tr>{kind === 'parada' && <th scope="col">{t("Orden")}</th>}<th scope="col">{t("Nombre")}</th>{kind !== 'parada' && <th scope="col">{t("Estado")}</th>}<th scope="col">{kind === 'ruta' ? t("Duración") : t("Ubicación")}</th><th scope="col">{t("Acciones")}</th></tr></thead><tbody>{visible.map(row => <tr key={row[key]}>
      {kind === 'parada' && <td><div className="content-order"><strong>{row.orden}</strong><button type="button" disabled={busy || loading || rows.indexOf(row) === 0} onClick={() => move(rows.indexOf(row),-1)} aria-label={t('Subir {name}',{name:contentName(row)})}>↑</button><button type="button" disabled={busy || loading || rows.indexOf(row) === rows.length - 1} onClick={() => move(rows.indexOf(row),1)} aria-label={t('Bajar {name}',{name:contentName(row)})}>↓</button></div></td>}
      <th scope="row">{row.nombre || t("Sin nombre en español")}</th>{kind !== 'parada' && <td><span className={`content-state content-state-${t(row.estado)}`}>{t(row.estado)}</span></td>}
      <td>{kind === 'ruta' ? row.duracion_estimada_minutos ? `${row.duracion_estimada_minutos} min` : t("Sin definir") : row.latitud != null && row.longitud != null ? <span className="content-coordinates">{Number(row.latitud).toFixed(6)}<br />{Number(row.longitud).toFixed(6)}</span> : t("Sin ubicación")}</td>
      <td><div className="content-row-actions"><Link className="btn btn-outline" to={kind === 'atractivo' ? `/attractions/${row[key]}?vista_previa=1` : kind === 'ruta' ? `/routes/${row[key]}?vista_previa=1` : `/mapas/rutas/${routeId}?vista_previa=1&parada=${row[key]}`}>{t("Ver ficha")}</Link><button className="btn btn-outline" type="button" disabled={busy || loading} onClick={() => open(row)}>{t("Editar")}</button>{kind === 'ruta' && <Link className="btn btn-outline" to={`/admin/rutas/${row.ruta_id}/paradas`}>{t("Paradas")}</Link>}{kind !== 'parada' && <>{row.estado !== 'publicado' && <button className="btn btn-outline" type="button" disabled={busy || loading} onClick={() => state(row,'publicado')}>{t("Publicar")}</button>}{row.estado !== 'borrador' && <button className="btn btn-outline" type="button" disabled={busy || loading} onClick={() => state(row,'borrador')}>{t("Pasar a borrador")}</button>}{row.estado !== 'archivado' && <button className="btn btn-outline" type="button" disabled={busy || loading} onClick={() => state(row,'archivado')}>{t("Archivar")}</button>}</>}<button className="btn content-delete" type="button" disabled={busy || loading || (kind === 'parada' ? routeState !== 'borrador' : row.estado === 'publicado')} onClick={() => remove(row)}>{t("Eliminar")}</button></div></td>
    </tr>)}</tbody></table></div>}
  </section>
}
