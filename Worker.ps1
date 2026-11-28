# Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
# SPDX-License-Identifier: Apache-2.0
# Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
# https://www.apache.org/licenses/LICENSE-2.0
param([Parameter(Mandatory=$true)][string]$RunDir, [switch]$AllowPortChange)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
$root='C:\xampp'; $php=Join-Path $root 'php\php.exe'; $site=Join-Path $root 'htdocs\mapos'; $ini=Join-Path $root 'php\php.ini'
$log=Join-Path $RunDir 'setup.log'; $progress=Join-Path $RunDir 'progress.jsonl'
$script:pct=0
$script:checks=[ordered]@{}
$script:apacheStopped=$false
$script:portBackup=$null
$script:portCommitted=$false
$script:freshXampp=-not (Test-Path $root)
$script:completed=$false
$script:activeCheck='Windows x64'
$mutex=New-Object Threading.Mutex($false,'Global\MaposSetupAssistant')
$locked=$false
function Log([string]$s){ Add-Content -LiteralPath $log -Encoding UTF8 -Value "$(Get-Date -Format HH:mm:ss) $s" }
function Stage([int]$p,[string]$m,[string]$state='work',[string]$detail=''){
 $p=[Math]::Max($script:pct,$p); $script:pct=$p; Log $m
 @{percent=$p;message=$m;state=$state;detail=$detail} | ConvertTo-Json -Compress | Add-Content -LiteralPath $progress -Encoding UTF8
}
function Check([string]$name,[string]$state,[string]$detail=''){
 $script:checks[$name]=[ordered]@{status=$state;detail=$detail}
 Log "CHECK | $name | $state | $detail"
 $lines=@('MAPOS Setup Assistant v1.0.0 — Relatório de validação',('Data: '+(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')),'')
 foreach($key in $script:checks.Keys){$v=$script:checks[$key];$lines+="[$($v.status)] $key — $($v.detail)"}
 $lines | Set-Content -LiteralPath (Join-Path $RunDir 'relatorio.txt') -Encoding UTF8
}
function Recover([string]$id,[string]$message){
 Log "RECUPERACAO $id | $message"
 Stage $script:pct "Corrigindo $id — $message"
}
function AssertWrite([string]$dir){
 $file=Join-Path $dir ('.mapos-write-'+[guid]::NewGuid().ToString('N')+'.tmp')
 try{[IO.File]::WriteAllText($file,'MAPOS');if([IO.File]::ReadAllText($file) -ne 'MAPOS'){throw 'Leitura de teste falhou.'}}
 finally{if(Test-Path -LiteralPath $file){Remove-Item -LiteralPath $file -Force}}
}
function AssertNotLink([string]$path){
 $item=Get-Item -LiteralPath $path -Force
 if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Diretório redirecionado (junction/symlink), reparo recusado: $path"}
}
function GrantLocalModify([string]$path,[string]$sid){
 AssertNotLink $path
 # Grant only this principal, only this directory; do not reset inherited ACLs.
 $acl=Get-Acl -LiteralPath $path
 $backup=Join-Path $RunDir ('acl-'+[guid]::NewGuid().ToString('N')+'.txt')
 $acl.Sddl | Set-Content -LiteralPath $backup -Encoding ASCII
 $rule=[Security.AccessControl.FileSystemAccessRule]::new([Security.Principal.SecurityIdentifier]::new($sid),[Security.AccessControl.FileSystemRights]::Modify,([Security.AccessControl.InheritanceFlags]::ContainerInherit -bor [Security.AccessControl.InheritanceFlags]::ObjectInherit),[Security.AccessControl.PropagationFlags]::None,[Security.AccessControl.AccessControlType]::Allow)
 $acl.AddAccessRule($rule);Set-Acl -LiteralPath $path -AclObject $acl
 Log "Permissão Modify concedida a $sid somente em $path. SDDL anterior: $backup"
}
function Run([string]$exe,[string]$processArguments,[string]$wd=$RunDir,[int]$timeout=1800){
 Log "Executando: $exe $processArguments"
 $psi=New-Object System.Diagnostics.ProcessStartInfo
 $psi.FileName=$exe
 $psi.Arguments=[string]$processArguments
 $psi.WorkingDirectory=$wd
 $psi.UseShellExecute=$false
 $psi.CreateNoWindow=$true
 $psi.RedirectStandardOutput=$true
 $psi.RedirectStandardError=$true
 $p=New-Object System.Diagnostics.Process
 $p.StartInfo=$psi
 try {
  if(-not $p.Start()){throw "Não foi possível iniciar: $exe"}
  # Drain both streams asynchronously to avoid blocking on a full pipe.
  $outTask=$p.StandardOutput.ReadToEndAsync()
  $errTask=$p.StandardError.ReadToEndAsync()
  if(-not $p.WaitForExit($timeout*1000)){
   try{$p.Kill(); [void]$p.WaitForExit(5000)}catch{}
   throw "Tempo limite excedido: $exe"
  }
  # Read the exit code from the original Process object before disposal.
  $exitCode=$p.ExitCode
  if($null -eq $exitCode){throw "Não foi possível obter o código de saída de $exe"}
  if(-not $outTask.Wait(10000) -or -not $errTask.Wait(10000)){throw "Tempo limite ao coletar saída de $exe"}
  $stdout=[string]$outTask.GetAwaiter().GetResult()
  $stderr=[string]$errTask.GetAwaiter().GetResult()
  if($stdout){Log $stdout}; if($stderr){Log $stderr}; Log "Exit code: $exitCode"
  return @{Code=[int]$exitCode;Out=$stdout;Err=$stderr}
 } finally {$p.Dispose()}
}
function RequireOK($r,[string]$what){
 if($null -eq $r -or $null -eq $r.Code){throw "${what}: código de saída indisponível."}
 if($r.Code -ne 0){throw "$what falhou (código $($r.Code)). Consulte o log."}
}
function GetFileOnce([string]$url,[string]$dest,[int]$lo,[int]$hi,[string]$name){
 Add-Type -AssemblyName System.Net.Http
 $client=New-Object Net.Http.HttpClient; $client.Timeout=[TimeSpan]::FromMinutes(20); $client.DefaultRequestHeaders.UserAgent.ParseAdd('MaposSetup/1.0')
 $response=$null; $inputStream=$null; $outputStream=$null
 try {
  $response=$client.GetAsync($url,[Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult(); [void]$response.EnsureSuccessStatusCode()
  $len=$response.Content.Headers.ContentLength; $inputStream=$response.Content.ReadAsStreamAsync().GetAwaiter().GetResult(); $outputStream=[IO.File]::Create($dest)
  $buffer=New-Object byte[] 65536; $total=0L; $last=-1
  $watch=[Diagnostics.Stopwatch]::StartNew()
  while($true){
   if($watch.Elapsed.TotalMinutes -ge 30){throw 'Tempo máximo do download excedido.'}
   $task=$inputStream.ReadAsync($buffer,0,$buffer.Length);if(-not $task.Wait(60000)){throw 'Download sem dados por 60 segundos.'}
   $n=$task.GetAwaiter().GetResult();if($n -le 0){break}
   $outputStream.Write($buffer,0,$n); $total+=$n
   if($len -gt 0){$p=[int][Math]::Floor($lo+($hi-$lo)*$total/$len); if($p -ne $last){Stage $p ("Baixando $name • {0:N1} MB" -f ($total/1MB));$last=$p}}
  }
  if($len -gt 0 -and $total -ne $len){throw "Download incompleto: $name"}
 } finally {if($outputStream){$outputStream.Dispose()}; if($inputStream){$inputStream.Dispose()}; if($response){$response.Dispose()}; $client.Dispose()}
}
function GetFile([string]$url,[string]$dest,[int]$lo,[int]$hi,[string]$name){
 if(([uri]$url).Scheme -ne 'https'){throw 'Download não HTTPS recusado.'}
 $part="$dest.part"
 for($attempt=1;$attempt -le 3;$attempt++){
  try{
   if(Test-Path -LiteralPath $part){Remove-Item -LiteralPath $part -Force}
   Log "Download $name (tentativa $attempt/3)"
   GetFileOnce $url $part $lo $hi $name
   if((Get-Item -LiteralPath $part).Length -le 0){throw 'Arquivo vazio.'}
   Move-Item -LiteralPath $part -Destination $dest -Force
   return
  }catch{
   Log "Download falhou: $($_.Exception.Message)"
   if($attempt -eq 3){throw}
   Recover 'NET01' "Novo download de $name"
   Start-Sleep -Seconds (3*$attempt)
  }
 }
}
function EnsureRuntime {
  $vc=Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64' -ErrorAction SilentlyContinue
  if(-not $vc -or $vc.Installed -ne 1){
   $vcExe=Join-Path $RunDir 'vc_redist.x64.exe'; GetFile 'https://aka.ms/vc14/vc_redist.x64.exe' $vcExe 5 10 'Visual C++'
   $auth=Get-AuthenticodeSignature $vcExe; if($auth.Status -ne 'Valid' -or $auth.SignerCertificate.Subject -notmatch 'Microsoft'){throw 'Assinatura do Visual C++ inválida.'}
   for($attempt=1;$attempt -le 3;$attempt++){
    $r=Run $vcExe '/install /quiet /norestart'
    if($r.Code -notin @(1618,-2147023278) -or $attempt -eq 3){break}
    Recover 'VC01' 'Windows Installer ocupado; nova tentativa sem interromper outros instaladores';Start-Sleep -Seconds 15
   }
   if($r.Code -eq 3010){throw 'Visual C++ instalado. Reinicie o Windows e execute novamente.'}; if($r.Code -notin @(0,1638)){throw "Instalação do Visual C++ falhou: $($r.Code)."}
   $vc=Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64' -ErrorAction SilentlyContinue
   if(-not $vc -or $vc.Installed -ne 1){throw 'Runtime Visual C++ x64 não confirmado no registro após instalação.'}
  }
}
function PhpInfo {
 $r=Run $php '-r "echo PHP_VERSION;"'; RequireOK $r 'PHP'; return [version](([regex]::Match($r.Out,'\d+\.\d+\.\d+')).Value)
}
function Modules { $r=Run $php '-m'; RequireOK $r 'Extensões PHP'; return @($r.Out -split '\r?\n' | ForEach-Object {$_.Trim().ToLowerInvariant()}) }
function GetListeners {
 # Use the Windows TCP table directly; netstat is a fallback when the CIM provider
 # is unavailable or returns incomplete results. Localized state names are not used.
 $rows=@()
 try {
  $rows=@(Get-NetTCPConnection -State Listen -ErrorAction Stop | ForEach-Object {
   [pscustomobject]@{Port=[int]$_.LocalPort;Address=[string]$_.LocalAddress;ProcessId=[int]$_.OwningProcess}
  })
 } catch {}
 try {
  $lines=& "$env:SystemRoot\System32\netstat.exe" -ano
  foreach($line in $lines){
   if($line -match '^\s*TCP\s+(\S+):(\d+)\s+(?:0\.0\.0\.0|\[::\]|\*):0\s+\S+\s+(\d+)\s*$'){
    $rows += [pscustomobject]@{Port=[int]$Matches[2];Address=$Matches[1];ProcessId=[int]$Matches[3]}
   }
  }
 } catch {if(-not $rows.Count){Log "Falha ao consultar netstat: $_"}}
 return @($rows | Sort-Object Port,ProcessId,Address -Unique)
}
function ProcessPath([int]$processId){
 try {$p=Get-Process -Id $processId -ErrorAction Stop; if($p.Path){return [string]$p.Path}}catch{}
 try {$p=Get-CimInstance Win32_Process -Filter "ProcessId=$processId" -ErrorAction Stop; if($p.ExecutablePath){return [string]$p.ExecutablePath}}catch{}
 return ''
}
function ServerProcesses([string]$exe){
 $name=[IO.Path]::GetFileNameWithoutExtension($exe)
 return @(Get-Process -Name $name -ErrorAction SilentlyContinue | Where-Object {(ProcessPath $_.Id) -eq $exe})
}
function OwnedListeners([string]$exe){
 $serverIds=@(ServerProcesses $exe | Select-Object -ExpandProperty Id)
 if(-not $serverIds.Count){return @()}
 return @(GetListeners | Where-Object {$serverIds -contains $_.ProcessId})
}
function LogPort([int]$port){
 $rows=@(GetListeners | Where-Object Port -eq $port)
 if(-not $rows.Count){Log "Porta ${port}: nenhum listener identificado.";return}
 foreach($r in $rows){$path=ProcessPath $r.ProcessId;Log "Porta $port endereço=$($r.Address) PID=$($r.ProcessId) executável=$path"}
}
function LogTail([string]$path){
 if(Test-Path -LiteralPath $path -PathType Leaf){try{Log "Últimas linhas de $path";Get-Content -LiteralPath $path -Tail 25 -ErrorAction Stop | ForEach-Object {Log $_}}catch{Log "Não foi possível ler ${path}: $_"}}
}
function StartLocal([string]$exe,[string]$processArguments,[string]$wd){
 $name=[IO.Path]::GetFileNameWithoutExtension($exe)
 $startParams=@{FilePath=$exe; WorkingDirectory=$wd; WindowStyle='Hidden'; ErrorAction='Stop'; PassThru=$true; RedirectStandardOutput=(Join-Path $RunDir "$name.stdout.log"); RedirectStandardError=(Join-Path $RunDir "$name.stderr.log")}
 if(-not [string]::IsNullOrWhiteSpace($processArguments)){$startParams.ArgumentList=$processArguments}
 Log "Iniciando servidor: $exe $processArguments"
 $p=Start-Process @startParams
 Log "Processo iniciado: PID $($p.Id)"
 return $p
}
function GetLocalService([string]$exe){
 $escaped=[regex]::Escape($exe)
 return @(Get-CimInstance Win32_Service -ErrorAction Stop | Where-Object {$_.PathName -match ('(?i)^\s*"?'+$escaped+'(?:"|\s|$)')})
}
function StopLocalApache([string]$exe,[switch]$Quiet){
 $services=@(GetLocalService $exe | Where-Object State -eq 'Running')
 if($services.Count -gt 1){throw 'Mais de um serviço Apache local identificado; encerramento automático recusado.'}
 $running=@(ServerProcesses $exe)
 if(-not $running.Count){return}
 $script:apacheStopped=$true
 if($Quiet){Log 'Parando Apache para aplicar/validar a configuração.'}else{Recover 'AP01' 'Parando o Apache identificado do XAMPP para liberar arquivos e portas'}
 if($services.Count -eq 1){
  try{Stop-Service -Name $services[0].Name -Force -ErrorAction Stop}catch{Log "Parada normal do serviço Apache falhou: $_"}
 }else{
  $foreignDefault=@(Get-CimInstance Win32_Service -ErrorAction Stop | Where-Object {$_.Name -in @('Apache2.4','Apache2.5','Apache2','Apache') -and $_.PathName -notmatch ('(?i)^\s*"?'+[regex]::Escape($exe)+'(?:"|\s|$)')})
  if(-not $foreignDefault.Count){try{$r=Run $exe '-k shutdown -d C:/xampp/apache -f conf/httpd.conf' "$root\apache" 15;Log "Apache shutdown: $($r.Code)"}catch{Log "Shutdown Apache: $_"}}
  else{Log 'Serviço Apache padrão de outra instalação detectado; shutdown genérico não será usado.'}
 }
 for($i=0;$i -lt 15;$i++){if(-not @(ServerProcesses $exe).Count){return};Start-Sleep -Seconds 1}
 # The user authorized ending processes that block this initial installation.
 # Only terminate httpd.exe whose executable path exactly matches this XAMPP.
 foreach($proc in @(ServerProcesses $exe)){
  if((ProcessPath $proc.Id) -eq $exe){Log "Encerrando Apache XAMPP travado PID $($proc.Id), caminho validado: $exe";Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue}
 }
 Start-Sleep -Seconds 2
 if(@(ServerProcesses $exe).Count){throw 'Apache do XAMPP não encerrou após tentativa normal e forçada.'}
}
function StartLocalServer([string]$exe,[string]$arguments,[string]$wd){
 if(@(ServerProcesses $exe).Count){return}
 $svcs=@(GetLocalService $exe)
 if($svcs.Count -gt 1){throw "Mais de um serviço registrado para $exe."}
 if($svcs.Count -eq 1){Log "Iniciando serviço $($svcs[0].Name)";Start-Service -Name $svcs[0].Name -ErrorAction Stop;return}
 $null=StartLocal $exe $arguments $wd
}
function TryAlternateApachePort([string]$exe){
 if(-not ($AllowPortChange -or $script:freshXampp)){Log 'Alteração automática de porta não autorizada.';return $false}
 if(@(ServerProcesses $exe).Count){return $false}
 $conf="$root\apache\conf\httpd.conf"; $text=[IO.File]::ReadAllText($conf)
 if([regex]::Matches($text,'(?im)^\s*Listen\s+80\s*(?:#.*)?$').Count -ne 1 -or [regex]::Matches($text,'(?im)^\s*Listen\s+[^\r\n]+').Count -ne 1){Log 'Listen personalizado; não será alterado.';return $false}
 if($text -match '(?im)^\s*Include(?:Optional)?\s+[^\r\n]*httpd-vhosts\.conf'){Log 'Virtual hosts ativos; alteração automática recusada.';return $false}
 if(@(GetListeners | Where-Object Port -eq 80).Count -eq 0){return $false}
 $port=0
 foreach($candidate in @(8080,8081,8888)){if(-not @(GetListeners | Where-Object Port -eq $candidate).Count){$port=$candidate;break}}
 if(-not $port){return $false}
 Recover 'AP02' "Porta 80 ocupada; tentando porta HTTP $port com backup"
 $script:portBackup=Join-Path $RunDir 'httpd.conf.backup';Copy-Item -LiteralPath $conf -Destination $script:portBackup
 $new=[regex]::Replace($text,'(?im)^(\s*Listen\s+)80(\s*(?:#.*)?)$',('${1}'+$port+'${2}'))
 $new=[regex]::Replace($new,'(?im)^(\s*ServerName\s+localhost:)80(\s*(?:#.*)?)$',('${1}'+$port+'${2}'))
 [IO.File]::WriteAllText($conf,$new,(New-Object Text.UTF8Encoding($false)))
 $r=Run $exe '-t -d C:/xampp/apache -f conf/httpd.conf' "$root\apache"
 if($r.Code -ne 0){Copy-Item -LiteralPath $script:portBackup -Destination $conf -Force;$script:portBackup=$null;return $false}
 Log "Porta HTTP alternativa configurada: $port. Nenhum processo externo encerrado."
 return $true
}
function FindApacheHttp([string]$exe,[string]$probeName,[string]$token,[int]$seconds=45){
 $watch=[Diagnostics.Stopwatch]::StartNew(); $seen=@{}
 do {
  $ports=@(OwnedListeners $exe | Select-Object -ExpandProperty Port -Unique | Sort-Object @{Expression={if($_ -eq 80){0}elseif($_ -eq 8080){1}elseif($_ -eq 443){3}else{2}}}, @{Expression={$_}})
  foreach($port in $ports){
   if(-not $seen.ContainsKey($port)){$seen[$port]=$true;Log "Apache identificado escutando na porta $port.";LogPort $port}
   foreach($hostName in @('localhost','127.0.0.1')){
    $base="http://${hostName}:$port"
    try {
     $info=Invoke-RestMethod "$base/$probeName" -TimeoutSec 3 -MaximumRedirection 0 -ErrorAction Stop
     if($info.token -eq $token){return @{Base=$base;Port=$port;Info=$info}}
    } catch {if(-not $seen.ContainsKey($base)){$seen[$base]=$true;Log "Teste HTTP em ${base}: $($_.Exception.Message)"}}
   }
  }
  if($watch.Elapsed.TotalSeconds -ge $seconds){break}
  Start-Sleep -Seconds 2
 } while($true)
 return $null
}
function WaitOwnedPort([int]$port,[string]$exe,[int]$seconds=45){
 $watch=[Diagnostics.Stopwatch]::StartNew()
 do {
  if(@(OwnedListeners $exe | Where-Object Port -eq $port).Count){return $true}
  if($watch.Elapsed.TotalSeconds -ge $seconds){break}
  Start-Sleep -Seconds 2
 } while($true)
 return $false
}
function StopConflictingDatabase([string]$xamppExe,[int]$port=3306){
 $rows=@(GetListeners | Where-Object Port -eq $port | Sort-Object ProcessId -Unique)
 foreach($row in $rows){
  $path=ProcessPath $row.ProcessId
  if($path -and $path.Equals($xamppExe,[StringComparison]::OrdinalIgnoreCase)){continue}
  if(-not $path -or $path -notmatch '(?i)\\(mysqld|mariadbd)\.exe$'){
   LogPort $port
   throw "Porta $port ocupada por processo não identificado como MySQL/MariaDB ($path). Não é seguro encerrá-lo automaticamente."
  }
  Recover 'DB02' "Liberando porta ${port}: encerrando servidor MySQL/MariaDB conflitante identificado ($path)"
  $services=@(Get-CimInstance Win32_Service -ErrorAction Stop | Where-Object {[int]$_.ProcessId -eq $row.ProcessId})
  foreach($svc in $services){
   Log "Parando serviço de banco conflitante: $($svc.Name) | $($svc.PathName)"
   try{Stop-Service -Name $svc.Name -Force -ErrorAction Stop}catch{Log "Stop-Service $($svc.Name): $_"}
  }
  for($i=0;$i -lt 12;$i++){
   if(-not (Get-Process -Id $row.ProcessId -ErrorAction SilentlyContinue)){break}
   Start-Sleep -Seconds 1
  }
  if(Get-Process -Id $row.ProcessId -ErrorAction SilentlyContinue){
   $currentPath=ProcessPath $row.ProcessId
   if($currentPath -and $currentPath -match '(?i)\\(mysqld|mariadbd)\.exe$'){
    Log "Servidor MySQL/MariaDB conflitante não encerrou normalmente; encerrando PID $($row.ProcessId), executável validado: $currentPath"
    Stop-Process -Id $row.ProcessId -Force -ErrorAction SilentlyContinue
   }
  }
 }
 $watch=[Diagnostics.Stopwatch]::StartNew()
 do{
  if(-not @(GetListeners | Where-Object Port -eq $port).Count){return $true}
  if($watch.Elapsed.TotalSeconds -ge 20){break}
  Start-Sleep -Seconds 1
 }while($true)
 LogPort $port
 throw "A porta $port continua ocupada após a tentativa de liberar o MySQL/MariaDB conflitante."
}
function CheckVendor([string]$dir){
 if(-not (Test-Path (Join-Path $dir 'application\vendor\autoload.php')) -or -not (Test-Path (Join-Path $dir 'composer.lock'))){return $false}
 # The script checks every locked production package and verifies that mPDF loads.
 $probe=Join-Path $RunDir 'vendor-check.php'
 @'
<?php
$root=$argv[1];
try {
 require $root.'/application/vendor/autoload.php';
 $lock=json_decode(file_get_contents($root.'/composer.lock'),true,512,JSON_THROW_ON_ERROR);
 foreach($lock['packages'] as $pkg) {
  if (!\Composer\InstalledVersions::isInstalled($pkg['name']) || \Composer\InstalledVersions::getPrettyVersion($pkg['name']) !== $pkg['version']) {fwrite(STDERR,$pkg['name']." missing or wrong version\n");exit(2);}
 }
 if(!class_exists('Mpdf\\Mpdf')) exit(3);
 foreach($lock['packages'] as $pkg) {
  if(($pkg['type']??'')==='metapackage') continue;
  $path=\Composer\InstalledVersions::getInstallPath($pkg['name']);
  if(!$path || !is_dir($path)) {fwrite(STDERR,$pkg['name']." missing directory\n");exit(5);}
 }

 echo 'VENDOR_OK';
} catch(Throwable $e){fwrite(STDERR,$e->getMessage());exit(4);}
'@ | Set-Content -LiteralPath $probe -Encoding ASCII
 $r=Run $php ('"'+$probe+'" "'+$dir+'"'); return ($r.Code -eq 0 -and $r.Out -match 'VENDOR_OK')
}
function GetRelease {
 $headers=@{'User-Agent'='MaposSetup/1.0';'Accept'='application/vnd.github+json'}
 $rel=Invoke-RestMethod 'https://api.github.com/repos/RamonSilva20/mapos/releases/latest' -Headers $headers -TimeoutSec 60
 if($rel.tag_name -notmatch '^v\d+\.\d+\.\d+$' -or $rel.prerelease -or $rel.draft){throw 'Release estável semântica não encontrada no repositório oficial.'}
 $name="$($rel.tag_name)-release.zip"; $zip=@($rel.assets | Where-Object name -eq $name); $sha=@($rel.assets | Where-Object name -eq "$name.sha256")
 if($zip.Count -ne 1 -or $sha.Count -ne 1){throw 'Pacote completo ou SHA256 não encontrado na release oficial.'}
 foreach($asset in @($zip[0],$sha[0])){if($asset.browser_download_url -notlike 'https://github.com/RamonSilva20/mapos/releases/download/*'){throw 'URL de release inesperada.'}}
 $z=Join-Path $RunDir $name; $s="$z.sha256"
 GetFile $zip[0].browser_download_url $z 49 65 'MAPOS completo'; GetFile $sha[0].browser_download_url $s 65 66 'SHA256'
 $hash=[regex]::Match((Get-Content $s -Raw),'(?im)^[a-f0-9]{64}').Value
 if(-not $hash -or (Get-FileHash $z -Algorithm SHA256).Hash -ne $hash){throw 'SHA256 da release não confere.'}
 $dest=Join-Path $RunDir 'release'; Expand-Archive -LiteralPath $z -DestinationPath $dest
 if(-not (Test-Path (Join-Path $dest 'index.php')) -or -not (Test-Path (Join-Path $dest 'composer.json')) -or -not (Test-Path (Join-Path $dest 'composer.lock'))){throw 'A release oficial não contém os arquivos-base esperados do MAPOS.'}
 if(-not (CheckVendor $dest)){Log 'Release oficial baixada, mas vendor ausente/incompleto; será tentado Composer install --no-dev em pasta isolada.'}
 return $dest
}
function ComposerRepair {
 Stage 68 'Preparando Composer em pasta isolada...'
 $setup=Join-Path $RunDir 'composer-setup.php'; $sig=Join-Path $RunDir 'installer.sig'
 GetFile 'https://getcomposer.org/installer' $setup 68 69 'Composer'; GetFile 'https://composer.github.io/installer.sig' $sig 69 70 'assinatura Composer'
 if((Get-FileHash $setup -Algorithm SHA384).Hash -ne (Get-Content $sig -Raw).Trim()){throw 'SHA384 do instalador Composer não confere.'}
 RequireOK (Run $php ('"'+$setup+'" --quiet --install-dir="'+$RunDir+'" --filename=composer.phar')) 'Instalação do Composer portátil'
 $env:COMPOSER_MAX_PARALLEL_HTTP='1'; $env:COMPOSER_MAX_PARALLEL_PROCESSES='1'; $env:COMPOSER_NO_INTERACTION='1'; $env:COMPOSER_CACHE_DIR=Join-Path $RunDir 'composer-cache';$env:COMPOSER_HOME=Join-Path $RunDir 'composer-home'
 Remove-Item Env:COMPOSER_VENDOR_DIR -ErrorAction SilentlyContinue
 Remove-Item Env:COMPOSER -ErrorAction SilentlyContinue
 $lastError=''
 for($attempt=1;$attempt -le 3;$attempt++){
  $stage=Join-Path $RunDir "composer-project-$attempt"; New-Item -ItemType Directory -Path $stage -Force | Out-Null
  # Composer may execute project scripts and autoload rules; stage the complete release tree.
  Get-ChildItem -LiteralPath $site -Force | Copy-Item -Destination $stage -Recurse -Force
  $stagedVendor=Join-Path $stage 'application\vendor'
  if(Test-Path -LiteralPath $stagedVendor){Remove-Item -LiteralPath $stagedVendor -Recurse -Force}
  AssertWrite $stage
  if($attempt -eq 3){$env:COMPOSER_CACHE_DIR=Join-Path $RunDir 'composer-cache-retry'}
  $mode='--prefer-dist';if($attempt -eq 3 -and (Get-Command git.exe -ErrorAction SilentlyContinue)){$mode='--prefer-source'}
  Stage 72 "Instalando bibliotecas em pasta isolada ($attempt/3)..."
  try{
   $r=Run $php ('"'+$RunDir+'\composer.phar" install --no-dev '+$mode+' --no-interaction --no-progress') $stage
   RequireOK $r 'Composer'
   if(-not (CheckVendor $stage)){throw 'Bibliotecas geradas pelo Composer não passaram na validação.'}
   return $stage
  }catch{$lastError=$_.Exception.Message;Log "Composer tentativa ${attempt}: $lastError";if($attempt -lt 3){Recover 'CO01' 'Nova pasta temporária e download sequencial; preservando composer.lock';Start-Sleep -Seconds 3}}
 }
 throw "Composer não recuperado após três tentativas: $lastError"

}
try {
 try{$locked=$mutex.WaitOne(0)}catch [Threading.AbandonedMutexException]{$locked=$true}
 if(-not $locked){throw 'Outra instância do instalador está em execução.'}
 foreach($name in @('Windows x64','Visual C++ / XAMPP','Executor','PHP CLI','allow_url_fopen (web)','Dependências MAPOS / mPDF','Apache HTTP','PHP web','cURL','MySQLi','GD','zip','mbstring','dom','xml','zlib','iconv','json','openssl','fileinfo','/updates leitura e escrita (web)','MariaDB handshake','Banco mapos preparado','MAPOS HTTP','Pré-instalação / Próximo')){Check $name 'PENDENTE'}
 Stage 3 'Verificando Windows e XAMPP...'
 if(-not [Environment]::Is64BitOperatingSystem){throw 'Esta versão requer Windows de 64 bits.'}
 Check 'Windows x64' 'OK' 'Sistema 64 bits'
 $script:activeCheck='Visual C++ / XAMPP'
 EnsureRuntime
 $xamppComplete=(Test-Path "$root\xampp-control.exe") -and (Test-Path $php) -and (Test-Path $ini) -and (Test-Path "$root\apache\bin\httpd.exe") -and (Test-Path "$root\mysql\bin\mysqld.exe") -and (Test-Path "$root\htdocs")
 $xamppMarker=(Test-Path "$root\xampp-control.exe") -or (Test-Path "$root\uninstall.exe") -or (Test-Path "$root\readme_en.txt") -or ((Test-Path "$root\apache\bin\httpd.exe") -and (Test-Path "$root\mysql\bin\mysqld.exe"))
 $needFreshXampp=$false
 if(Test-Path $root){
  if(-not $xamppMarker){
   throw "A pasta $root existe, mas não foi reconhecida como uma instalação XAMPP. Remova ou renomeie essa pasta e execute novamente."
  }
  if(-not $xamppComplete){Log 'XAMPP detectado, mas incompleto; será reinstalado de forma limpa.';$needFreshXampp=$true}
  else{try{if((PhpInfo) -lt [version]'8.5.0'){Log 'PHP do XAMPP abaixo do requisito do MAPOS; será instalado XAMPP compatível.';$needFreshXampp=$true}}catch{Log "PHP do XAMPP não executou: $_. Será instalado XAMPP compatível.";$needFreshXampp=$true}}
 }else{$needFreshXampp=$true}
 if($needFreshXampp){
  $script:freshXampp=$true
  if(Test-Path $root){
   Stage 12 'Preparando reinstalação limpa do XAMPP...'
   $apacheOld="$root\apache\bin\httpd.exe"; $mysqlOld="$root\mysql\bin\mysqld.exe"
   if(Test-Path $apacheOld){try{StopLocalApache $apacheOld}catch{Log "Parada Apache antes da reinstalação: $_"}}
   foreach($proc in @(Get-Process -Name httpd -ErrorAction SilentlyContinue)){
    $procPath=ProcessPath $proc.Id
    if($procPath -and $procPath.Equals($apacheOld,[StringComparison]::OrdinalIgnoreCase)){
     Log "Encerrando Apache XAMPP que bloqueia a reinstalação: PID $($proc.Id) | $procPath"
     Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
   }
   # A reinstalação é limpa: encerra processos e serviços que executam de dentro do XAMPP.
   foreach($proc in @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)){
    if($proc.ExecutablePath -and $proc.ExecutablePath.StartsWith(($root+'\'),[StringComparison]::OrdinalIgnoreCase)){
     Log "Encerrando componente XAMPP para reinstalação limpa: PID $($proc.ProcessId) | $($proc.ExecutablePath)"
     Stop-Process -Id ([int]$proc.ProcessId) -Force -ErrorAction SilentlyContinue
    }
   }
   foreach($svc in @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object {$_.PathName -and $_.PathName -match ('(?i)'+[regex]::Escape($root)+'\\')})){
    try{if($svc.State -eq 'Running'){Stop-Service -Name $svc.Name -Force -ErrorAction SilentlyContinue}; & "$env:SystemRoot\System32\sc.exe" delete $svc.Name | Out-Null;Log "Serviço XAMPP removido para reinstalação: $($svc.Name)"}catch{Log "Não foi possível remover serviço $($svc.Name): $_"}
   }
   Start-Sleep -Seconds 2
   try{Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction Stop}catch{Start-Sleep -Seconds 2;Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction Stop}
  }
  $installer=Join-Path $RunDir 'xampp-installer.exe'
  GetFile 'https://downloads.sourceforge.net/project/xampp/XAMPP%20Windows/8.5.13/xampp-windows-x64-8.5.13-0-VS17-installer.exe' $installer 11 35 'XAMPP 8.5.13'
  $auth=Get-AuthenticodeSignature $installer; Log "Assinatura XAMPP: $($auth.Status)"
  if((Get-FileHash $installer -Algorithm SHA256).Hash -ne 'c23b29639715d3a9800dc86b0274f6cacc4b5114556f474a84f42d4cbba7e640'){throw 'SHA256 do instalador XAMPP não confere com o checksum fixado nesta versão do assistente.'}
  Stage 36 'Instalando XAMPP silenciosamente...'
  $r=Run $installer '--mode unattended --unattendedmodeui none --prefix C:\xampp'
  RequireOK $r 'XAMPP'
 }
 foreach($f in @($php,$ini,"$root\xampp-control.exe","$root\apache\bin\httpd.exe","$root\mysql\bin\mysqld.exe","$root\htdocs")){if(-not (Test-Path $f)){throw "XAMPP incompleto após instalação: $f"}}
 if((PhpInfo) -lt [version]'8.5.0'){throw 'O PHP instalado ainda não atende ao requisito mínimo 8.5.'}
 Check 'Visual C++ / XAMPP' 'OK' 'Arquivos básicos do XAMPP presentes; runtime PHP será testado'
 $script:activeCheck='Executor'
 Stage 40 'Validando PHP e extensões...'
 Log 'Autoteste do executor de processos (v1.0.0): verificando retorno zero e não zero.'
 try{$testOK=Run $php '-r "echo 12345; exit(0);"';RequireOK $testOK 'Autoteste PHP (exit 0)'}catch{
  $vc=Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64' -ErrorAction SilentlyContinue
  if($vc -and $vc.Installed -eq 1){throw}
  Recover 'VC01' 'PHP não executou e runtime x64 não está registrado; verificando runtime oficial'
  EnsureRuntime
  $testOK=Run $php '-r "echo 12345; exit(0);"';RequireOK $testOK 'Autoteste PHP (exit 0)'
 }
 if($testOK.Out.Trim() -ne '12345'){throw 'Autoteste PHP: saída inesperada.'}
 $testFail=Run $php '-r "exit(7);"'
 if($null -eq $testFail.Code -or $testFail.Code -ne 7){throw 'Autoteste PHP: retorno 7 não foi capturado corretamente.'}
 Log 'Autoteste OK: códigos 0 e 7 capturados corretamente.'
 Check 'Executor' 'OK' 'Códigos 0 e 7 confirmados'
 $script:activeCheck='PHP CLI'
 if((PhpInfo) -lt [version]'8.5.0'){throw 'O PHP do XAMPP continua abaixo do requisito mínimo 8.5 após a preparação.'}
 $cliVersion=(PhpInfo).ToString()
 $required=@('curl','gd','mysqli','zip','mbstring','dom','xml','zlib','iconv','json','openssl','fileinfo')
 $config=Run $php '-r "echo php_ini_loaded_file();"';RequireOK $config 'php.ini CLI'
 $cliIniMatches=($config.Out.Trim().Replace('/','\') -eq $ini)
 if(-not $cliIniMatches){Log "PHP CLI usa outro php.ini: $($config.Out.Trim()). Só serão feitas verificações se não for necessário editar."}
 $modules=Modules; $text=[IO.File]::ReadAllText($ini); $old=$text
 $need=@($required | Where-Object {$modules -notcontains $_})
 if($need.Count){
  Recover 'PHP01' ('Habilitando extensões: '+($need -join ', '))
  $extDir='extension_dir="C:/xampp/php/ext"'
  if($text -match '(?im)^\s*extension_dir\s*=.*$'){$text=[regex]::Replace($text,'(?im)^\s*extension_dir\s*=.*$',$extDir)}else{$text+="`r`n$extDir`r`n"}
 }
 foreach($ext in $required){if($modules -notcontains $ext){
  if(-not (Test-Path "$root\php\ext\php_$ext.dll")){throw "Extensão $ext indisponível no PHP atual."}
  $pat='(?im)^\s*;\s*extension\s*=\s*(?:php_)?'+[regex]::Escape($ext)+'(?:\.dll)?\s*(?:;[^\r\n]*)?$'
  $active='(?im)^\s*extension\s*=\s*"?(?:php_)?'+[regex]::Escape($ext)+'(?:\.dll)?"?\s*(?:;[^\r\n]*)?$'
  if($text -match $active){Log "Extensão $ext já declarada; testando após ajuste de extension_dir."}
  elseif($text -match $pat){$text=[regex]::Replace($text,$pat,"extension=$ext")}else{$text+="`r`nextension=$ext`r`n"}
 }}
 $fopen=Run $php '-r "echo ini_get(''allow_url_fopen'') ? 1 : 0;"'
 RequireOK $fopen 'allow_url_fopen CLI'
 if($fopen.Out.Trim() -ne '1'){
  Recover 'PHP02' 'Habilitando allow_url_fopen'
  if($text -match '(?im)^\s*;?\s*allow_url_fopen\s*=.*$'){$text=[regex]::Replace($text,'(?im)^\s*;?\s*allow_url_fopen\s*=.*$','allow_url_fopen=On')}else{$text+="`r`nallow_url_fopen=On`r`n"}
 }
 $changed=$text -ne $old
 if($changed -and -not $cliIniMatches){throw 'PHP CLI usa outro php.ini; alteração automática recusada.'}
 if($changed){Copy-Item $ini (Join-Path $RunDir 'php.ini.backup'); [IO.File]::WriteAllText($ini,$text,(New-Object Text.UTF8Encoding($false)))}
 try{
  $modules=Modules; $missing=@($required | Where-Object {$modules -notcontains $_}); if($missing.Count){throw ('Extensões ainda ausentes: '+($missing -join ', '))}
  $fopen=Run $php '-r "echo ini_get(''allow_url_fopen'') ? 1 : 0;"';RequireOK $fopen 'allow_url_fopen CLI';if($fopen.Out.Trim() -ne '1'){throw 'allow_url_fopen não habilitado.'}
 }catch{if($changed){Copy-Item -LiteralPath (Join-Path $RunDir 'php.ini.backup') -Destination $ini -Force;Log 'php.ini restaurado após teste CLI falhar.'};throw}
 Check 'PHP CLI' 'OK' ($cliVersion+'; extensões e allow_url_fopen validados')
 $script:activeCheck='Dependências MAPOS / mPDF'
 Stage 48 'Baixando e preparando instalação limpa do MAPOS...'
 # Always use the stable release asset published by the MAPOS maintainer, not a source snapshot.
 $release=GetRelease
 if(Test-Path -LiteralPath $site){
  AssertNotLink $site
  if(@(ServerProcesses "$root\apache\bin\httpd.exe").Count){StopLocalApache "$root\apache\bin\httpd.exe"}
  Recover 'MAPOS01' 'Removendo a pasta MAPOS anterior/parcial para iniciar uma instalação limpa'
  for($attempt=1;$attempt -le 3;$attempt++){
   try{Remove-Item -LiteralPath $site -Recurse -Force -ErrorAction Stop;break}
   catch{
    Log "Limpeza da pasta MAPOS tentativa ${attempt}/3: $_"
    if($attempt -eq 3){throw 'Não foi possível limpar C:\xampp\htdocs\mapos. Feche programas que estejam usando os arquivos e tente novamente.'}
    if(@(ServerProcesses "$root\apache\bin\httpd.exe").Count){StopLocalApache "$root\apache\bin\httpd.exe"}
    Start-Sleep -Seconds 2
   }
  }
 }
 Stage 79 'Instalando arquivos da release oficial do MAPOS...'
 Move-Item -LiteralPath $release -Destination $site -Force
 if(-not (CheckVendor $site)){
  Recover 'CO01' 'Dependências do pacote oficial ausentes/incompletas; executando composer install --no-dev em pasta isolada'
  $composerStage=ComposerRepair
  $vendor="$site\application\vendor"; $vendorNew=Join-Path $RunDir 'vendor-new'
  AssertNotLink $site;AssertNotLink "$site\application"
  try{AssertWrite "$site\application"}catch{GrantLocalModify "$site\application" ([Security.Principal.WindowsIdentity]::GetCurrent().User.Value);AssertWrite "$site\application"}
  Copy-Item -LiteralPath "$composerStage\application\vendor" -Destination $vendorNew -Recurse -Force
  if(Test-Path -LiteralPath $vendor){Remove-Item -LiteralPath $vendor -Recurse -Force}
  Move-Item -LiteralPath $vendorNew -Destination $vendor -Force
  if(-not (CheckVendor $site)){throw 'As dependências continuam inválidas após composer install --no-dev.'}
 }
 Check 'Dependências MAPOS / mPDF' 'OK' 'Pacotes de produção do lock, diretórios e classe mPDF validados'
 $script:activeCheck='Apache HTTP'
 Stage 85 'Verificando Apache e MariaDB...'
 $apache="$root\apache\bin\httpd.exe"; $mysql="$root\mysql\bin\mysqld.exe"
 RequireOK (Run $apache '-t -d C:/xampp/apache -f conf/httpd.conf' "$root\apache") 'Configuração Apache'
 LogPort 80; LogPort 8080
 $token=[guid]::NewGuid().ToString('N'); $probeName="maposcheck_$token.php"; $probe=Join-Path "$root\htdocs" $probeName
 @'
<?php
if(!in_array($_SERVER['REMOTE_ADDR'], ['127.0.0.1','::1','::ffff:127.0.0.1'],true)){http_response_code(403);exit;}
header('Content-Type: application/json');
$dir=__DIR__.'/mapos/updates';
$test=$dir.'/.maposcheck_'.bin2hex(random_bytes(12)).'.tmp';
$write=false;
if(is_dir($dir) && is_writable($dir)) {
 $h=@fopen($test,'x');
 if($h){$n=fwrite($h,'MAPOS');fclose($h);$write=($n===5 && @file_get_contents($test)==='MAPOS');$write=@unlink($test) && $write;}
}
echo json_encode(['token'=>substr(basename(__FILE__,'.php'),11),'version'=>PHP_VERSION,'extensions'=>get_loaded_extensions(),'allow_url_fopen'=>(bool)ini_get('allow_url_fopen'),'updates_writable'=>$write,'ini'=>php_ini_loaded_file()]);
'@ | Set-Content -LiteralPath $probe -Encoding ASCII
 try {
  if($changed -and @(ServerProcesses $apache).Count){StopLocalApache $apache}
  $http=$null
  for($attempt=1;$attempt -le 2;$attempt++){
   try{StartLocalServer $apache '-d C:/xampp/apache -f conf/httpd.conf' "$root\apache"}catch{Log "Inicialização Apache: $_"}
   Stage 87 "Aguardando Apache e identificando porta HTTP ($attempt/2)..."
   $http=FindApacheHttp $apache $probeName $token 45
   if($http){break}
   LogPort 80;LogPort 8080;LogPort 443
   LogTail "$root\apache\logs\error.log";LogTail (Join-Path $RunDir 'httpd.stderr.log')
   if($attempt -eq 1){
    if(@(ServerProcesses $apache).Count){StopLocalApache $apache}
    $null=TryAlternateApachePort $apache
    Recover 'AP03' 'Nova tentativa de inicialização do Apache'
   }
  }
  if(-not $http){throw 'Apache não respondeu ao teste HTTP/PHP local. Consulte AP01–AP03 no guia. Consulte o processo e a porta registrados no log.'}
  $base=$http.Base; $info=$http.Info
  Check 'Apache HTTP' 'OK' $base
  $script:activeCheck='PHP web'
  $missing=@($required | Where-Object {$info.extensions -notcontains $_})
  if([version]$info.version -lt [version]'8.5.0' -or -not $info.allow_url_fopen -or $missing.Count){
   Recover 'PHP03' 'PHP web divergente; reiniciando Apache e repetindo teste'
   StopLocalApache $apache;StartLocalServer $apache '-d C:/xampp/apache -f conf/httpd.conf' "$root\apache"
   $http=FindApacheHttp $apache $probeName $token 45
   if(-not $http){throw 'Apache não voltou após reiniciar.'}
   $base=$http.Base;$info=$http.Info;$missing=@($required | Where-Object {$info.extensions -notcontains $_})
  }
  if([version]$info.version -lt [version]'8.5.0'){Check 'PHP web' 'FALHA' $info.version;throw 'PHP web inferior a 8.5.'}
  Check 'PHP web' 'OK' ("$($info.version) | $($info.ini)")
  if(-not $info.allow_url_fopen){Check 'allow_url_fopen (web)' 'FALHA';throw 'allow_url_fopen permanece desabilitado no PHP web.'}
  Check 'allow_url_fopen (web)' 'OK' 'On'
  foreach($ext in $required){if($missing -contains $ext){Check $ext 'FALHA' 'Off'}else{Check $ext 'OK' 'On'}}
  if($missing.Count){throw ('Extensões ausentes no Apache: '+($missing -join ', ')+'. Confira o php.ini web registrado.')}
  $script:activeCheck='/updates leitura e escrita (web)'
  if(-not $info.updates_writable){
   Recover 'ACL01' 'Verificando leitura e escrita de /updates'
   $updates="$site\updates"
   AssertNotLink $site
   if(-not (Test-Path -LiteralPath $updates)){New-Item -ItemType Directory -Path $updates | Out-Null}
   AssertNotLink $updates
   # Use verified process identity rather than Everyone or broad recursive grants.
   $apacheIds=@(ServerProcesses $apache | Select-Object -ExpandProperty Id)
   $sids=@(foreach($id in $apacheIds){$proc=Get-CimInstance Win32_Process -Filter "ProcessId=$id" -ErrorAction Stop;$owner=Invoke-CimMethod -InputObject $proc -MethodName GetOwnerSid -ErrorAction Stop;if($owner.ReturnValue -eq 0 -and $owner.Sid){$owner.Sid}})
   $sids=@($sids | Sort-Object -Unique)
   if(-not $sids.Count){throw 'Não foi possível identificar a conta do Apache para corrigir /updates.'}
   foreach($sid in $sids){GrantLocalModify $updates $sid}
   $http=FindApacheHttp $apache $probeName $token 15
   if(-not $http -or -not $http.Info.updates_writable){Check '/updates leitura e escrita (web)' 'FALHA';throw 'Apache ainda não consegue gravar em /updates.'}
  }
  Check '/updates leitura e escrita (web)' 'OK' 'Arquivo temporário criado, lido e removido pelo PHP web'
  $script:apacheStopped=$false

 } finally {Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue}
 $script:activeCheck='MariaDB handshake'
 Stage 91 'Verificando MariaDB na porta 3306...'
 if(-not @(OwnedListeners $mysql | Where-Object Port -eq 3306).Count){StopConflictingDatabase $mysql 3306}
 for($attempt=1;$attempt -le 2;$attempt++){
  if(@(OwnedListeners $mysql | Where-Object Port -eq 3306).Count){break}
  try{StartLocalServer $mysql '--defaults-file=C:/xampp/mysql/bin/my.ini --standalone' "$root\mysql\bin"}catch{Log "Inicialização MariaDB: $_"}
  if(WaitOwnedPort 3306 $mysql 45){break}
  LogPort 3306;LogTail (Join-Path $RunDir 'mysqld.stderr.log');LogTail "$root\mysql\data\mysql_error.log"
  if($attempt -eq 2){throw 'MariaDB não ficou disponível na porta 3306. Consulte DB01; nenhum dado ou processo de banco foi removido.'}
  Recover 'DB01' 'Reverificando serviço MariaDB sem encerramento forçado'
 }

 $db=New-Object Net.Sockets.TcpClient
 try{ $db.Connect('127.0.0.1',3306);$db.ReceiveTimeout=5000;$stream=$db.GetStream();$packet=New-Object byte[] 5;$read=0;while($read -lt 5){$n=$stream.Read($packet,$read,5-$read);if($n -le 0){throw 'MariaDB encerrou a conexão.'};$read+=$n};if($packet[4] -ne 10){throw 'MariaDB não retornou o protocolo de conexão esperado.'};Log 'Handshake MariaDB OK (sem autenticação).' }finally{$db.Close()}
 Check 'MariaDB handshake' 'OK' 'Protocolo 10; conexão TCP confirmada'
 $script:activeCheck='Banco mapos preparado'
 Stage 94 'Preparando banco de dados inicial do MAPOS...'
 $mysqlCli="$root\mysql\bin\mysql.exe"
 if(-not (Test-Path $mysqlCli)){throw 'Cliente mysql.exe não encontrado no XAMPP.'}
 # Initial-install workflow: recreate only the MAPOS schema, as the official Windows installer does for a new setup.
 $sql='DROP DATABASE IF EXISTS `mapos`; CREATE DATABASE `mapos` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;'
 $dbCreate=Run $mysqlCli ('--protocol=tcp -h 127.0.0.1 -P 3306 -u root -e "'+$sql+'"') "$root\mysql\bin" 120
 if($dbCreate.Code -ne 0){throw 'Não foi possível preparar o banco mapos com o usuário root sem senha. Confira a autenticação local do MariaDB/XAMPP e o log.'}
 $dbVerify=Run $mysqlCli '-N -B --protocol=tcp -h 127.0.0.1 -P 3306 -u root -e "SELECT COUNT(*) FROM information_schema.SCHEMATA WHERE SCHEMA_NAME = ''mapos'';"' "$root\mysql\bin" 60
 RequireOK $dbVerify 'Validação do banco mapos'
 if($dbVerify.Out.Trim() -ne '1'){throw 'O banco mapos não foi encontrado após a criação.'}
 Check 'Banco mapos preparado' 'OK' 'Banco mapos recriado vazio para a instalação inicial; host localhost, usuário root, senha em branco'
 $script:activeCheck='MAPOS HTTP'
 Stage 97 'Verificando resposta HTTP do MAPOS...'
 $maposUrl="$base/mapos/"
 $web=$null
 for($attempt=1;$attempt -le 2;$attempt++){
  try{$web=Invoke-WebRequest $maposUrl -UseBasicParsing -TimeoutSec 30 -MaximumRedirection 5;break}catch{if($attempt -eq 2){throw};Recover 'WEB01' 'Repetindo teste HTTP do MAPOS';Start-Sleep -Seconds 3}
 }
 if($web.StatusCode -ne 200 -or $web.Content -match '(?i)dependências ausentes|não encontrou as dependências|fatal error|database error|uncaught exception|unable to connect to your database'){throw 'O MAPOS respondeu com erro. Consulte o log e a página local.'}
 $url=$web.BaseResponse.ResponseUri.AbsoluteUri; if(([uri]$url).Host -notin @('localhost','127.0.0.1','::1')){throw 'MAPOS redirecionou para um endereço externo; confira a configuração local.'}; Log "HTTP $($web.StatusCode) - $url"
 Check 'MAPOS HTTP' 'OK' $url
 $script:activeCheck='Pré-instalação / Próximo'
 if($url -match '/install(?:/|$)' -or $web.Content -match '(?i)data-proxima'){
  # Current official installer uses a data-proxima button, disabled if any precheck fails.
  $buttons=@([regex]::Matches($web.Content,'(?is)<button\b[^>]*\bdata-proxima\b[^>]*>') | ForEach-Object {$_.Value})
  if($buttons.Count -ne 1){Check 'Pré-instalação / Próximo' 'FALHA' 'Botão oficial não identificado de forma inequívoca';throw 'Não foi possível comprovar o botão Próximo do instalador. Confira a tela e o log.'}
  if($buttons[0] -match '(?i)\sdisabled(?:\s|=|>)'){Check 'Pré-instalação / Próximo' 'FALHA' 'Botão desabilitado';throw 'O instalador ainda não liberou Próximo. Confira os requisitos da página.'}
  Check 'Pré-instalação / Próximo' 'OK' 'Botão data-proxima habilitado no HTML oficial'
  $message='Pré-instalação concluída!';$detail='Ambiente validado, banco mapos criado e botão Próximo liberado. Conclua o cadastro do administrador no instalador oficial.'
 }
 elseif($url -match '/login' -or ($web.Content -match '(?i)MAP.?OS' -and $web.Content -match '(?i)type\s*=\s*["'']password')){
  Check 'Pré-instalação / Próximo' 'N/A' 'Tela de acesso detectada; instalação existente'
  $message='MAPOS respondeu com tela de acesso!';$detail='Ambiente validado; entre com suas credenciais para testar o sistema.'
 }
 else{Check 'Pré-instalação / Próximo' 'FALHA' 'Página não reconhecida';throw 'MAPOS respondeu, mas a tela de instalação ou login não foi identificada.'}

 Set-Content -LiteralPath (Join-Path $RunDir 'mapos-url.txt') -Value $maposUrl -Encoding ASCII
 Check 'Resultado' 'OK' $message
 $script:portCommitted=$true
 $script:completed=$true
 Stage 100 $message 'ok' $detail
} catch {
 Log ($_ | Out-String)
 if($script:checks.Contains($script:activeCheck) -and $script:checks[$script:activeCheck].status -eq 'PENDENTE'){Check $script:activeCheck 'FALHA' $_.Exception.Message}
 Check 'Resultado' 'FALHA' $_.Exception.Message
 Stage $script:pct ('Falha: '+$_.Exception.Message) 'error' 'Consulte o relatório, o log e o guia de correções. Esta rotina é de instalação inicial limpa e recria o banco mapos.'
 exit 1
} finally {
 if($locked){
  try{
   if($script:portBackup -and -not $script:portCommitted){
    StopLocalApache "$root\apache\bin\httpd.exe" -Quiet
    Copy-Item -LiteralPath $script:portBackup -Destination "$root\apache\conf\httpd.conf" -Force
    Log 'httpd.conf restaurado após falha da porta alternativa.'
   }
   if($script:apacheStopped){StartLocalServer "$root\apache\bin\httpd.exe" '-d C:/xampp/apache -f conf/httpd.conf' "$root\apache";Log 'Tentativa de restaurar Apache após reparo.'}
  }catch{Log "Falha ao restaurar Apache: $_"}
  $mutex.ReleaseMutex()
 }
 $mutex.Dispose()
}
