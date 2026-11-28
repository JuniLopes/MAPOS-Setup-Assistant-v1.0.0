# Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
# SPDX-License-Identifier: Apache-2.0
# Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
# https://www.apache.org/licenses/LICENSE-2.0
# MAPOS Setup Assistant v1.0.0 - inicializador em código-fonte.
# Nenhuma alteração à política global de execução; nenhum processo de instalação aqui.
$ErrorActionPreference = 'Stop'
$log = Join-Path $env:LOCALAPPDATA 'MaposSetup\launcher.log'
function Write-LauncherLog([string]$message) {
    try {
        New-Item -ItemType Directory -Path (Split-Path -Parent $log) -Force | Out-Null
        Add-Content -LiteralPath $log -Encoding UTF8 -Value ('{0} {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $message)
    } catch {}
}
function Show-LauncherMessage([string]$message, [string]$kind = 'Error') {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $ico = [System.Enum]::Parse([Windows.Forms.MessageBoxIcon], $kind)
        [void][Windows.Forms.MessageBox]::Show($message, 'MAPOS Setup Assistant', [Windows.Forms.MessageBoxButtons]::OK, $ico)
    } catch { Write-Host $message }
}
try {
    Write-LauncherLog 'Inicializador CMD/PowerShell v1.0.0.'
    foreach ($name in @('Inicializar.ps1','AvisoInicial.ps1','Interface.ps1','Worker.ps1','Finalizar.ps1')) {
        if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $name) -PathType Leaf)) {
            throw ('Arquivo ausente: {0}. Extraia o ZIP inteiro.' -f $name)
        }
    }
    $ps = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
    if (-not (Test-Path -LiteralPath $ps -PathType Leaf)) { throw 'Windows PowerShell não encontrado.' }
    $target = Join-Path $PSScriptRoot 'Inicializar.ps1'
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $ps
    $psi.Arguments = '-NoLogo -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "' + $target + '"'
    $psi.WorkingDirectory = $PSScriptRoot
    $psi.UseShellExecute = $true
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { $psi.Verb = 'runas' }
    $proc = $null
    try {
        $proc = [System.Diagnostics.Process]::Start($psi)
        if ($null -eq $proc) { throw 'Não foi possível obter o processo do PowerShell.' }
        Write-LauncherLog 'PowerShell iniciado; aguardando encerramento.'
        $proc.WaitForExit()
        $code = $proc.ExitCode
        Write-LauncherLog ('PowerShell encerrado. Código: {0}' -f $code)
    } finally { if ($null -ne $proc) { $proc.Dispose() } }
    if ($code -ne 0) { throw ('PowerShell encerrou com código {0}. Consulte também inicializacao.log.' -f $code) }
    exit 0
} catch {
    $e = $_.Exception
    $cancelled = $false
    while ($null -ne $e) {
        if (($e -is [System.ComponentModel.Win32Exception]) -and ($e.NativeErrorCode -eq 1223)) { $cancelled = $true; break }
        $e = $e.InnerException
    }
    if ($cancelled) {
        Write-LauncherLog 'Elevação UAC cancelada pelo usuário.'
        Show-LauncherMessage 'A autorização de administrador foi cancelada. Nenhuma instalação foi iniciada.' 'Information'
        exit 0
    }
    $message = $_.Exception.Message
    Write-LauncherLog ($message + "`r`n" + $_.ScriptStackTrace)
    Show-LauncherMessage ("Falha ao abrir o assistente: $message`r`n`r`nLog: $log`r`nPara diagnóstico, execute Diagnostico.cmd como administrador.")
    exit 1
}
