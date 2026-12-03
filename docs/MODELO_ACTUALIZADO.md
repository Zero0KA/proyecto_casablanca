# Modelo de datos · cambios del 30/11/2026

El proyecto incorpora cuatro tablas, además de las diecinueve anteriores. `spatial_ref_sys` continúa siendo una tabla de PostGIS. Las cuentas, sesiones, roles y recorridos conservan sus columnas.

| Tabla | Columna | Tipo | Default | NOT NULL |
|---|---|---|---|---|
| informacion_visita | atractivo_id | uuid, PK y FK a atractivo.id | — | Sí |
| informacion_visita | datos | jsonb | — | Sí |
| informacion_visita | actualizado_en | timestamptz | statement_timestamp() | Sí |
| servicio_cercano | id | uuid, PK | gen_random_uuid() | Sí |
| servicio_cercano | atractivo_id | uuid, FK a atractivo.id | — | No |
| servicio_cercano | datos | jsonb | — | Sí |
| servicio_cercano | actualizado_en | timestamptz | statement_timestamp() | Sí |
| evento_turistico | id | uuid, PK | gen_random_uuid() | Sí |
| evento_turistico | atractivo_id | uuid, FK a atractivo.id | — | No |
| evento_turistico | datos | jsonb | — | Sí |
| evento_turistico | actualizado_en | timestamptz | statement_timestamp() | Sí |
| actualizacion_aplicada | codigo | text, PK | — | Sí |
| actualizacion_aplicada | aplicada_en | timestamptz | statement_timestamp() | Sí |
| actualizacion_aplicada | detalle | jsonb | — | Sí |
| ruta_parada | ubicacion_precision | varchar(20) | 'cartografica' | Sí |
| ruta_parada | ubicacion_referencia | varchar(400) | '' | Sí |
| ruta_parada | ubicacion_fuente | text | '' | Sí |

## Relaciones

- Un atractivo tiene cero o una información de visita; cada información pertenece a exactamente un atractivo. El borrado del atractivo elimina su información complementaria mediante `ON DELETE CASCADE`.
- Un atractivo puede relacionarse con cero o muchos servicios y eventos. Cada servicio o evento puede tener cero o un atractivo asociado. `ON DELETE SET NULL` conserva su registro independiente.
- `actualizacion_aplicada` es un registro técnico de versiones, sin relación con cuentas o visitantes.

## Documentos editoriales

`informacion_visita.datos` contiene tema, dirección, sitio, textos es/en, guía temática, fuentes, aviso y fechas de vigencia. Los textos incluyen historia adicional, condiciones, horario, narración y URL de audio.

`servicio_cercano.datos` contiene tipo, visibilidad, textos es/en, dirección, URL, latitud, longitud y fuente. `evento_turistico.datos` contiene estado, textos es/en, fechas inicial/final, horario opcional, lugar, URL, coordenadas opcionales y fuente. La asociación con el atractivo permanece en una columna UUID con FK, fuera del documento.

JSONB se limita a contenido editorial de estructura validada; no sustituye las relaciones de usuarios, rutas, paradas ni recorridos. `experiencia_documento_valido` y `experiencia_textos_validos` rechazan claves, tipos, idiomas, fechas, longitudes y referencias no admitidas. Las funciones administrativas realizan la misma comprobación de rol que el resto del proyecto.

## Otras modificaciones

La restricción de edad pasa a 18–90 en `perfil_turista`, `registrar_turista` y `actualizar_mi_perfil`. La migración conserva edades históricas y aplica el CHECK nuevo a nuevas escrituras. La instalación nueva valida el CHECK completamente.

Se agregan funciones de lectura de experiencias, guardado/eliminación administrativos y referencia geográfica de parada. Las funciones se revocan de PUBLIC y se conceden al rol API cuando corresponde; los propietarios técnicos conservan `search_path=pg_catalog,pg_temp`. El ERD puede regenerarse desde pgAdmin después de ejecutar la actualización.
