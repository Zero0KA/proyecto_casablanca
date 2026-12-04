# Casablanca

Plataforma turística con React/Vite, API Node/Express y PostgreSQL/PostGIS.

La actualización del 30/11/2026 incorpora contenido patrimonial bilingüe, museo con autoguía, enoturismo, agenda, servicios cercanos y administración integrada. El catálogo público y los mapas siguen consultando PostgreSQL.

**BD existente:** respaldo previo y ejecución de `bd/actualizar_2026_11_30.sql`. La base no se elimina ni se recrea.

**BD nueva:** `bd/casablanca_instalador_actualizado.sql`, con estructura, contenido inicial publicado y cero cuentas.

- [Cambios y funcionamiento](docs/CAMBIOS_2026_11_30.md).
- [Aplicación de la actualización](docs/APLICAR_ACTUALIZACION.md).
- [Modelo de datos actualizado](docs/MODELO_ACTUALIZADO.md).
- [Reglas administrativas](docs/ADMIN_CONTENIDOS.md).
- [Mapas y precisión](docs/MAPA_CASCO_HISTORICO.md).
- [Coordenadas y fuentes](docs/UBICACIONES_CASCO_HISTORICO.md).
- [Pruebas](docs/RESULTADOS_ACTUALIZACION_2026_11_30.md).

`iniciar-demo.cmd` abre la prueba local. `verificar-proyecto.cmd` comprueba el código sin modificar la BD. La publicación utiliza el repositorio Git, un commit y push previos e `iniciar-publicacion.cmd`. El archivo privado `backend/.env` no se incluye en la entrega.


La corrección de idiomas del 03/12/2026 amplía el selector a la interfaz y mantiene los datos y permisos existentes. Consulte [la documentación de traducción](docs/TRADUCCION_2026_12_03.md).
