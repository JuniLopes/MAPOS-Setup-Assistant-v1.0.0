# Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
# SPDX-License-Identifier: Apache-2.0
# Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
# https://www.apache.org/licenses/LICENSE-2.0
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$script:workerPath=Join-Path $PSScriptRoot 'Worker.ps1'
$script:guidePath=Join-Path $PSScriptRoot 'GUIA-DE-CORRECOES.txt' 
[Windows.Forms.Application]::EnableVisualStyles()
$script:warningPath=Join-Path $PSScriptRoot 'AvisoInicial.ps1'
# Nenhum processo de instalação é iniciado antes da confirmação.
if (-not (& $script:warningPath)) { return }

$form = New-Object Windows.Forms.Form
$form.Text = 'MAPOS | Instalador inicial v1.0.0'
$form.ClientSize = [Drawing.Size]::new(650,601)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'; $form.MaximizeBox = $false
$form.BackColor = [Drawing.Color]::FromArgb(18,25,38)
$form.Font = [Drawing.Font]::new('Segoe UI',[single]10)
function Label($txt,$x,$y,$w,$h,$size,$color) {
 $l = New-Object Windows.Forms.Label; $l.Text=$txt; $l.SetBounds($x,$y,$w,$h); $l.Font=[Drawing.Font]::new('Segoe UI',[single]$size); $l.ForeColor=[Drawing.ColorTranslator]::FromHtml($color); $form.Controls.Add($l); return $l
}
function Btn($txt,$x,$y,$w) {
 $b=New-Object Windows.Forms.Button; $b.Text=$txt; $b.SetBounds($x,$y,$w,40); $b.FlatStyle='Flat'; $b.BackColor=[Drawing.Color]::FromArgb(38,54,77); $b.ForeColor=[Drawing.Color]::White; $form.Controls.Add($b); return $b
}
$null=Label 'MAPOS  /  SETUP ASSISTANT' 28 20 590 27 10 '#82B8FF'
$null=Label 'Preparação e diagnóstico' 28 52 590 44 23 '#FFFFFF'
$null=Label 'Instalação local • Windows 10/11 • XAMPP' 30 101 590 24 11 '#A8B7CA'
$status=Label 'Pronto para iniciar.' 30 134 590 60 14 '#FFFFFF'
$bar=New-Object Windows.Forms.ProgressBar; $bar.SetBounds(30,205,590,22); $form.Controls.Add($bar)
$percent=Label '0%' 30 236 590 28 12 '#82B8FF'
$detail=Label 'Instalação inicial limpa: substitui a pasta MAPOS e recria o banco mapos. Pode parar serviços conflitantes do XAMPP/MySQL.' 30 270 590 65 10 '#A8B7CA'
$allowPort=New-Object Windows.Forms.CheckBox; $allowPort.Text='Permitir mudar automaticamente a porta HTTP se a porta 80 estiver ocupada';$allowPort.SetBounds(30,337,590,30);$allowPort.ForeColor=[Drawing.Color]::FromArgb(168,183,202);$allowPort.Checked=$true;$form.Controls.Add($allowPort)
$start=Btn 'Iniciar instalação' 30 375 285; $start.BackColor=[Drawing.Color]::FromArgb(29,91,171)
$log=Btn 'Abrir log' 325 375 295; $log.Enabled=$false
$report=Btn 'Relatório de validação' 30 426 285; $report.Enabled=$false
$guide=Btn 'Guia de erros e comandos' 325 426 295
$finish=Btn 'Instruções de configuração' 30 477 590
$finish.BackColor=[Drawing.Color]::FromArgb(29,91,171)
$finish.Enabled=$true
$guide.Add_Click({Start-Process notepad.exe -ArgumentList ('"'+$script:guidePath+'"')})
# Link de autoria: URL fixa, sem alterar a instalação nem o estado da janela.
$githubLink = New-Object Windows.Forms.LinkLabel
$githubLink.Text = 'Desenvolvido por Junior Lopes'
$githubLink.LinkArea = [Windows.Forms.LinkArea]::new(('Desenvolvido por ').Length, ('Junior Lopes').Length)
$githubLink.SetBounds(30,557,590,22)
$githubLink.Font = [Drawing.Font]::new('Segoe UI',[single]10,[Drawing.FontStyle]::Bold)
$githubLink.ForeColor = [Drawing.Color]::White
$githubLink.LinkColor = [Drawing.Color]::White
$githubLink.ActiveLinkColor = [Drawing.Color]::White
$githubLink.VisitedLinkColor = [Drawing.Color]::White
$githubLink.TextAlign = [Drawing.ContentAlignment]::MiddleCenter
$githubLink.LinkBehavior = [Windows.Forms.LinkBehavior]::AlwaysUnderline
$githubLink.Add_LinkClicked({
    try { Start-Process 'https://github.com/JuniLopes' -ErrorAction Stop }
    catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'GitHub - Junior Lopes') }
})
$form.Controls.Add($githubLink)
$report.Add_Click({$p=Join-Path $script:runDir 'relatorio.txt';if(Test-Path -LiteralPath $p){Start-Process notepad.exe -ArgumentList ('"'+$p+'"')}else{[void][Windows.Forms.MessageBox]::Show('Relatório ainda não criado. Consulte o log.','MAPOS')}})
$script:job=$null; $script:runDir=$null; $script:done=$false; $script:hasStarted=$false; $script:setupOK=$false; $script:configurationShown=$false
$timer=New-Object Windows.Forms.Timer; $timer.Interval=400
$start.Add_Click({
 try {
  if ($script:hasStarted -and -not (& $script:warningPath)) { return }
  $script:runDir=Join-Path $env:LOCALAPPDATA ('MaposSetup\'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,6))
  New-Item -ItemType Directory -Path $script:runDir -Force | Out-Null
  $worker=$script:workerPath
  $arguments='-NoProfile -ExecutionPolicy Bypass -File "'+$worker+'" -RunDir "'+$script:runDir+'"'
  if($allowPort.Checked){$arguments+=' -AllowPortChange'}
  $script:job=Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -WindowStyle Hidden -RedirectStandardOutput (Join-Path $script:runDir 'worker.stdout.log') -RedirectStandardError (Join-Path $script:runDir 'worker.stderr.log') -PassThru
  $script:hasStarted=$true; $script:done=$false; $script:setupOK=$false; $script:configurationShown=$false; $start.Enabled=$false; $finish.Enabled=$false; $allowPort.Enabled=$false; $report.Enabled=$false; $log.Enabled=$true; $bar.Value=0; $percent.Text='0%'; $status.Text='Iniciando...'; $timer.Start()
 } catch { $status.Text=$_.Exception.Message }
})
$timer.Add_Tick({
 if(Test-Path -LiteralPath (Join-Path $script:runDir 'relatorio.txt')){$report.Enabled=$true}
 $path=Join-Path $script:runDir 'progress.jsonl'
 if(Test-Path $path){
  try {
   $lines=@(Get-Content -LiteralPath $path -Encoding UTF8 -ErrorAction Stop)
   if($lines.Count){
    $v=$lines[-1] | ConvertFrom-Json -ErrorAction Stop
    $bar.Value=[Math]::Max(0,[Math]::Min(100,[int]$v.percent)); $percent.Text="$($v.percent)% • progresso por etapa"; $status.Text=$v.message
    if($v.state -eq 'ok' -or $v.state -eq 'error'){
     $script:done=$true; $script:setupOK=($v.state -eq 'ok'); $detail.Text=$v.detail; if($v.state -eq 'ok'){$detail.Text='Ambiente preparado. Siga as instruções de configuração e conclua o cadastro no navegador.'}
    }
   }
  } catch {}
 }
 if($script:job -and $script:job.HasExited){
  $timer.Stop(); $start.Enabled=$true; $finish.Enabled=$true; $allowPort.Enabled=$true
  if(-not $script:done){$status.Text='Processo encerrado inesperadamente.'; $detail.Text='Consulte worker.stderr.log na pasta de registros. Código de saída: '+$script:job.ExitCode}
  if($script:setupOK -and -not $script:configurationShown){
   $script:configurationShown=$true
   Show-Configuration
  }
 }
})
$log.Add_Click({$p=Join-Path $script:runDir 'setup.log'; if(Test-Path $p){Start-Process notepad.exe -ArgumentList ('"'+$p+'"')}elseif(Test-Path (Join-Path $script:runDir 'worker.stderr.log')){Start-Process notepad.exe -ArgumentList ('"'+(Join-Path $script:runDir 'worker.stderr.log')+'"')}else{Invoke-Item $script:runDir}})
function Get-ConfigurationUrl {
 $url='http://localhost/mapos/'
 $candidates=@()
 if($script:runDir){$candidates+=Join-Path $script:runDir 'mapos-url.txt'}
 $base=Join-Path $env:LOCALAPPDATA 'MaposSetup'
 if(Test-Path -LiteralPath $base){$candidates+=@(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | ForEach-Object {Join-Path $_.FullName 'mapos-url.txt'})}
 foreach($candidate in $candidates){
  if(Test-Path -LiteralPath $candidate -PathType Leaf){
   $value=(Get-Content -LiteralPath $candidate -Raw -ErrorAction SilentlyContinue)
   if($value -and $value.Trim() -match '^http://(?:127\.0\.0\.1|localhost)(?::[0-9]{1,5})?/mapos/$'){$url=$value.Trim();break}
  }
 }
 return $url
}
function Show-Configuration {
 if($script:job -and -not $script:job.HasExited){return}
 try {
  $result=& (Join-Path $PSScriptRoot 'Configuracao.ps1') -MaposUrl (Get-ConfigurationUrl) -Owner $form
  if($result -and $result.Status -eq 'CloseApplication'){
   # O dialogo ja retornou e foi descartado; agora encerra a janela principal.
   $form.Close();return
  }
  if($result -and $result.Status -eq 'OK'){
   $status.Text='Finalização concluída!';$detail.Text=$result.Message;$bar.Value=100;$percent.Text='100% • limpeza concluída'
  }
 } catch {[void][Windows.Forms.MessageBox]::Show($form,$_.Exception.Message,'Configuração do MAPOS')}
}
$finish.Add_Click({Show-Configuration})
$form.Add_FormClosing({param($s,$e) if($script:job -and -not $script:job.HasExited){$e.Cancel=$true; [Windows.Forms.MessageBox]::Show('Aguarde a etapa atual terminar para evitar uma instalação incompleta.','MAPOS') | Out-Null}})
try{[void]$form.ShowDialog()}finally{$timer.Stop();$timer.Dispose();$form.Dispose()}
