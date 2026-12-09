<#
MÓDULO   : RB_12_TimerResolution
OBJETIVO : Reverter 12_TimerResolution — devolve GlobalTimerResolutionRequests ao valor ORIGINAL.
RISCO    : BAIXO
REVERSÃO : rodar 12_TimerResolution.ps1 de novo com o switch desejado
IMPACTO  : O valor volta a ser exatamente o lido antes da 1ª alteração
           (_baseline\estado\12_TimerResolution.json). Se não existia, é apagado.
TESTE    : Conferir com "12_TimerResolution.ps1" (sem switch) e reiniciar.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking

Initialize-WinOpt -Modulo 'RB_12_TimerResolution' -Apply:$Apply
try {
    Write-WOEtapa 'Restaurando o estado original gravado pelo 12_TimerResolution'
    $resto = Restore-WOEstadoCompleto -Modulo '12_TimerResolution' -Arquivar
    foreach ($r in $resto) { Write-WOAviso "item não reconhecido no estado: $($r.Chave)" }
    Write-WOAviso 'A mudança só vale após REINICIAR.'
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
