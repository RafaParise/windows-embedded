<#
MÓDULO   : RB_04_Energia
OBJETIVO : Reverter 04_Energia — reativa o plano ativo original e apaga o plano criado pelo módulo.
RISCO    : BAIXO
REVERSÃO : rodar 04_Energia.ps1 -Apply de novo
IMPACTO  : Plano original (gravado do _baseline\powercfg_planos.txt) volta a ser o ativo; "WinOpt Ultimate"
           é apagado se foi o módulo que o criou; HiberbootEnabled volta ao valor original.
TESTE    : powercfg /list sem o WinOpt Ultimate; powercfg /getactivescheme = plano original.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_04_Energia' -Apply:$Apply

$PC = "$env:SystemRoot\System32\powercfg.exe"
$reGuid = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'
try {
    $errosAntes = (Get-WOContexto).Contadores.Erros
    $estado = Read-WOEstado -Modulo '04_Energia'
    $itens = Restore-WOEstadoCompleto -Modulo '04_Energia'
    $orig = $null; $criado = $null
    foreach ($i in $itens) {
        $v = ConvertTo-WOHashtable $i.Valor
        if ($i.Chave -eq 'plano|ativo_original') { $orig = $v.Guid }
        elseif ($i.Chave -eq 'plano|criado') { $criado = $v }
        else { Write-WOAviso "item não reconhecido no estado: $($i.Chave)" }
    }
    Write-WOEtapa 'Plano ativo original'
    if ($orig) {
        $ativo = [regex]::Match(((& $PC /getactivescheme) | Out-String), $reGuid).Value.ToLowerInvariant()
        if ($ativo -eq $orig) { Write-WOJa "plano ativo = $orig (original)" }
        elseif (((& $PC /list) | Out-String) -notmatch [regex]::Escape($orig)) { Write-WOErro "plano original $orig não existe mais — ative outro manualmente (powercfg /list)"; (Get-WOContexto).Contadores.Erros++ }
        else { [void](Invoke-WOAcao -Descricao "powercfg /setactive $orig (original)" -Acao { [void](Invoke-WONativo -Arquivo $PC -Argumentos @('/setactive', $orig)) }) }
    }
    Write-WOEtapa 'Plano criado pelo módulo'
    if ($criado -and $criado.Criado) {
        if (((& $PC /list) | Out-String) -match [regex]::Escape($criado.Guid)) {
            [void](Invoke-WOAcao -Descricao "powercfg /delete $($criado.Guid)" -Acao { [void](Invoke-WONativo -Arquivo $PC -Argumentos @('/delete', $criado.Guid)) })
        } else { Write-WOJa "plano $($criado.Guid) já não existe" }
    } else { Write-WOInfo 'o módulo não criou plano (nada a apagar)' }
    if ((Test-WOApply) -and $null -ne $estado -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) { Move-WOEstadoRevertido -Modulo '04_Energia' }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
