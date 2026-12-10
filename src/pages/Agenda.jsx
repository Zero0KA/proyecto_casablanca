import { useI18n } from "../hooks/useI18n.js"
import { useState } from 'react'
import { Link } from 'react-router-dom'
import { useCatalog } from '../hooks/useCatalog'
import { useLanguage } from '../hooks/useLanguage'
import CatalogStatus from '../components/CatalogStatus'
const format=(day,language)=>new Intl.DateTimeFormat(language==='en'?'en-US':'es-CL',{day:'numeric',month:'long',year:'numeric',timeZone:'UTC'}).format(new Date(`${day}T12:00:00Z`))
export default function Agenda() {
  const { t } = useI18n()
  const state=useCatalog(),[language]=useLanguage(),[past,setPast]=useState(false)
  const today=new Intl.DateTimeFormat('sv-SE',{timeZone:'America/Santiago'}).format(new Date())
  const events=(state.catalog?.experiences.eventos || []).filter(e=>past?e.hasta<today:e.hasta>=today)
  return <section className="page agenda-page"><header className="page-heading"><p className="page-eyebrow">{t("ACTIVIDADES LOCALES")}</p><h1>{t("Eventos")}</h1><p className="page-intro">{t("Ferias y actividades confirmadas en Casablanca.")}</p></header><CatalogStatus {...state}/><div className="agenda-filter" role="group" aria-label={t("Periodo de los eventos")}><button type="button" aria-pressed={!past} onClick={()=>setPast(false)}>{t("Actuales y próximas")}</button><button type="button" aria-pressed={past} onClick={()=>setPast(true)}>{t("Anteriores")}</button></div><div className="events-list">{events.map(e=><article key={e.id} className="event-card"><div className="event-date"><span>{format(e.desde,language)}</span>{e.hasta!==e.desde&&<span>{t("hasta el ")}{format(e.hasta,language)}</span>}</div><div><h2>{e.textos[language].nombre}</h2><p>{e.textos[language].descripcion}</p><p><strong>{e.lugar}</strong>{e.horario&&<> · {e.horario}</>}</p><div className="event-actions"><a className="home-link" href={e.web_url||e.fuente} target="_blank" rel="noreferrer">{t("Información oficial")}</a>{e.atractivo_id&&<Link className="home-link" to={`/attractions/${e.atractivo_id}`}>{t("Lugar del evento")}</Link>}</div></div></article>)}</div>{state.catalog&&!events.length&&<p>{t("No hay actividades confirmadas para este periodo.")}</p>}</section>
}
