@echo off
REM Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
REM SPDX-License-Identifier: Apache-2.0
REM Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
REM https://www.apache.org/licenses/LICENSE-2.0
setlocal DisableDelayedExpansion
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "PS=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" goto :falha
if not exist "%~dp0Launcher.ps1" goto :falha
"%PS%" -NoLogo -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0Launcher.ps1"
set "RESULT=%ERRORLEVEL%"
if "%RESULT%"=="0" exit /b 0
rem Open a separate, visible diagnostic prompt even if the current console is hidden.
start "MAPOS - diagnostico" "%SystemRoot%\System32\cmd.exe" /d /k "echo Falha de abertura. Consulte launcher.log e inicializacao.log em %%LOCALAPPDATA%%\MaposSetup. Execute Diagnostico.cmd como administrador."
exit /b %RESULT%
:falha
echo PowerShell ou Launcher.ps1 ausente. Extraia o ZIP inteiro.
pause
exit /b 1
