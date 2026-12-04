import { useEffect } from 'react'
import { useI18n } from '../hooks/useI18n.js'
import { validationText } from '../i18n/translate.js'
export default function LanguageEffects() {
  const {language,t}=useI18n()
  useEffect(()=>{
    document.documentElement.lang=language
    const description=document.querySelector('meta[name="description"]')
    description?.setAttribute('content',t("Descubre Casablanca: atractivos, rutas históricas, información de visita y enoturismo."))
    document.querySelectorAll('[data-language-validation]').forEach(input=>{input.setCustomValidity('');if(input.validity.valid)delete input.dataset.languageValidation;else input.setCustomValidity(validationText(input,language))})
    function invalid(event){const input=event.target;if(typeof input.setCustomValidity!=='function')return;input.setCustomValidity('');input.setCustomValidity(validationText(input,language));input.dataset.languageValidation='true'}
    function clear(event){const input=event.target;if(input.dataset?.languageValidation){input.setCustomValidity('');delete input.dataset.languageValidation}}
    document.addEventListener('invalid',invalid,true);document.addEventListener('input',clear,true);document.addEventListener('change',clear,true)
    return()=>{document.removeEventListener('invalid',invalid,true);document.removeEventListener('input',clear,true);document.removeEventListener('change',clear,true)}
  },[language,t])
  return null
}
