import { useCallback } from 'react'
import { useLanguage } from './useLanguage.js'
import { translate,countryName,formatDate,localeFor } from '../i18n/translate.js'
import { translateMessage } from '../i18n/messages.js'
export function useI18n() {
  const [language,setLanguage]=useLanguage()
  const t=useCallback((source,values)=>translate(source,language,values),[language])
  const message=useCallback(source=>translateMessage(source,language),[language])
  const country=useCallback((code,fallback)=>countryName(code,language,fallback),[language])
  const date=useCallback((value,options)=>formatDate(value,language,options),[language])
  return{language,setLanguage,t,message,locale:localeFor(language),country,date}
}
