# Casablanca · ejecución e integración

La versión principal se compone de React/Vite, Express con `pg` y PostgreSQL/PostGIS. El catálogo público, la administración y los mapas utilizan la misma BD.

## Archivos y conexión

`backend/.env` contiene la conexión privada y permanece fuera de Git y del paquete. La cuenta técnica se mantiene restringida y hereda `casablanca_api`. La cuenta web administradora se identifica mediante su sesión personal; no se utiliza un administrador fijo para las nuevas funciones.

Vite sirve `/proyecto_casablanca/` y redirige `/proyecto_casablanca/api` a la API en 127.0.0.1:3001. El desarrollo local conserva el flujo mediante `iniciar-demo.cmd`. La comprobación del código utiliza `verificar-proyecto.cmd`.

GitHub Pages sirve la compilación del frontend. `iniciar-publicacion.cmd` comprueba el repositorio y el código guardado, inicia API y túnel y actualiza la dirección pública temporal. El equipo y PostgreSQL deben permanecer activos. La publicación no confirma automáticamente otros archivos modificados.

## Actualización 30/11/2026

La BD existente utiliza `bd/actualizar_2026_11_30.sql` tras un respaldo. El instalador `bd/casablanca_instalador_actualizado.sql` está reservado para una BD vacía y contiene el catálogo inicial publicado, sin cuentas. `bd/casablanca_esquema_actualizado.sql` contiene solo esquema para pruebas o una instalación sin contenido.

Los bloques 05 y 06 se entregan separados para inspección; el archivo de actualización ya los reúne con la nueva función de catálogo inicial y se ejecuta una sola vez completo. El alias `actualizar_bd_contenidos.sql` corresponde al mismo procedimiento vigente.

Los detalles de funcionamiento, fuentes, conservación de datos, cambios del ERD y limitaciones están en `docs/CAMBIOS_2026_11_30.md`. Los resultados históricos anteriores conservan su fecha; los de esta entrega están en `docs/RESULTADOS_ACTUALIZACION_2026_11_30.md`.
