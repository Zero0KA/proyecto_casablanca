import { useI18n } from "../hooks/useI18n.js"
import { useState } from 'react'
import { nearbyServices } from '../services/nearby'
import { useLanguage } from '../hooks/useLanguage'
const labels={bano:'Baños',informacion:'Información',gastronomia:'Gastronomía',alojamiento:'Alojamiento',naturaleza:'Naturaleza',compras:'Compras'}
export default function NearbyServices({ services=[], point }) {
  const { t } = useI18n()
  const [type,setType]=useState(''),[language]=useLanguage()
  const nearby=nearbyServices(services,point),visible=nearby.filter(s=>!type || s.tipo===type)
  if (!nearby.length) return null
  return <section className="nearby-services"><div className="section-heading"><h2>{t("Servicios cercanos")}</h2><label>{t("Tipo")}<select value={type} onChange={e=>setType(e.target.value)}><option value="">{t("Todos")}</option>{[...new Set(nearby.map(s=>s.tipo))].map(typeCode=><option key={typeCode} value={typeCode}>{t(labels[typeCode])}</option>)}</select></label></div><ul>{visible.map(s=><li key={s.id}><div><strong>{s.textos[language].nombre}</strong><span>{Math.round(s.distance/10)*10}{t(" m ")}{t("en línea recta")}</span></div><p>{s.textos[language].descripcion}</p><a href={s.web_url || s.fuente} target="_blank" rel="noreferrer">{t("Información del establecimiento")}</a></li>)}</ul>{!visible.length&&<p>{t("No hay servicios con ese filtro.")}</p>}</section>
}
