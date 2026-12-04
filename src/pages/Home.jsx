import { useI18n } from "../hooks/useI18n.js"
import { Link } from 'react-router-dom'
import heroImage from '../assets/casablanca-hero.jpg'
import { publicImage } from '../components/SessionContext'
import RouteOverview from '../components/RouteOverview'
import { routeSummary, withPreview } from '../services/catalogModel.js'
import { useCatalog } from '../hooks/useCatalog'
import CatalogStatus, { PreviewNotice } from '../components/CatalogStatus'
import './Home.css'

export default function Home() {
  const { t } = useI18n()
  const state = useCatalog()
  const { catalog, preview } = state
  const priority=['79e650f2-a038-5ac3-90b4-fe77e5a8fd6d','6ecf2149-2edf-51b4-ae35-dca4d813c0ec','dda20210-be8b-5063-8849-37c8960d451e']
  const highlights = [...(catalog?.places || [])].sort((a,b)=>(priority.includes(a.id)?priority.indexOf(a.id):99)-(priority.includes(b.id)?priority.indexOf(b.id):99)).slice(0,3)
  const summaries = (catalog?.routes || []).slice(0, 3).map(route => routeSummary(route, preview))
  function showSteps() {
    document.getElementById('como-funciona')?.scrollIntoView({ behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' })
    document.getElementById('steps-title')?.focus({ preventScroll: true })
  }

  return <div className="home home-refresh">
    <section className="welcome-hero" aria-labelledby="hero-title" style={{ '--welcome-photo': `url(${heroImage})` }}>
      <div className="welcome-inner">
        <p className="welcome-eyebrow">{t("CULTURA Y TURISMO")}</p>
        <h1 id="hero-title">Casablanca</h1>
        <p className="welcome-description">{t("Patrimonio, rutas y experiencias del Valle de Casablanca.")}</p>
        <button className="welcome-secondary" type="button" onClick={showSteps}>{t("Cómo funciona ")}<span aria-hidden="true">↓</span></button>
      </div>
    </section>

    <div className="home-container"><PreviewNotice preview={preview} /><CatalogStatus {...state} /></div>
    <section className="home-discover home-container" aria-labelledby="places-title">
      <div className="home-section-heading"><div><p className="home-eyebrow">{t("CULTURA Y PATRIMONIO")}</p><h2 id="places-title">{t("Atractivos")}</h2></div></div>
      {catalog && !highlights.length && <p>{t("No hay atractivos disponibles en este momento.")}</p>}
      <div className="home-places">{highlights.map((place, index) => <article className="home-place" key={place.id}>
        <Link to={withPreview(`/attractions/${place.id}`, preview)} className="home-place-link">
          <div className="home-place-image">{publicImage(place.image) && <img src={publicImage(place.image)} alt="" loading="lazy" decoding="async" width="640" height="480" />}<span className="home-place-number" aria-hidden="true">0{index + 1}</span></div>
          <div className="home-place-copy"><h3>{place.name}</h3><p>{place.description}</p><span className="home-link">{t("Ver detalle ")}<span aria-hidden="true">↗</span></span></div>
        </Link>
      </article>)}</div>
    </section>

    <section className="home-route-section" aria-labelledby="route-title"><div className="home-container home-routes-summary">
      <div className="home-section-heading"><div><p className="home-eyebrow">{t("RECORRIDOS")}</p><h2 id="route-title">{t("Rutas")}</h2></div></div>
      {catalog && !summaries.length && <p>{t("No hay rutas disponibles en este momento.")}</p>}
      <div className="route-overview-list">{summaries.map((route, index) => <RouteOverview key={route.key} route={route} position={index} />)}</div>
    </div></section>

    <section id="como-funciona" className="home-steps home-container" aria-labelledby="steps-title">
      <div className="home-section-heading"><h2 id="steps-title" tabIndex={-1}>{t("De la curiosidad al recorrido")}</h2></div>
      <ol className="home-step-list"><li><span className="home-step-number" aria-hidden="true">01</span><h3>{t("Conocer un lugar")}</h3><p>{t("Las fichas reúnen historia, información de visita y ubicación.")}</p></li><li><span className="home-step-number" aria-hidden="true">02</span><h3>{t("Elegir una ruta")}</h3><p>{t("Cada ruta presenta sus paradas y duración estimada.")}</p></li><li><span className="home-step-number" aria-hidden="true">03</span><h3>{t("Comenzar el recorrido")}</h3><p>{t("La cuenta conserva el historial de los recorridos iniciados.")}</p></li></ol>
    </section>
  </div>
}
