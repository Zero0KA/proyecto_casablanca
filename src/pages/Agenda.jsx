import { useState } from 'react'
import { Link } from 'react-router-dom'
import { useCatalog } from '../hooks/useCatalog'
import { useLanguage } from '../hooks/useLanguage'
import CatalogStatus from '../components/CatalogStatus'
const format=(day,language)=>new Intl.DateTimeFormat(language==='en'?'en-GB':'es-CL',{day:'numeric',month:'long',year:'numeric',timeZone:'UTC'}).format(new Date(`${day}T12:00:00Z`))
export default function Agenda() {
  const state=useCatalog(),[language]=useLanguage(),[past,setPast]=useState(false)
  const today=new Intl.DateTimeFormat('sv-SE',{timeZone:'America/Santiago'}).format(new Date())
  const events=(state.catalog?.experiences.eventos || []).filter(e=>past?e.hasta<today:e.hasta>=today)
  return <section className="page agenda-page"><header className="page-heading"><p className="page-eyebrow">{language==='en'?'LOCAL ACTIVITIES':'ACTIVIDADES LOCALES'}</p><h1>{language==='en'?'Events':'Agenda'}</h1><p className="page-intro">{language==='en'?'Confirmed fairs and activities in Casablanca.':'Ferias y actividades confirmadas en Casablanca.'}</p></header><CatalogStatus {...state}/><div className="agenda-filter" role="group" aria-label="Periodo de la agenda"><button type="button" aria-pressed={!past} onClick={()=>setPast(false)}>{language==='en'?'Current and upcoming':'Actuales y próximas'}</button><button type="button" aria-pressed={past} onClick={()=>setPast(true)}>{language==='en'?'Previous events':'Anteriores'}</button></div><div className="events-list">{events.map(e=><article key={e.id} className="event-card"><div className="event-date"><span>{format(e.desde,language)}</span>{e.hasta!==e.desde&&<span>{language==='en'?'until ':'hasta el '}{format(e.hasta,language)}</span>}</div><div><h2>{e.textos[language].nombre}</h2><p>{e.textos[language].descripcion}</p><p><strong>{e.lugar}</strong>{e.horario&&<> · {e.horario}</>}</p><div className="event-actions"><a className="home-link" href={e.web_url||e.fuente} target="_blank" rel="noreferrer">{language==='en'?'Official announcement':'Información oficial'}</a>{e.atractivo_id&&<Link className="home-link" to={`/attractions/${e.atractivo_id}`}>{language==='en'?'Venue':'Lugar del evento'}</Link>}</div></div></article>)}</div>{state.catalog&&!events.length&&<p>{language==='en'?'No confirmed events for this period.':'No hay actividades confirmadas para este periodo.'}</p>}</section>
}
