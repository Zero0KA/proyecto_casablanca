import { useI18n } from "../hooks/useI18n.js"

export default function Footer() {
  const { t } = useI18n()
  function goTop() {
    window.scrollTo({ top: 0, behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' })
    document.getElementById('contenido')?.focus({ preventScroll: true })
  }
  return <footer className="site-footer refreshed-footer"><div className="footer-inner">
    <div className="footer-identity"><p className="footer-brand">Casablanca</p><p className="footer-description">{t("Atractivos y rutas de la comuna.")}</p><p className="footer-department">{t("Proyecto para el Departamento de Turismo de Casablanca.")}</p></div>
  </div><div className="footer-bottom"><p>{t("Casablanca, Región de Valparaíso · Chile")}</p><button type="button" onClick={goTop}>{t("Volver arriba")}</button></div></footer>
}
