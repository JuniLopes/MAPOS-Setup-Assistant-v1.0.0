# Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
# SPDX-License-Identifier: Apache-2.0
# Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
# https://www.apache.org/licenses/LICENSE-2.0
$ErrorActionPreference = 'Stop'
$base = Join-Path $env:LOCALAPPDATA 'MaposSetup'
$startupLog = Join-Path $base 'inicializacao.log'
try {
    New-Item -ItemType Directory -Path $base -Force | Out-Null
    Add-Content -LiteralPath $startupLog -Encoding UTF8 -Value "`r`n$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') Iniciando v1.0.0; PowerShell $($PSVersionTable.PSVersion); pasta $PSScriptRoot"
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Execute Executar.cmd ou Diagnostico.cmd como administrador.'
    }
    foreach ($name in @('AvisoInicial.ps1','Interface.ps1','Worker.ps1','Configuracao.ps1','Finalizar.ps1')) {
        $path = Join-Path $PSScriptRoot $name
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Arquivo ausente: $name. Extraia o ZIP inteiro." }
        $tokens = $null; $parseErrors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$parseErrors)
        if ($parseErrors.Count -gt 0) { throw ("Erro de sintaxe em ${name}: " + (($parseErrors | ForEach-Object { "linha $($_.Extent.StartLineNumber): $($_.Message)" }) -join '; ')) }
    }
    Add-Content -LiteralPath $startupLog -Encoding UTF8 -Value 'Scripts analisados. Exibindo aviso de instalação inicial.'
    & (Join-Path $PSScriptRoot 'Interface.ps1')
    Add-Content -LiteralPath $startupLog -Encoding UTF8 -Value 'Interface encerrada.'
} catch {
    $message = ($_ | Out-String) + "`r`n" + $_.ScriptStackTrace
    try { Add-Content -LiteralPath $startupLog -Encoding UTF8 -Value $message } catch {}
    Write-Host $message -ForegroundColor Red
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [void][Windows.Forms.MessageBox]::Show("Falha ao abrir o MAPOS Setup Assistant:`r`n$($_.Exception.Message)`r`n`r`nLog: $startupLog",'MAPOS Setup Assistant',[Windows.Forms.MessageBoxButtons]::OK,[Windows.Forms.MessageBoxIcon]::Error)
    } catch {}
    exit 1
}
