@echo off
echo ========================================
echo    INICIANDO SERVIDOR PROLOG
echo ========================================
echo.
echo Asegurate de tener SWI-Prolog instalado
echo.
echo Presiona cualquier tecla para continuar...
pause >nul

echo.
echo Iniciando servidor en puerto 8080...
echo.

REM Iniciar el servidor que se mantiene ejecutándose
swipl -s servidor.pl -g "start_server(8080), keep_server_running"

echo.
echo Servidor detenido.
pause
