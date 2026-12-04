import { useI18n } from "../hooks/useI18n.js"
import { Link } from 'react-router-dom'
import { useSession } from './SessionContext'

export function PreviewNotice({ preview }) {
  const { t } = useI18n()
  const { usuario } = useSession()
  if (!preview || usuario?.administrador !== true) return null
  return <aside className="catalog-preview" aria-label={t("Vista previa administrativa")}><p><strong>{t("Vista previa")}</strong>{t(" · Solo visible con una cuenta administradora. Incluye contenido sin publicar.")}</p><Link to="/admin">{t("Volver a Administración")}</Link></aside>
}

export default function CatalogStatus({ status, error, retry }) {
  const { t, message } = useI18n()
  if (status === 'loading') return <p className="catalog-status" role="status">{t("Cargando contenido…")}</p>
  if (status === 'error') return <div className="catalog-status cuenta-error" role="alert"><p>{message(error) || t("No se pudo cargar el contenido.")}</p><button className="btn btn-outline" type="button" onClick={retry}>{t("Reintentar")}</button></div>
  return null
}
