<#
MÓDULO   : RB_B28_TimerBoot
OBJETIVO : Devolver useplatformtick e disabledynamictick aos valores lidos antes do B28 (eram Yes).
RISCO    : BAIXO
REVERSÃO : B28_TimerBoot.ps1 -Apply
IMPACTO  : Vale depois de reiniciar.
TESTE    : bcdedit /enum {current} mostra as 2 linhas como antes.
#>
[CmdletBinding()]
param([switch]$Apply)
if ($PSVersionTable.PSVersion.Major -ge 6) { Write-Host 'ERRO: rode no Windows PowerShell 5.1.' -ForegroundColor Red; exit 2 }
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_B28_TimerBoot' -Apply:$Apply -RegistroProibido @('HKLM:\', 'HKCU:\')
$ErrorActionPreference = 'Stop'
$bcd = "$env:SystemRoot\System32\bcdedit.exe"
try {
    Write-WOEtapa 'Revertendo o B28_TimerBoot'
    $estado = Read-WOEstado -Modulo 'B28_TimerBoot'
    if (-not $estado) { Write-WOAviso 'nada gravado pelo B28'; return }
    foreach ($k in @($estado.Keys | Where-Object { $_ -like 'bcd|*' })) {
        $v = ConvertTo-WOHashtable $estado[$k]
        if ((Get-WOBcdValor -Nome $v.Nome) -eq $v.Valor) { Write-WOJa "$($v.Nome) = $($v.Valor)"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        [void](Invoke-WOAcao -Descricao "bcdedit /set $($v.Nome) $($v.Valor)" -Acao { [void](Invoke-WONativo -Arquivo $bcd -Argumentos @('/set', '{current}', $v.Nome, $v.Valor)) })
    }
    if (Test-WOApply) { Move-WOEstadoRevertido -Modulo 'B28_TimerBoot' }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
