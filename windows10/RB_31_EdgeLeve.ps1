<#
MÓDULO   : RB_31_EdgeLeve
OBJETIVO : Devolver as 4 políticas do Edge que o 31_EdgeLeve gravou ao valor exato de antes (ou ausentes).
RISCO    : BAIXO
REVERSÃO : 31_EdgeLeve.ps1 -Apply
IMPACTO  : Abas voltam a dormir em 2 h (ou como o usuário escolher); nova aba volta a ser pré-carregada.
TESTE    : edge://policy sem as 4 políticas (se não existiam antes).
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_31_EdgeLeve' -Apply:$Apply
$ErrorActionPreference = 'Stop'
try {
    Write-WOEtapa 'Revertendo o 31_EdgeLeve'
    $resto = Restore-WOEstadoCompleto -Modulo '31_EdgeLeve' -Arquivar
    foreach ($r in $resto) { Write-WOAviso "item não reconhecido no estado: $($r.Chave)" }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
