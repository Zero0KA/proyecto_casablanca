import { useI18n } from "../hooks/useI18n.js"
import { lazy, Suspense } from 'react'
import { Link, useParams, useSearchParams } from 'react-router-dom'
import { historicDatabaseRouteId } from '../data/catalogBindings.js'
import { useCatalog } from '../hooks/useCatalog'
import { canonicalRouteId, selectedStopKey, withPreview } from '../services/catalogModel.js'
import RouteHost from '../components/RouteHost'
import NearbyServices from '../components/NearbyServices'
import CatalogStatus, { PreviewNotice } from '../components/CatalogStatus'
import './MapPage.css'

const HistoricMap = lazy(() => import('../components/HistoricMap'))
const GeographicMap = lazy(() => import('../components/GeographicMap'))

export default function MapPage() {
  const { t } = useI18n()
  const { id } = useParams(), [params, setParams] = useSearchParams()
  const state = useCatalog()
  const route = state.catalog?.routes.find(item => item.id === (id ? canonicalRouteId(id) : historicDatabaseRouteId))
  const geographical = !route?.illustrated || params.get('vista') === 'geografico'
  const selectedKey = route ? selectedStopKey(route, params.get('parada')) : null
  function update(view, key) {
    const next = { ...(state.preview ? { vista_previa: '1' } : {}), ...(view === 'geografico' ? { vista: 'geografico' } : {}), ...(key ? { parada: key } : {}) }
    setParams(next, { replace: true, preventScrollReset: true })
  }
  return <section className="page map-page">
    <Link className="historic-breadcrumb" to={withPreview('/routes', state.preview)}>{t("Rutas")}</Link>
    <PreviewNotice preview={state.preview} /><CatalogStatus {...state} />
    {state.catalog && !route && <><h1>{t("Mapa no disponible")}</h1><p>{t("El recorrido solicitado no está disponible para consulta.")}</p></>}
    {route && <><header className="historic-page-heading"><div><p className="page-eyebrow">{t("MAPA DEL RECORRIDO")}</p><h1>{route.name}</h1><p className="page-intro">{route.description}</p></div>{route.illustrated && <div className="historic-view-switch" role="group" aria-label={t("Tipo de mapa")}><button type="button" aria-pressed={!geographical} onClick={() => update('ilustrado', selectedKey)}>{t("Ilustrado")}</button><button type="button" aria-pressed={geographical} onClick={() => update('geografico', selectedKey)}>{t("Geográfico")}</button></div>}</header>
    <Suspense fallback={<p role="status">{t("Cargando mapa…")}</p>}>{geographical ? <GeographicMap services={state.catalog.experiences.servicios} route={route} preview={state.preview} selectedKey={selectedKey} onSelect={key => update('geografico', key)} /> : <HistoricMap route={route} preview={state.preview} selectedKey={selectedKey} onSelect={key => update('ilustrado', key)} />}</Suspense>
    <RouteHost route={route} stop={route.stops.find(s=>s.key===selectedKey) || route.stops[0]}/><NearbyServices services={state.catalog.experiences.servicios} point={(route.stops.find(s=>s.key===selectedKey)||route.stops[0])?.coordinates}/><div className="catalog-map-actions"><Link className="home-link" to={withPreview(`/routes/${route.id}`, state.preview)}>{t("Ver detalle del recorrido")}</Link>{state.preview && <Link className="home-link" to={`/admin/rutas/${route.id}/paradas`}>{t("Editar paradas")}</Link>}</div></>}
  </section>
}
