<#
MÓDULO   : RB_08_Perfis
OBJETIVO : Par obrigatório (regra 5.2) do 08_Perfis — que é somente-leitura.
RISCO    : NENHUM
REVERSÃO : não se aplica
IMPACTO  : Nenhum: o 08_Perfis não altera nada. Para desfazer as regras de sessão do Process Lasso, os
           perfis de OBS e a pasta de gravação, use RB_11_Perfis.ps1 (o módulo 11 é o dono dessa camada).
TESTE    : —
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_08_Perfis' -Apply:$Apply
try {
    Write-WOInfo '08_Perfis é auditoria somente-leitura: não há nada a reverter.'
    Write-WOInfo 'Para reverter a camada de sessão (Process Lasso, perfis de OBS, pasta de gravação): .\RB_11_Perfis.ps1 -Apply'
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
