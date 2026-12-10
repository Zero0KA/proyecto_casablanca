import { useI18n } from "../hooks/useI18n.js"
import { useRef,useState } from 'react'
import { Link, NavLink,useLocation } from 'react-router-dom'
import { useLanguage } from '../hooks/useLanguage'
import { useSession } from './SessionContext'

const links = [{ to: '/', label: 'Inicio', end: true }, { to: '/attractions', label: 'Atractivos' }, { to: '/routes', label: 'Rutas' }]
export default function Header() {
  const { t } = useI18n()
  const experienceMenu=useRef(null),location=useLocation()
  const [language,setLanguage] = useLanguage()
  const [menuOpen, setMenuOpen] = useState(false)
  const [aviso, setAviso] = useState('')
  const [ocupado, setOcupado] = useState(false)
  const { usuario, cargando, error, salir, refrescar } = useSession()
  const navClass = ({ isActive }) => `nav-link${isActive ? ' is-active' : ''}`
  const closeMenu = () => {setMenuOpen(false);if(experienceMenu.current)experienceMenu.current.open=false}
  async function cerrar() {
    setOcupado(true); setAviso('')
    try { await salir(); closeMenu() }
    catch (fallo) { setAviso(fallo.message) }
    finally { setOcupado(false) }
  }
  return <header className="site-header refreshed-header">
    <a className="skip-link" href="#contenido" onClick={event => { event.preventDefault(); document.getElementById('contenido')?.focus() }}>{t("Saltar al contenido")}</a>
    <div className="header-inner">
      <Link to="/" className="brand" aria-label={t("Casablanca Turismo, inicio")} onClick={closeMenu}>
        <span className="brand-mark" aria-hidden="true">{t("C")}<span>↗</span></span>
        <span><span className="brand-name">Casablanca</span><span className="brand-subtitle">{t("CULTURA Y TURISMO")}</span></span>
      </Link>
      <button type="button" className="nav-toggle" aria-expanded={menuOpen} aria-controls="principal-nav" onClick={() => setMenuOpen(value => !value)}>{menuOpen ? t("Cerrar menú") : t("Menú")}</button>
      <nav id="principal-nav" className={`site-nav${menuOpen ? ' is-open' : ''}`} aria-label={t("Navegación principal")} onKeyDown={event => { if (event.key === 'Escape') { closeMenu(); document.querySelector('.nav-toggle')?.focus() } }}>
        {links.map(link => <NavLink key={link.to} to={link.to} end={link.end} className={navClass} onClick={closeMenu}>{t(link.label)}</NavLink>)}
        <details ref={experienceMenu} className={`experience-menu${['/enoturismo','/agenda','/attractions/79e650f2-a038-5ac3-90b4-fe77e5a8fd6d'].includes(location.pathname) ? ' is-active' : ''}`}><summary>{t("Experiencias")}</summary><div><NavLink to="/museo" onClick={closeMenu}>{t("Museo")}</NavLink><NavLink to="/enoturismo" onClick={closeMenu}>{t("Enoturismo")}</NavLink><NavLink to="/agenda" onClick={closeMenu}>{t("Eventos")}</NavLink></div></details>
        <label className="language-control"><span className="sr-only">{t("Idioma")}</span><select value={language} onChange={e=>setLanguage(e.target.value)} aria-label={t("Idioma")}><option value="es">Español</option><option value="en">English</option></select></label>
        {cargando ? <span className="nav-session-status" role="status">{t("Comprobando cuenta…")}</span> : usuario ? <>
          <NavLink to="/profile" className={navClass} onClick={closeMenu}>{t("Mi cuenta")}</NavLink>
          {usuario.administrador === true && <NavLink to="/admin" className={navClass} onClick={closeMenu}>{t("Administración")}</NavLink>}
          <button type="button" className="nav-link nav-logout" disabled={ocupado} onClick={cerrar}>{ocupado ? t("Cerrando…") : t("Salir")}</button>
        </> : <NavLink to="/login" className="nav-link nav-register" onClick={closeMenu}>{t("Iniciar sesión")}</NavLink>}
      </nav>
    </div>
    {(aviso || error) && <div className="header-notice" role="status"><div><strong>{aviso ? t("No se pudo cerrar la sesión.") : t("No se pudo conectar con el servicio.")}</strong><span>{aviso ? t("Intenta cerrar la sesión nuevamente.") : t("Intenta nuevamente en unos momentos.")}</span></div><button type="button" onClick={aviso ? cerrar : refrescar} disabled={ocupado}>{t("Reintentar")}</button></div>}
  </header>
}
