'use strict';
// Solo se trasladan reglas de negocio conocidas; jamás SQL, trazas o nombres privados.
const rules = [
  [/requiere una duración mayor que cero/i,'Falta la duración estimada de la ruta. Debe ser mayor que cero.'],
  [/ruta requiere al menos una parada/i,'La ruta necesita al menos una parada antes de publicarse.'],
  [/ruta requiere traducciones/i,'Faltan el nombre o la descripción de la ruta en español o inglés.'],
  [/cada parada requiere traducciones/i,'Hay paradas sin nombre o descripción en español o inglés.'],
  [/cada parada requiere una imagen/i,'Hay paradas sin imagen. Cada parada necesita una imagen para publicar la ruta.'],
  [/órdenes consecutivos/i,'El orden de las paradas debe comenzar en 1 y continuar sin saltos.'],
  [/atractivo requiere imagen y ubicación/i,'El atractivo necesita una imagen y una ubicación antes de publicarse.'],
  [/atractivo requiere traducciones/i,'Faltan el nombre o la descripción del atractivo en español o inglés.'],
  [/vinculado a una ruta publicada/i,'El atractivo pertenece a una ruta publicada. Primero debe retirarse la ruta o cambiar esa asociación.'],
  [/atractivo.*publicado|atractivos.*publicados/i,'La ruta contiene un atractivo sin publicar. Debe publicarse ese atractivo o quitarse su asociación.'],
  [/recorridos.*(abiertos|en curso)|recorrido.*(abierto|en curso)/i,'La ruta tiene recorridos en curso. Esta operación requiere que finalicen o se abandonen.'],
  [/ruta debe estar en borrador para eliminar paradas/i,'La ruta debe pasar a borrador antes de eliminar una parada.'],
];
function mensajeContenido(error) {
  if (!['23514','55000','P0001'].includes(error.code)) return null;
  return rules.find(([pattern]) => pattern.test(error.message || ''))?.[1] || null;
}
module.exports = { mensajeContenido };
