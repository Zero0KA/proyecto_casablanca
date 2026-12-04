import { useI18n } from "../hooks/useI18n.js"
import { Link, useParams } from 'react-router-dom'
import { publicImage } from '../components/SessionContext'
import CatalogStatus, { PreviewNotice } from '../components/CatalogStatus'
import VisitInfo from '../components/VisitInfo'
import NearbyServices from '../components/NearbyServices'
import CategoryIcon from '../components/CategoryIcon'
import { useCatalog } from '../hooks/useCatalog'
import { canonicalAttractionId, withPreview } from '../services/catalogModel.js'
import './MapPage.css'

export default function AttractionDetail() {
  const { t } = useI18n()
  const { id } = useParams()
  const state = useCatalog()
  const placeId = canonicalAttractionId(id)
  const place = state.catalog?.places.find(item => item.id === placeId)
  const visit=state.catalog?.experiences.visitas.find(v=>v.atractivo_id===placeId)
  const routes = state.catalog?.routes.filter(route => route.stops.some(stop => stop.attractionId === placeId)) || []
  return <section className="page map-detail-page">
    <Link className="map-detail-back" to={withPreview('/attractions', state.preview)}>{t("Volver a Atractivos")}</Link>
    <PreviewNotice preview={state.preview} /><CatalogStatus {...state} />
    {state.catalog && !place && <><h1>{t("Atractivo no disponible")}</h1><p>{t("El lugar solicitado no está disponible para consulta.")}</p></>}
    {place && <><article className="map-detail-article">
      {publicImage(place.image) && <img className="map-detail-photo" src={publicImage(place.image)} alt={place.imageAlt || place.name} />}
      <div className="map-detail-copy"><h1>{place.name}</h1><p className="catalog-description">{place.description}</p>{place.categories.length > 0 && <ul className="catalog-category-list" aria-label={t("Categorías")}>{place.categories.map(item => <li key={item.id}><CategoryIcon code={item.icon} />{item.name}</li>)}</ul>}{place.coordinates && <Link className="btn btn-primary" to={withPreview(`/mapas/atractivos/${place.id}`, state.preview)}>{t("Ver ubicación en el mapa")}</Link>}</div>
    </article><VisitInfo key={place.id} visit={visit} description={place.description} identity={place.id} /><NearbyServices services={state.catalog.experiences.servicios} point={place.coordinates}/>{routes.length > 0 && <section className="catalog-related"><h2>{t("Rutas que incluyen este lugar")}</h2><ul>{routes.map(route => <li key={route.id}><Link to={withPreview(`/routes/${route.id}`, state.preview)}>{route.name}</Link></li>)}</ul></section>}</>}
  </section>
}
