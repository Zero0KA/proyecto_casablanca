import { useI18n } from "../hooks/useI18n.js"
import { fetchApi } from '../components/demoTransport'
import { useEffect, useMemo, useState } from 'react'
import { Link } from 'react-router-dom'


const API = `${import.meta.env.BASE_URL}api`
const inicial = { nombre: '', email: '', password: '', confirmacion: '', edad: '', nacionalidad_codigo: '', genero_codigo: 'prefiero_no_responder', genero_detalle: '' }

export default function Register() {
  const { t, message, language, country } = useI18n()
  const [datos, setDatos] = useState(inicial)
  const [paises, setPaises] = useState([])
  const nationalities=useMemo(()=>paises.map(pais=>({...pais,label:country(pais.codigo,pais.nombre_es)})).sort((a,b)=>a.label.localeCompare(b.label,language)),[paises,language,country])
  const [cargando, setCargando] = useState(true)
  const [revision, setRevision] = useState(0)
  const [ocupado, setOcupado] = useState(false)
  const [error, setError] = useState('')
  const [mensaje, setMensaje] = useState('')

  useEffect(() => {
    const controller = new AbortController()
    async function cargar() {
      setCargando(true)
      setError('')
      try {
        const respuesta = await fetchApi(`${API}/paises`, { signal: controller.signal, cache: 'no-store' })
        const lista = await respuesta.json()
        if (!respuesta.ok) throw new Error(lista.mensaje || 'No se pudo cargar el catálogo.')
        if (!Array.isArray(lista) || !lista.length) throw new Error('No hay nacionalidades disponibles.')
        setPaises(lista)
      } catch (fallo) {
        if (fallo.name !== 'AbortError') setError(fallo.message || 'No se pudo conectar con el servicio.')
      } finally {
        if (!controller.signal.aborted) setCargando(false)
      }
    }
    cargar()
    return () => controller.abort()
  }, [revision])

  function cambiar(evento) {
    const { name, value } = evento.target
    setDatos(anterior => ({ ...anterior, [name]: value, ...(name === 'genero_codigo' && value !== 'otra_identidad' ? { genero_detalle: '' } : {}) }))
    setMensaje('')
  }

  async function registrar(evento) {
    evento.preventDefault()
    if (ocupado) return
    setError(''); setMensaje('')
    if (datos.password !== datos.confirmacion) { setError('Las contraseñas no coinciden.'); return }
    if (Array.from(datos.password).length < 8 || Array.from(datos.password).length > 128 || !datos.password.trim()) { setError('La contraseña debe tener entre 8 y 128 caracteres.'); return }
    if (!datos.edad.trim()) { setError('La edad es obligatoria.'); return }
    setOcupado(true)
    try {
      const respuesta = await fetchApi(`${API}/registro`, {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ nombre: datos.nombre, email: datos.email, password: datos.password,
          edad: Number(datos.edad), nacionalidad_codigo: datos.nacionalidad_codigo,
          genero_codigo: datos.genero_codigo, genero_detalle: datos.genero_detalle || null }),
      })
      const resultado = await respuesta.json()
      if (!respuesta.ok) throw new Error(resultado.mensaje || 'No se pudo registrar la cuenta.')
      setMensaje('Cuenta registrada. Su activación está pendiente.')
      setDatos(inicial)
    } catch (fallo) { setError(fallo.message || 'No se pudo conectar con el servicio.') }
    finally { setOcupado(false) }
  }

  return (
    <section className="registro-panel"><p className="page-eyebrow">{t("REGISTRO")}</p>
      <Link to="/">{t("← Volver al inicio")}</Link> · <Link to="/login">{t("Iniciar sesión")}</Link>
      <h1>{t("Crear cuenta")}</h1>
      <p>{t("Ingresa tus datos para crear una cuenta.")}</p>
      {error && <p className="registro-error" role="alert">{message(error)}</p>}
      {mensaje && <p className="registro-exito" role="status">{message(mensaje)}</p>}
      {cargando && <p role="status">{t("Cargando nacionalidades…")}</p>}
      {!cargando && !paises.length && <button type="button" onClick={() => setRevision(valor => valor + 1)}>{t("Reintentar conexión")}</button>}
      <form onSubmit={registrar}>
        <fieldset disabled={ocupado || cargando || !paises.length}>
          <label>{t("Nombre")}<input name="nombre" value={datos.nombre} onChange={cambiar} required maxLength={100} autoComplete="name" /></label>
          <label>{t("Correo electrónico")}<input name="email" type="email" value={datos.email} onChange={cambiar} required maxLength={254} autoComplete="email" /></label>
          <label>{t("Contraseña")}<input name="password" type="password" value={datos.password} onChange={cambiar} required minLength={8} maxLength={128} autoComplete="new-password" aria-describedby="regla-password" /></label>
          <small id="regla-password">{t("Entre 8 y 128 caracteres.")}</small>
          <label>{t("Repetir contraseña")}<input name="confirmacion" type="password" value={datos.confirmacion} onChange={cambiar} required minLength={8} maxLength={128} autoComplete="new-password" /></label>
          <div className="registro-fila">
            <label>{t("Edad declarada")}<input name="edad" type="number" min="18" max="90" step="1" value={datos.edad} onChange={cambiar} required /></label>
            <label>{t("Nacionalidad")}<select name="nacionalidad_codigo" value={datos.nacionalidad_codigo} onChange={cambiar} required><option value="">{t("Selecciona una opción")}</option>{nationalities.map(pais => <option key={pais.codigo} value={pais.codigo}>{pais.label}</option>)}</select></label>
          </div>
          <label>{t("Género")}<select name="genero_codigo" value={datos.genero_codigo} onChange={cambiar}>
            <option value="prefiero_no_responder">{t("Prefiero no responder")}</option>
            <option value="masculino">{t("Masculino")}</option><option value="femenino">{t("Femenino")}</option>
            <option value="no_binario">{t("No binario")}</option><option value="otra_identidad">{t("Otra identidad")}</option>
          </select></label>
          {datos.genero_codigo === 'otra_identidad' && <label>{t("Detalle de género (opcional)")}<input name="genero_detalle" value={datos.genero_detalle} onChange={cambiar} maxLength={100} /></label>}
          <button type="submit">{ocupado ? t("Guardando registro…") : t("Crear cuenta")}</button>
        </fieldset>
      </form>
    </section>
  )
}
