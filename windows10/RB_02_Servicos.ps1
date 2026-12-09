<#
MÓDULO   : RB_02_Servicos
OBJETIVO : Reverter 02_Servicos — StartMode exato de cada serviço tocado, serviço por serviço.
RISCO    : BAIXO
REVERSÃO : rodar 02_Servicos.ps1 -Apply de novo
IMPACTO  : Cada serviço volta ao início lido do Registro antes da alteração (inclui "Automático
           (atraso)", que o servicos.csv não distingue). O valor do _baseline\servicos.csv é mostrado ao
           lado para auditoria. WSearch e defragsvc voltam a Disabled (estado original, que viola 11.2/11.3).
TESTE    : Reiniciar; services.msc mostra os tipos de inicialização de antes.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_02_Servicos' -Apply:$Apply
try {
    $csv = Join-Path (Get-WORaiz) '_baseline\servicos.csv'
    if (Test-Path $csv) {
        $estado = Read-WOEstado -Modulo '02_Servicos'
        if ($estado) {
            $baseSvc = @{}; foreach ($l in (Import-Csv $csv)) { $baseSvc[$l.Name] = $l.StartMode }
            foreach ($k in $estado.Keys) { if ($k -like 'svc|*') { $n = $k.Substring(4); Write-WOInfo ("{0}: original gravado = {1} | servicos.csv = {2}" -f $n, $estado[$k].Inicio, $baseSvc[$n]) } }
        }
    }
    Write-WOEtapa 'Restaurando o início original de cada serviço'
    $resto = Restore-WOEstadoCompleto -Modulo '02_Servicos' -Arquivar
    foreach ($r in $resto) { Write-WOAviso "item não reconhecido no estado: $($r.Chave)" }
    Write-WOAviso 'Vale no próximo boot.'
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
