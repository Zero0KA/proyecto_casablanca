import { useCallback,useEffect,useRef,useState } from 'react'
import { ConfirmationContext } from './ConfirmationContext.js'
import { useI18n } from '../hooks/useI18n.js'
import './Confirmation.css'
export default function ConfirmationProvider({children}) {
  const {t}=useI18n(),[question,setQuestion]=useState(null),pending=useRef(null),dialog=useRef(null),cancel=useRef(null)
  const confirm=useCallback(text=>{
    if(pending.current)return Promise.resolve(false)
    return new Promise(resolve=>{pending.current=resolve;setQuestion(text)})
  },[])
  function finish(value){const resolve=pending.current;pending.current=null;dialog.current?.close();setQuestion(null);resolve?.(value)}
  useEffect(()=>{
    if(question!==null&&!dialog.current.open){dialog.current.showModal();cancel.current?.focus()}
  },[question])
  useEffect(()=>()=>{pending.current?.(false);pending.current=null},[])
  return <ConfirmationContext.Provider value={confirm}>{children}<dialog className="confirmation-dialog" ref={dialog} aria-labelledby="confirmation-title" aria-describedby="confirmation-copy" onCancel={event=>{event.preventDefault();finish(false)}}>
    <h2 id="confirmation-title">{t('Confirmar operación')}</h2><p id="confirmation-copy">{question}</p><div className="confirmation-actions"><button ref={cancel} type="button" className="btn btn-outline" onClick={()=>finish(false)}>{t('Cancelar')}</button><button type="button" className="btn btn-primary" onClick={()=>finish(true)}>{t('Confirmar')}</button></div>
  </dialog></ConfirmationContext.Provider>
}
