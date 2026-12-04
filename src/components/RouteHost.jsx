import { useI18n } from "../hooks/useI18n.js"
import { useState } from 'react'
import Narration from './Narration'
import { useLanguage } from '../hooks/useLanguage'

export function HostPortrait() {
  return <svg className="host-portrait" viewBox="0 0 100 110" aria-hidden="true"><path d="M25 50Q9 21 30 16L36 39M64 39 71 16Q94 23 76 53" fill="#d7b178" stroke="#573a30" strokeWidth="3"/><path d="M23 71Q9 76 15 102H87Q91 79 75 70" fill="#315546"/><path d="M27 43Q22 13 50 15Q80 14 76 47L72 80Q49 100 28 79Z" fill="#b8724d"/><path d="M24 53Q12 39 10 51Q11 67 27 65M76 53Q92 40 91 53Q88 65 74 66" fill="#c98d61"/><path d="M25 43Q28 15 53 23Q70 18 77 44L65 35 56 41 45 34 34 43Z" fill="#49372b"/><path d="M25 72Q30 93 50 96Q70 91 74 73L63 83 54 79 48 85 37 80Z" fill="#49372b"/><ellipse cx="37" cy="56" rx="3" ry="4" fill="#fff5dd"/><ellipse cx="64" cy="56" rx="3" ry="4" fill="#fff5dd"/><circle cx="38" cy="57" r="2" fill="#302a24"/><circle cx="63" cy="57" r="2" fill="#302a24"/><path d="M42 72Q51 79 60 71M48 59 45 67H51" fill="none" stroke="#523528" strokeWidth="2.5" strokeLinecap="round"/><path d="M32 89 46 107M68 89 54 107" stroke="#e1c58a" strokeWidth="3"/></svg>
}
export default function RouteHost({ stop, route }) {
  const { t } = useI18n()
  const [open,setOpen] = useState(false), [language] = useLanguage()
  return <aside className="route-host"><div className="route-host-heading"><HostPortrait/><div><p className="page-eyebrow">{t("ANFITRIÓN DEL RECORRIDO")}</p><h2>{route.name}</h2></div><button type="button" className="btn btn-text" aria-expanded={open} onClick={() => setOpen(v=>!v)}>{open ? (t("Ocultar")) : (t("Acompañamiento"))}</button></div>{open && <div className="route-host-copy"><p>{t("El recorrido reúne lugares, historias y vida cotidiana. El saludo y el respeto por los espacios residenciales forman parte de la visita.")}</p>{stop && <div key={`${stop.id}:${language}`}><strong>{t("Parada seleccionada")}: {stop.order}. {stop.name}</strong><Narration showSafety text={stop.description} language={language} identity={stop.id}/></div>}</div>}</aside>
}
