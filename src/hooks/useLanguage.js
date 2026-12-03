import { useSyncExternalStore } from 'react'
const KEY = 'casablanca_idioma_contenido'
function read() { try { return localStorage.getItem(KEY) === 'en' ? 'en' : 'es' } catch { return 'es' } }
function subscribe(fn) { window.addEventListener('storage',fn); window.addEventListener('casablanca-language',fn); return () => { window.removeEventListener('storage',fn); window.removeEventListener('casablanca-language',fn) } }
export function useLanguage() {
  const language = useSyncExternalStore(subscribe,read,() => 'es')
  function setLanguage(value) { try { localStorage.setItem(KEY,value === 'en' ? 'en' : 'es') } catch { /* La consulta permanece disponible sin almacenamiento. */ } window.dispatchEvent(new Event('casablanca-language')) }
  return [language,setLanguage]
}
