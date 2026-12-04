// La preferencia anterior se conserva; la memoria permite usarla sin almacenamiento.
export const LANGUAGE_KEY = 'casablanca_idioma_contenido'
const EVENT = 'casablanca-language'
let memory = 'es'
let volatile = false
export function getLanguage() {
  if (typeof window === 'undefined') return 'es'
  if (volatile) return memory
  try { const stored=window.localStorage.getItem(LANGUAGE_KEY);if(stored!==null)memory=stored==='en'?'en':'es' } catch { /* La selección en memoria sigue disponible. */ }
  return memory
}
export function setLanguage(value) {
  memory=value==='en'?'en':'es'
  if(typeof window==='undefined')return
  try{window.localStorage.setItem(LANGUAGE_KEY,memory);volatile=false}catch{volatile=true}
  window.dispatchEvent(new Event(EVENT))
}
export function subscribeLanguage(listener) {
  function storage(event){if(event.key===LANGUAGE_KEY||event.key===null){memory=event.newValue==='en'?'en':'es';volatile=false;listener()}}
  window.addEventListener('storage',storage);window.addEventListener(EVENT,listener)
  return()=>{window.removeEventListener('storage',storage);window.removeEventListener(EVENT,listener)}
}
