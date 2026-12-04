import { useConfirmation } from '../components/ConfirmationContext.js'
import { useI18n } from "../hooks/useI18n.js"
import { useEffect, useState } from 'react'
import { fetchApi } from '../components/demoTransport'
import CategoryIcon from '../components/CategoryIcon'
import { categoryIcons, categoryCode } from '../data/categoryIcons'
const API = `${import.meta.env.BASE_URL}api/categorias`
async function consultar(url, options = {}) {
  const response = await fetchApi(url, options), data = await response.json()
  if (!response.ok) throw new Error(data.mensaje || 'No se pudo completar la operación.')
  return data
}
export default function Categories() {
  const { t, message } = useI18n()
  const confirm=useConfirmation()
  const [categorias, setCategorias] = useState([]), [nombre, setNombre] = useState(''), [icono, setIcono] = useState('landmark')
  const [editando, setEditando] = useState(null), [ocupado, setOcupado] = useState(true), [error, setError] = useState(''), [mensaje, setMensaje] = useState('')
  useEffect(() => {
    const controller = new AbortController()
    consultar(API, { signal: controller.signal }).then(setCategorias).catch(fallo => { if (fallo.name !== 'AbortError') setError(fallo.message) }).finally(() => { if (!controller.signal.aborted) setOcupado(false) })
    return () => controller.abort()
  }, [])
  function limpiar() { setNombre(''); setIcono('landmark'); setEditando(null) }
  async function guardar(event) {
    event.preventDefault(); if (ocupado) return
    setOcupado(true); setError(''); setMensaje('')
    try {
      await consultar(editando ? `${API}/${editando.categoria_id}` : API, { method: editando ? 'PUT' : 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ nombre: nombre.trim(), icono_codigo: icono, ...(!editando ? { codigo: categoryCode(nombre, categorias) } : {}) }) })
      setMensaje(editando ? 'Categoría actualizada.' : 'Categoría creada.'); limpiar(); setCategorias(await consultar(API))
    } catch (fallo) { setError(fallo.message) } finally { setOcupado(false) }
  }
  async function eliminar(item) {
    if (ocupado || !await confirm(t('¿Eliminar la categoría "{name}"?',{name:item.nombre||item.codigo}))) return
    setOcupado(true); setError(''); setMensaje('')
    try { await consultar(`${API}/${item.categoria_id}`, { method: 'DELETE', headers: { 'Content-Type': 'application/json' }, body: '{}' }); if (editando?.categoria_id === item.categoria_id) limpiar(); setMensaje('Categoría eliminada.'); setCategorias(await consultar(API)) }
    catch (fallo) { setError(fallo.message) } finally { setOcupado(false) }
  }
  function editar(item) { setEditando(item); setNombre(item.nombre || item.codigo.replaceAll('_', ' ')); setIcono(item.icono_codigo); setError(''); setMensaje(''); document.getElementById('categoria-nombre')?.focus() }
  return <section className="page admin-page category-page"><h1>{t("Administrar categorías")}</h1>
    {error && <p role="alert" className="cuenta-error">{message(error)}</p>}{mensaje && <p role="status" className="success-notice">{message(mensaje)}</p>}
    <div className="category-layout"><form onSubmit={guardar}><fieldset disabled={ocupado}><legend>{editando ? t("Editar categoría") : t("Crear categoría")}</legend>
      <label htmlFor="categoria-nombre">{t("Nombre de la categoría")}</label><input id="categoria-nombre" value={nombre} onChange={event => setNombre(event.target.value)} maxLength={100} placeholder={t("Cultura y patrimonio")} required />
      <fieldset className="category-icon-picker"><legend>{t("Icono")}</legend><div className="category-icon-options">{categoryIcons.map(item => <label key={item.code} className={`category-icon-choice${icono === item.code ? ' selected' : ''}`}><input type="radio" name="categoria-icono" value={item.code} checked={icono === item.code} onChange={() => setIcono(item.code)} /><CategoryIcon code={item.code} /><span>{t(item.label)}</span></label>)}
        {!categoryIcons.some(item => item.code === icono) && <label className="category-icon-choice selected"><input type="radio" name="categoria-icono" value={icono} checked readOnly /><CategoryIcon code={icono} /><span>{t("Actual: ")}{icono}</span></label>}
      </div></fieldset><div className="category-form-actions"><button type="submit">{ocupado ? t("Guardando…") : editando ? t("Guardar cambios") : t("Crear categoría")}</button>{editando && <button type="button" onClick={limpiar}>{t("Cancelar")}</button>}</div>
    </fieldset></form><aside className="category-preview" aria-label={t("Vista previa")}><p className="page-eyebrow">{t("VISTA PREVIA")}</p><CategoryIcon code={icono} /><h2>{nombre.trim() || t("Nombre de la categoría")}</h2></aside></div>
    <h2>{t("Categorías guardadas")}</h2>{ocupado && <p role="status">{t("Procesando…")}</p>}{!ocupado && !categorias.length && <p>{t("No hay categorías registradas.")}</p>}
    {categorias.length > 0 && <div className="category-table-wrap"><table><thead><tr><th scope="col">{t("Categoría")}</th><th scope="col">{t("Icono")}</th><th scope="col">{t("Estado")}</th><th scope="col">{t("Acciones")}</th></tr></thead><tbody>{categorias.map(item => <tr key={item.categoria_id}><td><strong>{item.nombre || item.codigo.replaceAll('_', ' ')}</strong></td><td><span className="category-table-icon"><CategoryIcon code={item.icono_codigo} />{t(categoryIcons.find(icon => icon.code === item.icono_codigo)?.label || item.icono_codigo)}</span></td><td>{item.activo ? t("Activa") : t("Inactiva")}</td><td><div className="user-row-actions"><button type="button" disabled={ocupado} onClick={() => editar(item)}>{t("Editar")}</button><button type="button" disabled={ocupado} onClick={() => eliminar(item)}>{t("Eliminar")}</button></div></td></tr>)}</tbody></table></div>}
  </section>
}
