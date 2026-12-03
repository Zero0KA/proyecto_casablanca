export function distanceMetres(a,b) {
  if (![a?.latitude,a?.longitude,b?.latitude,b?.longitude].every(Number.isFinite)) return Infinity
  const rad=x=>x*Math.PI/180,dlat=rad(b.latitude-a.latitude),dlon=rad(b.longitude-a.longitude)
  const h=Math.sin(dlat/2)**2+Math.cos(rad(a.latitude))*Math.cos(rad(b.latitude))*Math.sin(dlon/2)**2
  return 6371000*2*Math.asin(Math.sqrt(Math.min(1,h)))
}
export function nearbyServices(services,point,radius=1200,type='') {
  return services.map(s=>({...s,distance:distanceMetres(point,{latitude:s.latitud,longitude:s.longitud})})).filter(s=>s.activo && s.distance<=radius && (!type || s.tipo===type)).sort((a,b)=>a.distance-b.distance)
}
