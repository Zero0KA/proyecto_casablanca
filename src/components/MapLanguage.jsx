import { useEffect } from 'react'
import { useMap } from 'react-leaflet'
import { useI18n } from '../hooks/useI18n.js'
// Leaflet administra estos controles fuera del árbol de React.
export default function MapLanguage() {
  const map=useMap(),{t}=useI18n()
  useEffect(()=>{
    function update(){
      const container=map.getContainer()
      for(const [selector,label]of [['.leaflet-control-zoom-in',t('Acercar')],['.leaflet-control-zoom-out',t('Alejar')],['.leaflet-popup-close-button',t('Cerrar ventana emergente')]]){
        container.querySelectorAll(selector).forEach(button=>{button.title=label;button.setAttribute('aria-label',label)})
      }
    }
    update();map.on('popupopen',update)
    return()=>map.off('popupopen',update)
  },[map,t])
  return null
}
