import { useSyncExternalStore } from 'react'
import { getLanguage, setLanguage, subscribeLanguage } from '../i18n/language.js'
export function useLanguage() {
  const language=useSyncExternalStore(subscribeLanguage,getLanguage,()=> 'es')
  return [language,setLanguage]
}
