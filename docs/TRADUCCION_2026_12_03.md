# Traducción de la interfaz · 3 de diciembre de 2026

El selector anterior pedía al catálogo los textos en español o inglés, pero dejaba gran parte de la interfaz fija en español. La corrección aplica la preferencia a navegación, inicio, fichas, rutas, mapas, museo, enoturismo, agenda, acceso, registro, perfil y administración.

**Cambios**

- Diccionario compartido para textos de interfaz y mensajes conocidos de la API: botones, estados, filtros, formularios, confirmaciones, ayudas y etiquetas accesibles.
- Preferencia conservada al navegar y recargar; funciona en memoria cuando el navegador impide guardar y se sincroniza entre pestañas.
- Idioma del documento, título y descripción actualizados. Países y fechas se muestran según la selección.
- Los servicios del mapa utilizan el idioma elegido. El dibujo dispone de rótulos generales en inglés conservando geometría, paradas, calles e identidades.
- Controles de Leaflet y validaciones adaptados. Las confirmaciones utilizan un diálogo de la aplicación con botones traducidos.
- Los errores se traducen al mostrarlos, conservando causas conocidas como edad, correo duplicado, duración, imágenes, idiomas y asociaciones. Los errores desconocidos en inglés utilizan una respuesta genérica.

**Datos y compatibilidad**

No se modifican tablas, funciones SQL, cuentas, roles, registros ni reglas de publicación. No se crea otra BD ni se exige una migración. La API recibe los mismos identificadores, códigos y campos. Los valores escritos se conservan al cambiar el idioma de la interfaz; no se traducen automáticamente los datos administrativos.

El contenido procede de los campos es/en del catálogo y las experiencias. Nombres propios, direcciones, códigos, referencias personales y títulos originales de fuentes pueden conservar su forma. Las páginas externas mantienen su idioma. Los textos personalizados requieren su contenido correspondiente en inglés cuando el editor lo admite. El selector tampoco cambia el idioma de Windows ni el de los instaladores o manuales.

Se mantiene la corrección del lanzador que acepta la API 2026-11-30 en ambas comprobaciones. No cambian el túnel ni la dirección pública.

**Aplicación**

1. El ZIP se extrae aparte.
2. APLICAR_TRADUCCION.cmd permite seleccionar la carpeta original casablanca_publicacion.
3. El aplicador verifica los archivos y guarda los sustituidos en .respaldo-idioma. Se detiene antes de copiar ante cambios locales diferentes de la referencia. Conserva .env, dependencias, Git y public/demo-api.json. Añade únicamente la exclusión del respaldo al .gitignore existente.
4. iniciar-demo.cmd se abre desde el proyecto original. Se comprueba Español / English. No hay SQL que ejecutar.

El paquete contiene también una copia completa del código sin configuración privada. Esta no sustituye automáticamente al repositorio original utilizado para publicar.

**Verificación**

- 132 pruebas unitarias correctas, incluidas 14 de idiomas: cobertura de textos y etiquetas, mensajes públicos de API, parámetros, validación, fechas, países, almacenamiento, conservación de datos y geometría del mapa.
- 28 renderizados correctos, catorce casos en cada idioma, con fixtures de idioma y sesión. Incluyen administración, campos bilingües, mapa ilustrado y confirmación de acciones. No son pruebas con una BD real.
- En navegador: navegación, títulos, pie de página, formulario de acceso, errores, validación en ambos idiomas y conservación de English al recargar.
- La vista previa devolvió 502 al consultar la API; no se declara comprobada una sesión administrativa real ni el recorrido completo con PostgreSQL en ese navegador. No se solicitaron credenciales personales ni se alteró la red para eludirlo.
- El selector gráfico requiere comprobación en Windows. El motor de copia y sus protecciones se verifican por separado.

Las evidencias finales de compilación, análisis y aplicación constan en docs/evidencias/idiomas-2026-12-03.json. Esta corrección no acredita reproducción audible, funcionamiento offline, lectura QR completa ni capacidad del SLA.

**Publicación**

Primero se prueba localmente. Después corresponden git add ., commit y git push origin main; finalmente iniciar-publicacion.cmd. El paquete no publica automáticamente y PostgreSQL conserva los datos en el equipo.
