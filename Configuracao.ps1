# Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
# SPDX-License-Identifier: Apache-2.0
# Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
# https://www.apache.org/licenses/LICENSE-2.0
# Adaptacao das instrucoes da etapa 8 do install.bat do MAPOS.
# MAPOS: Copyright 2024 Ramon Silva; instalador oficial: Bruno Barreto e Leonardo Bernardi.
# Fonte: https://github.com/RamonSilva20/mapos/blob/master/install.bat
# Alteracoes: interface grafica, texto introdutorio, secoes, URL e finalizacao.
param([string]$MaposUrl='http://localhost/mapos/',[Windows.Forms.Form]$Owner)
$ErrorActionPreference='Stop'
# A porta HTTP padrão 80 fica implícita; portas alternativas são preservadas.
if($MaposUrl -match '^http://localhost:80/mapos/$'){$MaposUrl='http://localhost/mapos/'}
if($MaposUrl -notmatch '^http://(?:127\.0\.0\.1|localhost)(?::[0-9]{1,5})?/mapos/$'){throw 'Endereço local inválido.'}
$dialog=New-Object Windows.Forms.Form
$dialog.Text='MAPOS | Configuração final'
$dialog.ClientSize=[Drawing.Size]::new(650,636)
$dialog.StartPosition='CenterParent';$dialog.FormBorderStyle='FixedDialog';$dialog.MaximizeBox=$false;$dialog.MinimizeBox=$false
$dialog.BackColor=[Drawing.Color]::FromArgb(18,25,38)
$dialog.Font=[Drawing.Font]::new('Segoe UI',[single]10)
function New-ConfigLabel($value,$x,$y,$w,$h,$size,$color,[bool]$bold=$false){
 $l=New-Object Windows.Forms.Label;$l.Text=$value;$l.SetBounds($x,$y,$w,$h)
 $style=[Drawing.FontStyle]::Regular;if($bold){$style=[Drawing.FontStyle]::Bold}
 $l.Font=[Drawing.Font]::new('Segoe UI',[single]$size,$style);$l.ForeColor=[Drawing.ColorTranslator]::FromHtml($color)
 $dialog.Controls.Add($l);return $l
}
function New-ConfigButton($value,$x,$y,$w){
 $b=New-Object Windows.Forms.Button;$b.Text=$value;$b.SetBounds($x,$y,$w,40);$b.FlatStyle='Flat';$b.BackColor=[Drawing.Color]::FromArgb(38,54,77);$b.ForeColor=[Drawing.Color]::White;$dialog.Controls.Add($b);return $b
}
$null=New-ConfigLabel 'MAPOS  /  SETUP ASSISTANT' 28 18 590 25 10 '#82B8FF'
$null=New-ConfigLabel 'Configurando MAPOS...' 28 46 590 40 23 '#FFFFFF' $true
$null=New-ConfigLabel 'Insira os dados abaixo:' 30 94 590 28 13 '#FFFFFF' $true
# A URL e os dados são instruções em texto comum; só o botão Abrir MAPOS navega.
$null=New-ConfigLabel 'BANCO DE DADOS' 30 130 590 24 10 '#82B8FF' $true
$null=New-ConfigLabel "Host: localhost`r`nUsuário: root`r`nSenha: `"Em Branco`"`r`nBanco de dados: mapos" 30 156 590 88 11 '#FFFFFF'
$null=New-ConfigLabel 'CONTA DO ADMINISTRADOR' 30 248 590 24 10 '#82B8FF' $true
$null=New-ConfigLabel "Nome: digite seu nome completo`r`nE-mail: informe seu e-mail para login`r`nSenha: insira sua senha para acesso" 30 274 590 72 11 '#FFFFFF'
$null=New-ConfigLabel ('URL: '+$MaposUrl) 30 354 590 25 11 '#FFFFFF'
$null=New-ConfigLabel 'Conclua a configuração no navegador. Depois, exclua a pasta do instalador:' 30 387 590 42 10 '#A8B7CA'
$null=New-ConfigLabel 'C:\xampp\htdocs\mapos\install' 30 428 590 24 11 '#FFC266' $true
$confirm=New-Object Windows.Forms.CheckBox;$confirm.Text='Concluí a instalação oficial do MAPOS no navegador.';$confirm.SetBounds(30,459,590,30);$confirm.ForeColor=[Drawing.Color]::White;$dialog.Controls.Add($confirm)
$browser=New-ConfigButton 'Abrir MAPOS' 30 501 185;$browser.BackColor=[Drawing.Color]::FromArgb(29,91,171)
$delete=New-ConfigButton 'Excluir pasta install' 225 501 240;$delete.Enabled=$false
$close=New-ConfigButton 'Fechar' 475 501 145
# Link de autoria: URL fixa, sem alterar a instalação nem o estado da janela.
$githubLink = New-Object Windows.Forms.LinkLabel
$githubLink.Text = 'Desenvolvido por Junior Lopes'
$githubLink.LinkArea = [Windows.Forms.LinkArea]::new(('Desenvolvido por ').Length, ('Junior Lopes').Length)
$githubLink.SetBounds(30,587,590,22)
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
$dialog.Controls.Add($githubLink)
$resultLabel=New-ConfigLabel '' 30 546 590 26 9 '#A8B7CA'
$dialog.Tag=$null
$confirm.Add_CheckedChanged({$delete.Enabled=$confirm.Checked -and ($null -eq $dialog.Tag)})
$browser.Add_Click({try{Start-Process $MaposUrl -ErrorAction Stop}catch{[void][Windows.Forms.MessageBox]::Show($dialog,$_.Exception.Message,'Abrir MAPOS')}})
# Fechar solicita o encerramento do aplicativo apos o retorno do dialogo modal.
$close.Add_Click({$dialog.DialogResult=[Windows.Forms.DialogResult]::OK})
$delete.Add_Click({
 if(-not $confirm.Checked){return}
 $answer=[Windows.Forms.MessageBox]::Show($dialog,"Excluir definitivamente apenas a pasta C:\xampp\htdocs\mapos\install?`r`nFaça isso somente depois de finalizar a configuração oficial.",'Confirmar exclusão',[Windows.Forms.MessageBoxButtons]::YesNo,[Windows.Forms.MessageBoxIcon]::Warning,[Windows.Forms.MessageBoxDefaultButton]::Button2)
 if($answer -ne [Windows.Forms.DialogResult]::Yes){return}
 $delete.Enabled=$false;$confirm.Enabled=$false;$dialog.UseWaitCursor=$true
 try{
  $result=& (Join-Path $PSScriptRoot 'Finalizar.ps1') -Confirmed
  if($result.Status -eq 'OK'){
   $dialog.Tag=$result;$resultLabel.Text='Limpeza concluída.';$resultLabel.ForeColor=[Drawing.ColorTranslator]::FromHtml('#4ADE80')
   [void][Windows.Forms.MessageBox]::Show($dialog,$result.Message,'MAPOS',[Windows.Forms.MessageBoxButtons]::OK,[Windows.Forms.MessageBoxIcon]::Information)
  }else{
   $resultLabel.Text='Limpeza pendente. Conclua a configuração e tente novamente.'
   [void][Windows.Forms.MessageBox]::Show($dialog,$result.Message,'Finalização pendente',[Windows.Forms.MessageBoxButtons]::OK,[Windows.Forms.MessageBoxIcon]::Information)
  }
 }catch{[void][Windows.Forms.MessageBox]::Show($dialog,$_.Exception.Message,'Finalização pendente')}
 finally{$dialog.UseWaitCursor=$false;$confirm.Enabled=($null -eq $dialog.Tag);$delete.Enabled=$confirm.Enabled -and $confirm.Checked}
})
try{
 $dialogResult=$dialog.ShowDialog($Owner)
 if($dialogResult -eq [Windows.Forms.DialogResult]::OK){return [pscustomobject]@{Status='CloseApplication'}}
 return $dialog.Tag
}finally{$dialog.Dispose()}
