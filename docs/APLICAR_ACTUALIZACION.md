# Aplicación de la actualización

## Proyecto existente

1. El frontend, la API y el lanzador público se cierran con `Ctrl+C`.
2. Se genera un respaldo de PostgreSQL desde pgAdmin, con formato Custom y contenido completo. La carpeta del proyecto, un SQL de estructura y un commit no sustituyen esa copia de datos.
3. El ZIP se extrae en una carpeta aparte. `APLICAR_ACTUALIZACION.cmd` permite seleccionar la carpeta real que contiene `src`, `backend` y `package.json`.
4. El aplicador verifica el paquete, conserva los archivos privados y crea un respaldo de los archivos sustituidos. Una modificación local ajena a la base adjunta produce un conflicto y detiene la copia antes de reemplazar archivos.
5. En pgAdmin, sobre la BD habitual de Casablanca y con una conexión administrativa, se abre el archivo copiado `bd/actualizar_2026_11_30.sql` y se ejecuta completo. La operación termina con `COMMIT`; un error requiere `ROLLBACK` y revisión del mensaje. La BD no se borra.
6. `iniciar-demo.cmd` abre el proyecto. La cuenta administradora habitual permite comprobar fichas, rutas, avisos, guía, agenda y servicios. `verificar-proyecto.cmd` comprueba código y pruebas unitarias.

No se incorporan dependencias nuevas: la instalación previa puede conservar sus `node_modules`. Una copia sin dependencias utiliza `npm.cmd ci` en la raíz y en `backend`.

## Instalación nueva

La carpeta `casablanca_publicacion` contiene el proyecto completo sin secretos ni historial Git. El mecanismo de instalación local existente se conserva. Para una BD vacía, `bd/casablanca_instalador_actualizado.sql` incorpora esquema y contenido inicial publicado; no contiene cuentas ni contraseñas personales. La conexión del backend y la cuenta administradora se configuran mediante el procedimiento local habitual.

## Publicación

La comprobación se ejecuta desde la carpeta del repositorio. Con identidad Git configurada, se revisan los cambios y se ejecutan:

```powershell
git status --short
git add .
git commit -m "Actualizar contenido, experiencias y administración de Casablanca"
git push origin main
```

Después se utiliza `iniciar-publicacion.cmd`. El lanzador mantiene el comportamiento anterior: exige el código guardado y actualiza la dirección temporal de la API; no guarda ni sube modificaciones adicionales automáticamente. El servidor y PostgreSQL permanecen en el equipo mientras se comparte la demostración.

## Recuperación

El aplicador informa la carpeta de respaldo de archivos. Para deshacer una copia se cierran los procesos y se recuperan los archivos indicados en su registro. La recuperación de datos utiliza el respaldo de PostgreSQL. Revertir solamente los archivos del frontend no revierte la migración ni los cambios de contenido realizados después.
