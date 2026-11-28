# Copyright 2026 Junior Lopes (MAPOS Setup Assistant; codigo proprio e alteracoes)
# SPDX-License-Identifier: Apache-2.0
# Licensed under the Apache License, Version 2.0; see LICENSE and NOTICE.
# https://www.apache.org/licenses/LICENSE-2.0
# Aviso de instalação limpa. Retorna somente $true ou $false.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$warning = New-Object Windows.Forms.Form
$warning.Text = 'MAPOS | Aviso importante'
$warning.ClientSize = [Drawing.Size]::new(650,584)
$warning.StartPosition = 'CenterScreen'
$warning.FormBorderStyle = 'FixedDialog'
$warning.MaximizeBox = $false
$warning.MinimizeBox = $false
$warning.BackColor = [Drawing.Color]::FromArgb(18,25,38)
$warning.Font = [Drawing.Font]::new('Segoe UI',[single]10)
$warning.AutoScaleMode = [Windows.Forms.AutoScaleMode]::Dpi

function Add-WarningLabel($message,$x,$y,$width,$height,$size,$color,$isBold=$false) {
    $label = New-Object Windows.Forms.Label
    $label.Text = $message
    $label.SetBounds($x,$y,$width,$height)
    $style = [Drawing.FontStyle]::Regular
    if ($isBold) { $style = [Drawing.FontStyle]::Bold }
    $label.Font = [Drawing.Font]::new('Segoe UI',[single]$size,$style)
    $label.ForeColor = [Drawing.ColorTranslator]::FromHtml($color)
    $label.UseMnemonic = $false
    $warning.Controls.Add($label)
    return $label
}
function Add-WarningButton($message,$x,$y,$width,$background,$foreground) {
    $button = New-Object Windows.Forms.Button
    $button.Text = $message
    $button.SetBounds($x,$y,$width,42)
    $button.FlatStyle = 'Flat'
    $button.FlatAppearance.BorderSize = 0
    $button.BackColor = [Drawing.ColorTranslator]::FromHtml($background)
    $button.ForeColor = [Drawing.ColorTranslator]::FromHtml($foreground)
    $button.Font = [Drawing.Font]::new('Segoe UI',[single]10,[Drawing.FontStyle]::Bold)
    $warning.Controls.Add($button)
    return $button
}

$null = Add-WarningLabel 'MAPOS  /  SETUP ASSISTANT' 30 20 590 25 10 '#82B8FF' $true
$null = Add-WarningLabel 'ATENÇÃO — INSTALAÇÃO INICIAL' 30 56 590 30 15 '#FFC266' $true
$null = Add-WarningLabel 'Instalação limpa do MAPOS' 30 91 590 44 23 '#FFFFFF' $true
$null = Add-WarningLabel 'Esta ferramenta destina-se à instalação inicial do MAPOS. A opção Excluir pasta install apenas remove o instalador após validação. Não use para atualizações.' 30 144 590 55 11 '#E0E8F3'

$panel = New-Object Windows.Forms.Panel
$panel.SetBounds(30,207,590,151)
$panel.BackColor = [Drawing.Color]::FromArgb(53,43,32)
$warning.Controls.Add($panel)
$lossTitle = Add-WarningLabel 'Iniciar instalação é destrutivo' 16 9 558 25 12 '#FFC266' $true
$panel.Controls.Add($lossTitle)
$lossText = Add-WarningLabel "Ao iniciar uma instalação limpa, os arquivos da instalação anterior do MAPOS serão excluídos e o banco de dados mapos será apagado e recriado.`r`nSe o XAMPP precisar ser reinstalado, outros arquivos e bancos armazenados nele também poderão ser excluídos." 16 41 558 100 11 '#FFFFFF'
$panel.Controls.Add($lossText)
$null = Add-WarningLabel 'Para atualizar uma instalação existente, siga as instruções oficiais do desenvolvedor do MAPOS.' 30 368 590 47 10 '#A8B7CA'

$ack = New-Object Windows.Forms.CheckBox
$ack.Text = 'Li e compreendi o aviso. Autorizo a instalação limpa e a exclusão dos dados existentes descritos acima.'
$ack.SetBounds(30,416,590,45)
$ack.ForeColor = [Drawing.Color]::White
$ack.Checked = $false
$ack.TabIndex = 0
$warning.Controls.Add($ack)
$cancel = Add-WarningButton 'Cancelar' 30 470 200 '#26364D' '#FFFFFF'
$continueButton = Add-WarningButton 'Continuar' 420 470 200 '#FFC266' '#121926'
$cancel.TabIndex = 1
$continueButton.TabIndex = 2
$continueButton.Enabled = $false
$cancel.DialogResult = [Windows.Forms.DialogResult]::Cancel
$warning.CancelButton = $cancel
$warning.AcceptButton = $continueButton
$ack.Add_CheckedChanged({ $continueButton.Enabled = $ack.Checked })
$continueButton.Add_Click({
    if ($ack.Checked) {
        $warning.DialogResult = [Windows.Forms.DialogResult]::OK
        $warning.Close()
    }
})
# Link de autoria: URL fixa, sem alterar a instalação nem o estado da janela.
$githubLink = New-Object Windows.Forms.LinkLabel
$githubLink.Text = 'Desenvolvido por Junior Lopes'
$githubLink.LinkArea = [Windows.Forms.LinkArea]::new(('Desenvolvido por ').Length, ('Junior Lopes').Length)
$githubLink.SetBounds(30,537,590,22)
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
$warning.Controls.Add($githubLink)
$warning.Add_Shown({ [void]$ack.Focus() })

try {
    $result = $warning.ShowDialog()
    $confirmed = ($result -eq [Windows.Forms.DialogResult]::OK -and $ack.Checked)
} finally {
    $warning.Dispose()
}
return [bool]$confirmed
