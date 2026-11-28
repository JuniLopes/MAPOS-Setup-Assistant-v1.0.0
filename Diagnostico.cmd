@echo off
REM Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
REM SPDX-License-Identifier: Apache-2.0
REM Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
REM https://www.apache.org/licenses/LICENSE-2.0
setlocal
cd /d "%~dp0"
echo MAPOS Setup Assistant - diagnostico de abertura
 echo Execute este arquivo como administrador.
 powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Inicializar.ps1"
set "RESULT=%ERRORLEVEL%"
echo.
echo Codigo de saida: %RESULT%
echo Log: %LOCALAPPDATA%\MaposSetup\inicializacao.log
if exist "%LOCALAPPDATA%\MaposSetup\inicializacao.log" type "%LOCALAPPDATA%\MaposSetup\inicializacao.log"
pause
exit /b %RESULT%
