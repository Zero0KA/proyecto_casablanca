# Verificación del ajuste de publicación · 4 de diciembre de 2026

Base de trabajo: proyecto adjunto `casa.zip`, carpeta `Casablanca/casablanca_publicacion`. La configuración privada y las dependencias incluidas en el archivo no se copiaron al parche. No se accedió al servidor PostgreSQL del equipo ni se ejecutó SQL.

Cambios: diagnóstico del proceso de túnel; elección explícita de proveedor; ngrok con dominio fijo de la cuenta; autorización de ese dominio en el frontend; cabecera de API documentada por ngrok y CORS correspondiente; selección de la última IP añadida por ngrok; comprobación de la instancia antes de publicar. El modo Cloudflare temporal continúa como valor inicial hasta elegir otro.

Verificaciones automatizadas en Linux con Node.js 24.22.3:

- 161 pruebas correctas: regresión de las 132 existentes y 29 comprobaciones nuevas de túnel, configuración, HTTP, transporte y flujo de publicación.
- 28 renderizados de componentes correctos en español e inglés, con fixtures de sesión e idioma. No representan sesiones reales de navegador.
- `npm run lint` y `npm run build` correctos; Vite 8.3.8.
- En las pruebas de flujo, Git, GitHub CLI, Cloudflare, ngrok y el acceso público se simularon. Se usó una API local de prueba sin PostgreSQL. El caso 429 no escribió la conexión ni ejecutó add/commit/push; el caso de dirección hacia otra instancia tampoco publicó; el caso ngrok válido completó el flujo simulado y liberó el bloqueo al detenerse.
- La prueba HTTP utiliza Express y solicitudes locales reales con un pool simulado: comprueba preflight, origen permitido, rechazo de cabeceras ajenas, la IP añadida por el proxy y el identificador de ejecución.
- 9 casos del aplicador correctos: conservación de configuración y datos ajenos al parche, respaldo, repetición sin cambios, conflictos previos a la copia, finales CRLF, paquete alterado, rutas prohibidas, enlaces simbólicos, reversión ante una escritura fallida y selección de carpeta. Algunos casos comprueban varias condiciones.

El aprovisionamiento real de Cloudflare y el acceso real mediante una cuenta de ngrok requieren comprobación en el equipo de destino. No se creó una cuenta, no se inició ningún túnel real y no se publicó en GitHub desde esta verificación. La ejecución nativa de los CMD y del selector de carpetas en Windows también queda para la aceptación local. Las tres pruebas de flujo con ejecutables simulados usan shebang de Unix y se omiten en Windows.

La comprobación de enlaces simbólicos del archivo local también se omite en Windows porque crearlos puede requerir permisos o modo de desarrollador. La validación de enlaces permanece activa en el código del aplicador y de configuración.

La corrección del mensaje no levanta un límite del proveedor. La opción ngrok permite otro método de conexión una vez completadas la instalación y autenticación oficiales, dentro de las cuotas de la cuenta.
