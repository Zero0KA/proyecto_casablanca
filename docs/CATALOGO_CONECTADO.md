# Catálogo conectado

El catálogo público contiene exclusivamente contenido publicado de PostgreSQL. `/api/catalogo?idioma=es|en` reúne atractivos, rutas, categorías e información de visita, servicios, eventos y precisión de paradas en una instantánea consistente. La vista previa privada utiliza `/api/admin/vista-previa/catalogo` con una sesión administradora.

Las fichas tienen una identidad UUID única. Museo accede a la ficha existente del museo; Enoturismo reúne fichas con ese tema, y los enlaces llevan al mismo detalle editable. No se recuperan copias estáticas de lugares ante un error de API.

`/api/experiencias` ofrece la información pública complementaria. `/api/admin/experiencias` y las operaciones PUT/DELETE exigen sesión personal y autorización SQL. Las tablas editoriales no se conceden directamente al rol de conexión.

El selector de idioma modifica el contenido es/en y conserva la elección en el dispositivo. No se afirma una traducción integral de todos los controles de la aplicación. Las lecturas se renuevan al entrar o recuperar el foco; no existe actualización por WebSocket.

La instalación y actualización correctas se describen en `APLICAR_ACTUALIZACION.md`. Esta versión requiere la migración nueva, a diferencia de la actualización del catálogo del 19/11/2026.
