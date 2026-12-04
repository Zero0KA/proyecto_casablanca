import { useI18n } from "../hooks/useI18n.js"
import { useState } from 'react'
import { Link } from 'react-router-dom'
import { useCatalog } from '../hooks/useCatalog'
import { useLanguage } from '../hooks/useLanguage'
import { enotourismCopy as copy } from '../data/enotourismCopy'
import CatalogStatus,{PreviewNotice} from '../components/CatalogStatus'
import { withPreview } from '../services/catalogModel'
import { VisitNotice } from '../components/VisitInfo'

export default function Enotourism() {
  const { t } = useI18n()
  const state=useCatalog(),[language]=useLanguage(),[theme,setTheme]=useState('')
  const visits=state.catalog?.experiences.visitas || []
  const places=(state.catalog?.places || []).filter(p=>visits.some(v=>v.atractivo_id===p.id&&v.tema==='enoturismo')&&(!theme||p.categories.some(c=>c.code===theme)))
  return <section className="page wine-page"><header className="experience-heading wine-heading"><div><p className="page-eyebrow">{t("PAISAJE Y VINO")}</p><h1>{t("Enoturismo en Casablanca")}</h1><p className="page-intro">{copy['descripcion_'+language]}</p></div><img src={`${import.meta.env.BASE_URL}images/vinedos.svg`} alt="" width="400" height="280"/></header><PreviewNotice preview={state.preview}/><CatalogStatus {...state}/>
    <section aria-labelledby="winery-title"><div className="section-heading"><h2 id="winery-title">{t("Viñas para conocer")}</h2><span>{t("Visitas con reserva")}</span></div><div className="guide-tabs" role="group" aria-label={t("Intereses de la visita")}>{[['',t("Todas las viñas")],['naturaleza',t("Naturaleza")],['gastronomia',t("Gastronomía")]].map(([value,label])=><button type="button" key={value} aria-pressed={theme===value} onClick={()=>setTheme(value)}>{t(label)}</button>)}</div><div className="winery-grid">{places.map(p=><article className="winery-card" key={p.id}><span className="wine-card-icon" aria-hidden="true">♧</span><h3>{p.name}</h3><p>{p.description}</p><VisitNotice visit={visits.find(v=>v.atractivo_id===p.id)}/><Link className="home-link" to={withPreview(`/attractions/${p.id}`,state.preview)}>{t("Información de visita")}</Link></article>)}</div>{state.catalog&&!places.length&&<p>{t("No hay viñas disponibles con ese interés.")}</p>}</section>
    <section className="wine-stories"><h2>{t("Vino e historia local")}</h2>{copy.historias.map(s=><article key={s.codigo}><h3>{s.codigo==='mujeres_vino'?(t("Mujeres en el vino")):(t("Una transformación nacional"))}</h3><p>{s[language]}</p><a href={s.fuente} target="_blank" rel="noreferrer">{t("Fuente de la reseña")}</a></article>)}</section><aside className="visitor-practical"><h2>{t("Antes de la visita")}</h2><p>{copy['visita_'+language]}</p></aside>
  </section>
}
