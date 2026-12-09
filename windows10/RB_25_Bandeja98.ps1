<#
MÓDULO   : RB_25_Bandeja98
OBJETIVO : Reverter 25_Bandeja98 — fecha a Bandeja 98, apaga a tarefa de logon, devolve as políticas HideSCANetwork/
           HideSCAVolume ao valor de antes e tira o programa (e a pasta, se foi o módulo que a criou e ficou vazia).
RISCO    : BAIXO
REVERSÃO : rodar 25_Bandeja98.ps1 -Apply de novo
IMPACTO  : Os ícones de rede e volume do Windows 11 voltam à bandeja (no próximo início do RetroBar/Explorer).
TESTE    : sem processo Bandeja98; sem a tarefa \WinOptimizador\Bandeja 98; sem C:\ProgramData\WinOptimizador\bandeja.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_25_Bandeja98' -Apply:$Apply

try {
    Write-WOEtapa 'Revertendo o 25_Bandeja98'
    $estado = Read-WOEstado -Modulo '25_Bandeja98'
    if (-not $estado) { Write-WOAviso 'Nenhum estado gravado por 25_Bandeja98 — nada a reverter.' }
    else {
        $errosAntes = (Get-WOContexto).Contadores.Erros
        if (@(Get-Process Bandeja98 -ErrorAction SilentlyContinue).Count) {
            # programa do próprio módulo, sem dado a salvar: encerrar é seguro (o ícone "fantasma" some ao passar o mouse)
            [void](Invoke-WOAcao -Descricao 'fechar a Bandeja 98' -Acao {
                Get-Process Bandeja98 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction Stop
                Start-Sleep -Seconds 1
                if (@(Get-Process Bandeja98 -ErrorAction SilentlyContinue).Count) { throw 'a Bandeja98 continua rodando' }
            })
        } else { Write-WOJa 'Bandeja 98 fechada'; (Get-WOContexto).Contadores.JaNoAlvo++ }
        # políticas (reg|) voltam pela rotina genérica; tarefa e programa ficam para cá
        $resto = Restore-WOEstadoCompleto -Modulo '25_Bandeja98'
        $naoReconhecidos = 0
        foreach ($r in $resto) {
            $v = ConvertTo-WOHashtable $r.Valor
            if ($r.Chave -like 'tarefa_criada|*') {
                if (-not $v.Existia -and (Get-ScheduledTask -TaskPath $v.Caminho -TaskName $v.Nome -ErrorAction SilentlyContinue)) {
                    [void](Invoke-WOAcao -Descricao "apagar a tarefa $($v.Caminho)$($v.Nome) (criada pelo módulo)" -Acao { Unregister-ScheduledTask -TaskPath $v.Caminho -TaskName $v.Nome -Confirm:$false -ErrorAction Stop })
                } else { Write-WOJa "tarefa $($v.Nome) ausente ou já existia antes"; (Get-WOContexto).Contadores.JaNoAlvo++ }
            } elseif ($r.Chave -eq 'bandeja|programa') {
                if (Test-Path -LiteralPath $v.Pasta) {
                    if (Test-WOTemReparse -Caminho $v.Pasta) { throw "$($v.Pasta) passa por junção/link: nada apagado (verificar à mão)" }
                    [void](Invoke-WOAcao -Descricao "tirar o programa de $($v.Pasta) (Bandeja98.exe e o SHA-256 do código)" -Acao {
                        foreach ($n in 'Bandeja98.exe', 'Bandeja98.fonte.sha256', 'Bandeja98.cs') { $f = Join-Path $v.Pasta $n; if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force -ErrorAction Stop } }
                        if (-not $v.PastaExistia) {
                            if (@(Get-ChildItem -LiteralPath $v.Pasta -Force).Count -eq 0) { Remove-Item -LiteralPath $v.Pasta -Force -ErrorAction Stop }
                            else { throw "a pasta $($v.Pasta) tem outros arquivos (não apago o que não é do módulo)" }
                        }
                    })
                } else { Write-WOJa 'programa da Bandeja 98 ausente'; (Get-WOContexto).Contadores.JaNoAlvo++ }
            } else { Write-WOAviso "item não reconhecido no estado: $($r.Chave)"; $naoReconhecidos++ }
        }
        if ((Test-WOApply) -and $naoReconhecidos -eq 0 -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) { Move-WOEstadoRevertido -Modulo '25_Bandeja98' }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
