# Publicación y túneles · 4 de diciembre de 2026

La web continúa en GitHub Pages. El túnel conecta esa web con la API del equipo; PostgreSQL permanece en el equipo. La traducción, el catálogo y las cuentas conservan su funcionamiento.

## Motivo del ajuste

El registro recibido muestra `quick tunnel provisioning failed with status 429: [10000] Tunnelstore request failed`. Es una respuesta del servicio de creación de Quick Tunnels. El registro no identifica el umbral aplicado ni su duración. La pausa de 15 minutos era una prueba de espera, no un plazo de recuperación garantizado. Un reinicio del equipo no garantiza que el proveedor retire el límite.

El lanzador anterior capturaba la salida de cloudflared, pero la sustituía por una sugerencia genérica sobre configuración propia. Ahora conserva las últimas líneas del proveedor, oculta patrones conocidos de credenciales y distingue el 429, la ausencia del ejecutable y otros cierres. No realiza reintentos automáticos para crear túneles.

## Opción sin dominio propio: ngrok

Preparación única:

1. Se crea una cuenta en [ngrok](https://dashboard.ngrok.com/signup), con el plan gratuito si sus límites resultan suficientes.
2. Se instala el agente desde la [página oficial para Windows](https://ngrok.com/download/windows). La opción recomendada por el proveedor es Microsoft Store. Una alternativa documentada en PowerShell es:

   ```powershell
   winget install ngrok -s msstore
   ```

3. Se abre una terminal nueva y se comprueba `ngrok --version`.
4. Se sigue el paso **Add your authtoken** del panel de la cuenta. El comando oficial es `ngrok config add-authtoken "<TOKEN_DE_LA_CUENTA>"`, sustituyendo el marcador. El token se guarda mediante el agente en su configuración de usuario, fuera del proyecto. No se pega en Git, en la web ni en este manual.
5. Se copia de **Domains** la dirección de desarrollo asignada a esa cuenta, con formato `https://nombre.ngrok-free.app` o `https://nombre.ngrok-free.dev`.
6. En el proyecto original se ejecuta `configurar-publicacion.cmd`, se elige **2** y se pega esa dirección **sin `/api`**.
7. Se guardan el parche y la dirección autorizada en Git. En PowerShell abierto dentro de la carpeta original, en la rama `main`:

   ```powershell
   git add .
   git commit -m "Configurar publicación con túnel fijo y mejorar diagnóstico"
   git push origin main
   ```

8. Con la demo local detenida, se abre `iniciar-publicacion.cmd`. El lanzador inicia la API y ngrok, comprueba el acceso HTTPS, actualiza la conexión de GitHub Pages y mantiene ambos procesos abiertos. No se necesita ejecutar `ngrok http` aparte.

En los siguientes usos basta con `iniciar-publicacion.cmd`, siempre que la copia y GitHub estén sincronizados y el puerto 3001 esté libre. El equipo, Internet, PostgreSQL y la ventana del lanzador deben permanecer activos. Ctrl+C detiene los procesos que creó ese lanzador.

Al cambiar de proveedor o dirección puede ser necesario volver a iniciar sesión: el navegador mantiene las sesiones remotas separadas por dirección de API. Las cuentas y sus roles se conservan en la misma BD.

## Límites de ngrok

Según la documentación consultada el 04/12/2026, el plan gratuito ofrece un dominio de desarrollo fijo y tiene cuotas, entre ellas 20.000 solicitudes HTTP y 1 GB de transferencia saliente al mes. Esas cifras pueden cambiar; la cuenta muestra su consumo y condiciones vigentes. No se promete disponibilidad de producción. El parche no evita cuotas, no cambia de cuenta automáticamente y no contrata planes.

El proveedor puede presentar un aviso delante de solicitudes del navegador. Para las consultas a la API se usa la cabecera `ngrok-skip-browser-warning` tal como documenta ngrok. La API permite esa cabecera únicamente en este modo y conserva el origen autorizado `https://zero0ka.github.io`. Las sesiones remotas siguen enviándose mediante Bearer y las comprobaciones administrativas siguen en la API y PostgreSQL.

El agente se inicia con `--inspect=false` para desactivar su inspección HTTP local. El proveedor sigue siendo un intermediario HTTPS; esta opción no significa que deje de procesar el tráfico ni configura las opciones de observabilidad de la cuenta.

## Cloudflare y reversión del proveedor

La opción **1** de `configurar-publicacion.cmd` restaura Quick Tunnels. Después se guarda y publica el cambio en Git. Esto no garantiza que Cloudflare acepte una nueva solicitud.

La opción **3** permite un túnel propio de Cloudflare con una dirección HTTPS ya configurada y abierto aparte. La publicación de aplicaciones mediante ese método requiere una cuenta y un dominio en Cloudflare. El túnel debe dirigir a `http://127.0.0.1:3001`. El lanzador comprueba el acceso, pero no inicia ni cierra ese proceso externo.

## Archivos y controles

- `.publicacion.local.json`: proveedor y dirección del equipo, excluidos de Git; no contiene tokens.
- `src/data/publicApiPolicy.json`: dirección fija autorizada en el código de la web. Se versiona y se compila al publicar. Un cambio de dirección requiere guardar, subir y desplegar ese cambio.
- `public/demo-api.json`: conexión activa, como antes. Nunca contiene credenciales. El lanzador solo prepara automáticamente este archivo para su commit de conexión.
- `.respaldo-publicacion/`: respaldos locales de los archivos sustituidos, excluidos de Git.

El frontend rechaza dominios fijos distintos del autorizado. El lanzador compara un identificador de ejecución en la comprobación local y pública, para detectar que el túnel apunte a otra instancia. Ese identificador es público y sirve para correlacionar la instancia; no sustituye la autenticación de usuarios. La configuración valida direcciones y las pasa al proceso como argumentos, sin ejecutar el texto mediante un intérprete de comandos.

No hay migración SQL ni instalación nueva de dependencias npm. El parche no cambia `.env`, tablas, registros, contraseñas, roles, imágenes ni el diseño de la interfaz. Los cambios deben probarse y guardarse antes de publicar; el aplicador no hace push.

## Fuentes

- [Quick Tunnels, Cloudflare](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/).
- [Requisitos de un túnel propio, Cloudflare](https://developers.cloudflare.com/tunnel/get-started/).
- [Instalación de ngrok en Windows](https://ngrok.com/download/windows).
- [Límites del plan gratuito, ngrok](https://ngrok.com/docs/pricing-limits/free-plan-limits).
- [Dominios y CLI, ngrok](https://ngrok.com/docs/gateway/endpoints/agent-cli-quickstart).
- [Cabeceras del proxy, ngrok](https://ngrok.com/docs/gateway/endpoints/http#upstream-headers).
