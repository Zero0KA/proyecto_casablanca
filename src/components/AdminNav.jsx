import { NavLink, useLocation } from 'react-router-dom'
import { useSession } from './SessionContext'
const links=[['/admin/atractivos','Atractivos'],['/admin/rutas','Rutas y paradas'],['/admin/categories','Categorías'],['/admin/agenda','Agenda'],['/admin/servicios','Servicios cercanos'],['/admin/users','Cuentas']]
export default function AdminNav() {
  const { pathname }=useLocation(),{usuario}=useSession()
  if (!pathname.startsWith('/admin') || !usuario?.administrador) return null
  return <nav className="admin-workspace-nav" aria-label="Secciones de administración">{links.map(([to,label]) => <NavLink key={to} to={to}>{label}</NavLink>)}</nav>
}
