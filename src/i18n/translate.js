import { uiEnglish } from './ui.en.js'
export const localeFor=language=>language==='en'?'en-US':'es-CL'
const countryFormatters=new Map()
export function translate(source,language='es',values={}) {
  if(typeof source!=='string')return source??''
  const key=source.trim(),template=language==='en'?(uiEnglish[key]??key):key
  const result=template.replace(/\{([a-zA-Z][a-zA-Z0-9_]*)\}/g,(match,name)=>Object.hasOwn(values,name)?String(values[name]):match)
  return source.slice(0,source.length-source.trimStart().length)+result+source.slice(source.trimEnd().length)
}
export function countryName(code,language='es',fallback='') {
  if(typeof code!=='string'||!/^[A-Z]{2}$/.test(code))return fallback||code||''
  try{const locale=localeFor(language);if(!countryFormatters.has(locale))countryFormatters.set(locale,new Intl.DisplayNames([locale],{type:'region'}));return countryFormatters.get(locale).of(code)||fallback||code}catch{return fallback||code}
}
export function formatDate(value,language='es',options={}) {
  const date=new Date(value)
  return Number.isFinite(date.getTime())?new Intl.DateTimeFormat(localeFor(language),{dateStyle:'medium',timeStyle:'short',timeZone:'America/Santiago',...options}).format(date):'—'
}
export function validationText(input,language='es') {
  const v=input.validity,t=(text,values)=>translate(text,language,values)
  if(v.valueMissing)return t(input.tagName==='SELECT'?'Selecciona una opción.':'Completa este campo.')
  if(v.typeMismatch)return t(input.type==='email'?'Introduce un correo electrónico válido.':'Introduce una dirección web válida.')
  if(v.badInput)return t('Introduce un número válido.')
  if(v.rangeUnderflow)return t('El valor mínimo es {min}.',{min:input.min})
  if(v.rangeOverflow)return t('El valor máximo es {max}.',{max:input.max})
  if(v.stepMismatch)return t('Introduce un valor que respete el intervalo indicado.')
  if(v.tooShort)return t('El texto debe tener al menos {min} caracteres.',{min:input.minLength})
  if(v.tooLong)return t('El texto admite como máximo {max} caracteres.',{max:input.maxLength})
  return t('Revisa el formato de este campo.')
}
