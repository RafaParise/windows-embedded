<#
MÓDULO   : RB_24_Sons
OBJETIVO : Reverter 24_Sons — cada som volta ao valor lido antes (o esquema volta a ser o "Padrão do Windows" de
           antes), as chaves que o módulo criou (esquema "WinOpt98") saem e a tarefa do som de ligar é apagada.
RISCO    : BAIXO
REVERSÃO : rodar 24_Sons.ps1 -Apply de novo
IMPACTO  : Os sons do Windows 11 voltam (Windows Background/Foreground etc.).
TESTE    : Painel Som mostra o esquema de antes; _baseline\estado\24_Sons.json arquivado; sem a tarefa
           \WinOptimizador\Som de ligar do 98.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_24_Sons' -Apply:$Apply

try {
    Write-WOEtapa 'Revertendo o 24_Sons'
    $errosAntes = (Get-WOContexto).Contadores.Erros
    # Sons (reg|) e chaves criadas (regkey|) voltam pela rotina genérica; a tarefa fica para cá
    $resto = Restore-WOEstadoCompleto -Modulo '24_Sons'
    $naoReconhecidos = 0
    foreach ($r in $resto) {
        $v = ConvertTo-WOHashtable $r.Valor
        if ($r.Chave -like 'tarefa_criada|*') {
            if (-not $v.Existia -and (Get-ScheduledTask -TaskPath $v.Caminho -TaskName $v.Nome -ErrorAction SilentlyContinue)) {
                [void](Invoke-WOAcao -Descricao "apagar a tarefa $($v.Caminho)$($v.Nome) (criada pelo módulo)" -Acao { Unregister-ScheduledTask -TaskPath $v.Caminho -TaskName $v.Nome -Confirm:$false -ErrorAction Stop })
            } else { Write-WOJa "tarefa $($v.Nome) ausente ou já existia antes"; (Get-WOContexto).Contadores.JaNoAlvo++ }
        } else { Write-WOAviso "item não reconhecido no estado: $($r.Chave)"; $naoReconhecidos++ }
    }
    if ((Test-WOApply) -and $null -ne (Read-WOEstado -Modulo '24_Sons') -and $naoReconhecidos -eq 0 -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) {
        Move-WOEstadoRevertido -Modulo '24_Sons'
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
