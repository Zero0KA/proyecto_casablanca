import { useI18n } from "../hooks/useI18n.js"
import { useEffect } from 'react'
import L from 'leaflet'
import MapLanguage from './MapLanguage'
import { MapContainer, Marker, TileLayer, useMap, useMapEvents } from 'react-leaflet'
import 'leaflet/dist/leaflet.css'
const icon=L.divIcon({className:'coordinate-marker',html:'<span></span>',iconSize:[24,24],iconAnchor:[12,12]})
function Selection({lat,lon,onChange}) {
  const map=useMap()
  useMapEvents({click:e=>onChange(Number(e.latlng.lat.toFixed(7)),Number(e.latlng.lng.toFixed(7)))})
  useEffect(()=>{if(Number.isFinite(lat)&&Number.isFinite(lon)&&Math.abs(lat)<=90&&Math.abs(lon)<=180) map.panTo([lat,lon],{animate:false})},[map,lat,lon])
  return Number.isFinite(lat)&&Number.isFinite(lon)&&Math.abs(lat)<=90&&Math.abs(lon)<=180?<Marker position={[lat,lon]} icon={icon}/>:null
}
export default function CoordinatePicker({latitude,longitude,onChange}) {
  const { t, language } = useI18n()
  const lat=latitude===''||latitude==null?NaN:Number(latitude),lon=longitude===''||longitude==null?NaN:Number(longitude)
  return <div className="coordinate-picker"><p>{t("La selección de un punto completa la latitud y la longitud del formulario.")}</p><MapContainer center={Number.isFinite(lat)&&Number.isFinite(lon)&&Math.abs(lat)<=90&&Math.abs(lon)<=180?[lat,lon]:[-33.3206,-71.4101]} zoom={16} scrollWheelZoom={false} style={{height:280}}><MapLanguage /><TileLayer key={language} url="https://tile.openstreetmap.org/{z}/{x}/{y}.png" attribution={t("&copy; Colaboradores de <a href=\"https://www.openstreetmap.org/copyright\">OpenStreetMap</a>")}/><Selection lat={lat} lon={lon} onChange={onChange}/></MapContainer></div>
}
