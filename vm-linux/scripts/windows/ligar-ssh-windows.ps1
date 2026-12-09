# ligar-ssh-windows.ps1 - roda DENTRO do Windows portatil, como Administrador (06/12/2026, parise-linux).
# Liga o servidor SSH oficial da Microsoft (OpenSSH) para o Claude do Linux operar o Windows por PowerShell.
# Seguranca: so entra com a CHAVE do Linux (senha desligada) e o firewall so aceita a maquina virtual (10.0.2.2);
# num PC de verdade, a rede local continua bloqueada. Desfazer: ligar-ssh-windows.ps1 -Desfazer
param([switch]$Desfazer)
$ErrorActionPreference = 'Stop'
$chave = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIElmRoqef8yLsyxUXmHI4PZ2Wokt2oHi8ekVuCkRe8kh claude-linux->windows-portatil'
$ak = "$env:ProgramData\ssh\administrators_authorized_keys"
if ($Desfazer) {
    Stop-Service sshd -ErrorAction SilentlyContinue; Set-Service sshd -StartupType Disabled -ErrorAction SilentlyContinue
    if (Test-Path $ak) { (Get-Content $ak) | Where-Object { $_ -ne $chave } | Set-Content $ak }
    Write-Host 'SSH desligado e chave do Linux removida.'; return
}
Write-Host '1/5 instalando o OpenSSH Server (recurso do Windows; pode levar 1 a 3 minutos)...'
$cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
if ($cap.State -ne 'Installed') { Add-WindowsCapability -Online -Name $cap.Name | Out-Null }
Write-Host '2/5 chave do Linux (entrada sem senha)'
New-Item -ItemType Directory -Force -Path "$env:ProgramData\ssh" | Out-Null
if (-not (Test-Path $ak) -or -not (Select-String -Path $ak -SimpleMatch $chave -Quiet)) { Add-Content -Path $ak -Value $chave -Encoding ascii }
icacls $ak /inheritance:r /grant 'Administradores:F' /grant 'SYSTEM:F' 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { icacls $ak /inheritance:r /grant '*S-1-5-32-544:F' /grant '*S-1-5-18:F' | Out-Null }
Write-Host '3/5 so chave (senha desligada) e PowerShell como terminal do SSH'
Start-Service sshd; Stop-Service sshd   # cria o sshd_config na 1a vez
$cfg = "$env:ProgramData\ssh\sshd_config"
$t = Get-Content $cfg -Raw
if ($t -notmatch '(?m)^PasswordAuthentication no') { $t = $t -replace '(?m)^#?PasswordAuthentication.*$', 'PasswordAuthentication no'; if ($t -notmatch '(?m)^PasswordAuthentication no') { $t = "PasswordAuthentication no`r`n" + $t } }
Set-Content -Path $cfg -Value $t -Encoding ascii
# 07/12/2026: so cria se faltar; `New-Item -Force` numa chave que ja existe a recria VAZIA (apagaria a subchave Agent)
if (-not (Test-Path 'HKLM:\SOFTWARE\OpenSSH')) { New-Item -Path 'HKLM:\SOFTWARE\OpenSSH' -Force | Out-Null }
New-ItemProperty -Path 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -Value "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -PropertyType String -Force | Out-Null
Write-Host '4/5 firewall: so a maquina virtual (10.0.2.2)'
$r = Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue
if (-not $r) { New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH Server (sshd)' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 | Out-Null }
Set-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -RemoteAddress 10.0.2.2 -Profile Any -Enabled True   # a rede da VM e Publica (06/12)
Write-Host '5/5 ligando o SSH e conferindo a area de trabalho remota (RDP)'
Set-Service sshd -StartupType Automatic; Start-Service sshd
$rdp = (Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server').fDenyTSConnections
Write-Host ("RDP " + $(if ($rdp -eq 0) { 'LIGADO' } else { 'DESLIGADO' }))
Write-Host ''; Write-Host 'PRONTO: o Claude do Linux ja pode operar este Windows. Pode fechar esta janela.'
