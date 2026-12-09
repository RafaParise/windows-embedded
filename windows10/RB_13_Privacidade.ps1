<#
MÓDULO   : RB_13_Privacidade
OBJETIVO : Reverter 13_Privacidade — cada valor de Registro volta ao estado lido antes da 1ª alteração.
RISCO    : BAIXO
REVERSÃO : rodar 13_Privacidade.ps1 -Apply de novo
IMPACTO  : Volta ao estado deixado pelo O&O ShutUp10 (não ao "padrão do Windows"): itens que já
           estavam no alvo continuam iguais; os novos (CEIP, Typing Insights, sincronização,
           Spotlight, Edge em 2º plano) são desfeitos; o microfone volta a ficar NEGADO no
           dispositivo (o Mic/Aux do OBS volta a gravar silêncio); a entrada órfã "OOShutUp10"
           volta ao Run. _baseline\oo_shutup10.cfg é mantido (é registro, não configuração).
TESTE    : Configurações > Privacidade abre; login normal.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_13_Privacidade' -Apply:$Apply
try {
    Write-WOEtapa 'Restaurando o estado original gravado pelo 13_Privacidade'
    $resto = Restore-WOEstadoCompleto -Modulo '13_Privacidade' -Arquivar
    foreach ($r in $resto) { Write-WOAviso "item não reconhecido no estado: $($r.Chave)" }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
