import { useEffect,useState } from 'react'
import Narration from './Narration'
import { useLanguage } from '../hooks/useLanguage'

export function VisitNotice({ visit }) {
  const [language] = useLanguage()
  const [now,setNow]=useState(()=>Date.now())
  useEffect(()=>{const timer=window.setInterval(()=>setNow(Date.now()),30000);return()=>window.clearInterval(timer)},[])
  if (!visit?.cierre_desde || !visit.aviso?.[language]?.texto) return null
  if (Date.parse(visit.cierre_desde)>now || (visit.cierre_hasta && Date.parse(visit.cierre_hasta)<=now)) return null
  return <aside className={`visit-notice ${visit.tipo_aviso === 'cierre_temporal' ? 'is-closed' : ''}`} aria-label="Aviso del establecimiento"><strong>{visit.tipo_aviso === 'cierre_temporal' ? (language === 'en' ? 'Temporary closure' : 'Cierre temporal') : (language === 'en' ? 'Visitor notice' : 'Aviso de visita')}</strong><p>{visit.aviso[language].texto}</p>{visit.cierre_hasta && <small>{language === 'en' ? 'Until ' : 'Hasta el '}{new Intl.DateTimeFormat(language === 'en' ? 'en-GB' : 'es-CL',{dateStyle:'medium',timeStyle:'short',timeZone:'America/Santiago'}).format(new Date(visit.cierre_hasta))}</small>}</aside>
}
export function Sources({ sources = [] }) {
  return sources.length ? <details className="content-sources"><summary>Fuentes de información</summary><ul>{sources.map((s,i) => <li key={`${s.url}:${i}`}><a href={s.url} target="_blank" rel="noreferrer">{s.titulo}</a></li>)}</ul></details> : null
}
export default function VisitInfo({ visit, description = '', identity = '' }) {
  const [language] = useLanguage(), [selected,setSelected] = useState(0)
  const copy=visit?.textos?.[language], sections=visit?.guia || [], section=sections[Math.min(selected,Math.max(0,sections.length-1))]
  return <div className="visit-information">
    <VisitNotice visit={visit} />
    <Narration key={`${identity}:${language}`} showSafety identity={identity} language={language} text={copy?.narracion || description} audioUrl={copy?.audio_url} />
    {copy?.historia && <section><h2>{language === 'en' ? 'History and landscape' : 'Historia y entorno'}</h2><p className="catalog-description">{copy.historia}</p></section>}
    {(copy?.visita || copy?.horario || visit?.direccion) && <section className="practical-info"><h2>{language === 'en' ? 'Visitor information' : 'Información de visita'}</h2>{visit?.direccion && <p><strong>{language === 'en' ? 'Address: ' : 'Dirección: '}</strong>{visit.direccion}</p>}{copy?.visita && <p>{copy.visita}</p>}{copy?.horario && <p><strong>{language === 'en' ? 'Published opening times: ' : 'Horario informado: '}</strong>{copy.horario}</p>}{visit?.web_url && <a className="home-link" href={visit.web_url} target="_blank" rel="noreferrer">{language === 'en' ? 'Official venue website' : 'Sitio del establecimiento'}</a>}</section>}
    {sections.length > 0 && <section id="guia" className="museum-guide"><p className="page-eyebrow">{language === 'en' ? 'SELF-GUIDED VISIT' : 'VISITA AUTOGUIADA'}</p><h2>{language === 'en' ? 'The museum, by themes' : 'El museo, por temas'}</h2><div className="guide-tabs" role="group" aria-label="Temas de la visita">{sections.map((s,i) => <button type="button" key={s.id || i} aria-pressed={selected===i} onClick={() => setSelected(i)}>{s.textos[language].titulo}</button>)}</div>{section && <article key={`${identity}:${language}:${selected}`} className="guide-copy"><h3>{section.textos[language].titulo}</h3><p>{section.textos[language].texto}</p><Narration text={section.textos[language].texto} language={language} identity={`${identity}:guide:${selected}`} /></article>}</section>}
    <Sources sources={visit?.fuentes} />
  </div>
}
