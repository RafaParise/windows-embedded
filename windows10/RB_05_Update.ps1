<#
MÓDULO   : RB_05_Update
OBJETIVO : Reverter 05_Update — cada política volta ao valor original e as tarefas do Update Orchestrator
           que o módulo desativou são reabilitadas.
RISCO    : BAIXO
REVERSÃO : rodar 05_Update.ps1 -Apply de novo
IMPACTO  : NOTA sobre o prompt ("remover toda a árvore de política"): a árvore WindowsUpdate JÁ EXISTIA antes
           deste projeto (DisableWindowsUpdateAccess, ExcludeWUDriversInQualityUpdate, TargetReleaseVersionInfo=24H2
           etc.). Apagá-la inteira não seria "reverter o que o módulo fez" (regra 5.2) — destruiria políticas
           anteriores. Por isso a reversão é EXATA: valores criados pelo módulo são apagados, valores alterados
           voltam ao original, e chaves criadas pelo módulo são removidas se ficarem vazias.
           Para voltar ao Windows Update 100% padrão (apagar a árvore toda), ver RELATORIO_FINAL.md.
TESTE    : Configurações → Windows Update mostra o mesmo estado de antes do módulo.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_05_Update' -Apply:$Apply
try {
    Write-WOEtapa 'Restaurando políticas e tarefas do Windows Update'
    $resto = Restore-WOEstadoCompleto -Modulo '05_Update' -Arquivar
    foreach ($r in $resto) { Write-WOAviso "item não reconhecido no estado: $($r.Chave)" }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
