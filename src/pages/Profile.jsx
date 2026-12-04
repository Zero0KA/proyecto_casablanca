import { useConfirmation } from '../components/ConfirmationContext.js'
import { useI18n } from "../hooks/useI18n.js"
import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { apiFetch, useSession } from '../components/SessionContext'
const generos={masculino:'Masculino',femenino:'Femenino',no_binario:'No binario',otra_identidad:'Otra identidad',prefiero_no_responder:'Prefiero no responder'}
export default function Profile(){
  const { t, message, country, date } = useI18n()
  const confirm=useConfirmation()
  const {usuario}=useSession();const [perfil,setPerfil]=useState(null),[recorridos,setRecorridos]=useState([]),[error,setError]=useState(''),[cargando,setCargando]=useState(true),[revision,setRevision]=useState(0),[pagina,setPagina]=useState(1),[ocupado,setOcupado]=useState(false)
  useEffect(()=>{const controller=new AbortController();async function cargar(){setCargando(true);setError('');try{const [p,r]=await Promise.all([apiFetch('/perfil',{signal:controller.signal}),apiFetch(`/recorridos?pagina=${pagina}`,{signal:controller.signal})]);setPerfil(p);setRecorridos(r)}catch(fallo){if(fallo.name!=='AbortError')setError(fallo.message)}finally{if(!controller.signal.aborted)setCargando(false)}}cargar();return()=>controller.abort()},[revision,pagina,usuario.usuario_id])
  async function abandonar(id){if(!await confirm(t('¿Abandonar este recorrido? El historial conservará el recorrido.')))return;setOcupado(true);try{await apiFetch(`/recorridos/${id}/abandonar`,{method:'POST',headers:{'Content-Type':'application/json'},body:'{}'});setRevision(v=>v+1)}catch(fallo){setError(fallo.message)}finally{setOcupado(false)}}
  return <section className="page"><header className="page-heading"><p className="page-eyebrow">{t("CUENTA")}</p><h1>{usuario.nombre}</h1><p className="page-intro">{usuario.administrador?t("Cuenta administradora"):t("Cuenta turista")}</p></header>
    {error&&<p className="cuenta-error" role="alert">{message(error)} <button type="button" onClick={()=>setRevision(v=>v+1)}>{t("Reintentar")}</button></p>}{cargando&&<p role="status">{t("Cargando información…")}</p>}
    {perfil&&<article className="content-card"><div className="card-body"><h2>{t("Datos de la cuenta")}</h2><dl className="profile-data"><dt>{t("Correo")}</dt><dd>{perfil.email}</dd><dt>{t("Edad declarada")}</dt><dd>{perfil.edad_declarada}</dd><dt>{t("Nacionalidad")}</dt><dd>{country(perfil.nacionalidad_codigo)}</dd><dt>{t("Género")}</dt><dd>{t(generos[perfil.genero_codigo]||perfil.genero_codigo)}{perfil.genero_detalle&&` · ${perfil.genero_detalle}`}</dd></dl></div></article>}
    <h2>{t("Mis recorridos")}</h2>{!cargando&&!error&&!recorridos.length&&<p>{t("Todavía no hay recorridos en esta página del historial.")}</p>}
    <div className="routes-grid">{recorridos.map(r=><article className="content-card" key={r.recorrido_id}><div className="card-body"><h3>{t("Recorrido ")}{t(r.estado==='en_curso'?'en curso':r.estado)}</h3><p>{t("Inicio: ")}{date(r.iniciado_en)}</p><p>{t('Registradas: {count} de {total} paradas',{count:r.paradas_registradas,total:r.total_paradas})}</p><Link className="btn-text" to={`/routes/${r.ruta_id}`}>{t("Consultar ruta")}</Link>{r.estado==='en_curso'&&<button className="btn btn-outline" disabled={ocupado} type="button" onClick={()=>abandonar(r.recorrido_id)}>{t("Abandonar recorrido")}</button>}</div></article>)}</div>
    <div className="usuarios-paginacion"><button className="btn btn-outline" disabled={pagina===1||cargando||ocupado} type="button" onClick={()=>setPagina(v=>v-1)}>{t("Anterior")}</button><span>{t("Página ")}{pagina}</span><button className="btn btn-outline" disabled={recorridos.length<20||cargando||ocupado} type="button" onClick={()=>setPagina(v=>v+1)}>{t("Siguiente")}</button></div>
  </section>
}
