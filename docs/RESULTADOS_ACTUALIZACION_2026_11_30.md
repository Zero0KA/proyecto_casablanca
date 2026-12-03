# Resultados · actualización integral del 30/11/2026

Entorno de integración: Node.js 24.22.3, PostgreSQL 17.11 y PostGIS 3.5.2, en Linux. Las bases y cuentas de prueba son independientes de la BD del proyecto. El archivo privado del proyecto adjunto no se utilizó ni se incluyó en la entrega.

| Comprobación | Resultado |
|---|---|
| Análisis de código (`npm run lint`) | Correcto, sin errores ni advertencias de ESLint |
| Compilación (`npm run build`) | Correcta; mapa y selector de coordenadas separados en carga diferida |
| Pruebas unitarias (`node --test tests/*.test.mjs`) | 118 correctas, 0 fallos |
| Regresión API administrativa | 27 grupos correctos |
| Regresión catálogo y transporte público | 24 grupos correctos |
| Nuevos módulos, validación y seguridad | 13 grupos correctos |
| Migración desde el esquema anterior | 7 grupos correctos |
| Instalación completa desde BD vacía | Correcta: 10 atractivos, 3 rutas, 14 paradas, 249 países, 2 roles y 0 usuarios |
| Motor del aplicador | 5 casos correctos: respaldo/conservación, repetición, conflicto, carpeta incorrecta y enlace simbólico |
| Sintaxis PowerShell del aplicador | Correcta; interfaz gráfica Windows pendiente de comprobación nativa |
| Revisión de navegador | Museo, idiomas, mapas, guardado administrativo, agenda y controles de turista comprobados |
| Diseño estrecho | Menú y ficha del museo comprobados en marco de 390 píxeles; no es una prueba en dispositivo físico |

Los 72 grupos de integración incluyen la instalación nueva. No equivalen a 72 usuarios simultáneos ni a una prueba de carga. Las pruebas unitarias se cuentan por separado.

La migración conservó cuentas, sesiones, textos personalizados, estados y pasos de un recorrido abierto. No recreó un atractivo ni una parada eliminados. Una edad histórica de 17 años permaneció intacta; nuevos registros de 17 y 91 se rechazaron y 18/90 se conservaron. Los errores de publicación y los intentos de SQL como texto se comprobaron con las funciones y permisos reales.

Durante el desarrollo se corrigieron el cuerpo JSON de la eliminación de experiencias, la compatibilidad con la restricción diferible de orden, el manejo de errores de conexiones de pruebas y el rechazo de enlaces simbólicos rotos del aplicador. Los resultados anteriores con expectativas de seis atractivos se actualizaron al catálogo ampliado sin retirar las comprobaciones de integridad.

La narración sintetizada devolvió un error de voz en el navegador de revisión; se comprobó el aviso y la conservación del texto. No se declara confirmada la emisión audible, el funcionamiento offline, el escaneo QR completo, la carga contractual del SLA ni la instalación gráfica nativa Windows.

## Repetición

`verificar-proyecto.cmd` ejecuta análisis de código, pruebas unitarias y compilación sin modificar la BD. Las pruebas integrales requieren una conexión administrativa de prueba y `CASABLANCA_PRUEBAS=SI`. Cada archivo de integración utiliza bases y roles temporales propios y los elimina al terminar. No deben dirigirse a la BD de clientes ni reutilizarse credenciales personales en evidencias.

Las evidencias de esta entrega se encuentran en `docs/evidencias/integral-*.json`. Los resultados anteriores conservan sus fechas históricas.
