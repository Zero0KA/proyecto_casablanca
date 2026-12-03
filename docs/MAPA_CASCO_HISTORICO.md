# Mapas del Casco Histórico

El casco conserva doce UUID y el orden del folleto. El listado, los textos, asociaciones, coordenadas y precisión se obtienen de PostgreSQL. El SVG conserva únicamente la ilustración y sus posiciones gráficas.

La vista ilustrada admite selección roja, zoom, arrastre, anterior/siguiente y teclado. Se habilita cuando los doce UUID y órdenes coinciden con el dibujo. La vista geográfica presenta los mismos doce puntos y diferencia las cinco referencias aproximadas mediante marcador, etiqueta, referencia de sector y círculo orientativo de 100 m.

El cambio de nombre o GPS no cambia automáticamente la ilustración. El cambio de composición u orden requiere revisar el dibujo. Las demás rutas utilizan su mapa geográfico; no heredan una ilustración del casco ni paradas locales inventadas.

El anfitrión opcional se refiere a la parada seleccionada y ofrece narración. No sigue GPS, no acredita una visita y no registra escaneos. La consulta es libre y conserva el historial del servidor.

Los servicios cercanos son una capa opcional dentro de 1,2 km en línea recta. El mapa no calcula navegación por calles ni une automáticamente los puntos más próximos. La atribución de OpenStreetMap permanece visible. Las teselas se consultan en línea y no se ofrecen paquetes de descarga masiva.

El acceso antiguo `/mapas` dirige a Rutas para evitar un segundo catálogo del mismo contenido. Cada ficha de ruta conserva su acceso directo al mapa y los enlaces a paradas mantienen la selección.
