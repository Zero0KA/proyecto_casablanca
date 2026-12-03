export function newVisit() {
  const copy=()=>({historia:'',visita:'',horario:'',narracion:'',audio_url:''})
  return {tema:'general',direccion:'',web_url:'',textos:{es:copy(),en:copy()},guia:[],fuentes:[],aviso:{es:{texto:''},en:{texto:''}},tipo_aviso:'informacion',cierre_desde:null,cierre_hasta:null}
}
export function cleanVisit(visit) {
  const result=structuredClone(visit)
  delete result.atractivo_id;delete result.actualizado_en
  return result
}
