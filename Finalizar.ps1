# Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
# SPDX-License-Identifier: Apache-2.0
# Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
# https://www.apache.org/licenses/LICENSE-2.0
# Finalização manual. Nunca executa o Worker, nem é chamada durante a abertura.
param([switch]$Confirmed)
$ErrorActionPreference='Stop'
$site='C:\xampp\htdocs\mapos'
$install='C:\xampp\htdocs\mapos\install'
$logDir=Join-Path $env:LOCALAPPDATA 'MaposSetup'
$finalLog=Join-Path $logDir 'finalizacao.log'
function Write-FinalLog([string]$message){
 try{New-Item -ItemType Directory -Path $logDir -Force | Out-Null;Add-Content -LiteralPath $finalLog -Encoding UTF8 -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss')+' '+$message)}catch{}
}
function Assert-Regular([string]$path,[bool]$directory){
 $item=Get-Item -LiteralPath $path -Force -ErrorAction Stop
 if(($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){throw 'Caminho com link ou junction; exclusão bloqueada.'}
 if($item.PSIsContainer -ne $directory){throw 'Tipo de arquivo ou diretório inesperado.'}
}
function Assert-SafeTree([string]$path){
 Assert-Regular $path $true
 foreach($item in @(Get-ChildItem -LiteralPath $path -Force -ErrorAction Stop)){
  if(($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){throw 'A pasta install contém um link ou junction; exclusão bloqueada.'}
  if($item.PSIsContainer){Assert-SafeTree $item.FullName}
 }
}
$mutex=$null;$locked=$false
try{
 if(-not $Confirmed){throw 'Confirme a conclusão do assistente oficial antes de excluir a pasta.'}
 $mutex=New-Object Threading.Mutex($false,'Global\MaposSetupAssistant')
 try{$locked=$mutex.WaitOne(0)}catch [Threading.AbandonedMutexException]{$locked=$true}
 if(-not $locked){throw 'Outra instalação está em andamento. Nenhuma exclusão realizada.'}
 if(-not (Test-Path -LiteralPath $site -PathType Container)){throw 'A instalação do MAPOS ainda não foi encontrada. Prepare o ambiente primeiro.'}
 foreach($folder in @('C:\xampp','C:\xampp\htdocs',$site)){Assert-Regular $folder $true}
 if(-not (Test-Path -LiteralPath (Join-Path $site 'index.php') -PathType Leaf)){throw 'A instalação do MAPOS ainda não foi encontrada.'}
 Assert-Regular (Join-Path $site 'index.php') $false
 if(-not (Test-Path -LiteralPath $install)){
  Write-FinalLog 'Pasta install já ausente; nenhuma alteração.'
  return [pscustomobject]@{Status='OK';Message='A pasta C:\xampp\htdocs\mapos\install já está ausente. Nenhuma exclusão foi necessária.'}
 }
 Assert-Regular $install $true
 # O arquivo .env é gerado pelo assistente oficial. Não ler seu conteúdo.
 # Ausência é condição pendente, não erro de caminho nem motivo para parar a instalação.
 $envPath=Join-Path $site 'application\.env'
 if(-not (Test-Path -LiteralPath $envPath -PathType Leaf)){
  Write-FinalLog 'Pendente: assistente oficial ainda não gerou application/.env; nenhuma exclusão.'
  return [pscustomobject]@{Status='PENDENTE';Message='A configuração oficial ainda não foi concluída: o MAPOS não gerou o arquivo de configuração. Termine o cadastro no navegador e volte a esta janela. Nenhum arquivo foi excluído.'}
 }
 Assert-Regular (Join-Path $site 'application') $true
 Assert-Regular $envPath $false
 Assert-SafeTree $install
 Write-FinalLog 'Exclusão manual autorizada: C:\xampp\htdocs\mapos\install.'
 for($attempt=1;$attempt -le 3;$attempt++){
  try{
   if(Test-Path -LiteralPath $install){Assert-SafeTree $install;Remove-Item -LiteralPath $install -Recurse -Force -ErrorAction Stop}
   if(Test-Path -LiteralPath $install){throw 'A pasta install ainda existe.'}
   break
  }catch{Write-FinalLog ('Tentativa '+$attempt+' falhou: '+$_.Exception.Message);if($attempt -eq 3){throw};Start-Sleep -Milliseconds 800}
 }
 Write-FinalLog 'OK: pasta install ausente.'
 return [pscustomobject]@{Status='OK';Message='Pasta C:\xampp\htdocs\mapos\install excluída com sucesso. Abra o MAPOS para verificar o acesso.'}
}catch{
 Write-FinalLog ('FALHA: '+$_.Exception.Message)
 return [pscustomobject]@{Status='FALHA';Message=($_.Exception.Message+"`r`n`r`nLog: "+$finalLog)}
}finally{if($locked){$mutex.ReleaseMutex()};if($mutex){$mutex.Dispose()}}
