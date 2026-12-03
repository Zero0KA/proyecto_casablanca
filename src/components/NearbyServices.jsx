import { useState } from 'react'
import { nearbyServices } from '../services/nearby'
import { useLanguage } from '../hooks/useLanguage'
const labels={bano:'Baños',informacion:'Información',gastronomia:'Gastronomía',alojamiento:'Alojamiento',naturaleza:'Naturaleza',compras:'Compras'}
export default function NearbyServices({ services=[], point }) {
  const [type,setType]=useState(''),[language]=useLanguage()
  const nearby=nearbyServices(services,point),visible=nearby.filter(s=>!type || s.tipo===type)
  if (!nearby.length) return null
  return <section className="nearby-services"><div className="section-heading"><h2>{language==='en'?'Nearby services':'Servicios cercanos'}</h2><label>{language==='en'?'Type':'Tipo'}<select value={type} onChange={e=>setType(e.target.value)}><option value="">{language==='en'?'All':'Todos'}</option>{[...new Set(nearby.map(s=>s.tipo))].map(t=><option key={t} value={t}>{labels[t]}</option>)}</select></label></div><ul>{visible.map(s=><li key={s.id}><div><strong>{s.textos[language].nombre}</strong><span>{Math.round(s.distance/10)*10} m {language==='en'?'in a straight line':'en línea recta'}</span></div><p>{s.textos[language].descripcion}</p><a href={s.web_url || s.fuente} target="_blank" rel="noreferrer">{language==='en'?'Venue information':'Información del establecimiento'}</a></li>)}</ul>{!visible.length&&<p>{language==='en'?'No services with this filter.':'No hay servicios con ese filtro.'}</p>}</section>
}
