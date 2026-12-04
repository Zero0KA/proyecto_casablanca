@echo off
setlocal
title CASABLANCA - CONFIGURAR PUBLICACION
cd /d "%~dp0"
node configurar-publicacion.cjs
echo.
pause
