<#
MÓDULO   : RB_11_Perfis
OBJETIVO : Reverter 11_Perfis — prolasso.ini e global.ini originais, perfis A/B fora do OBS,
           pasta de gravação removida só se estiver vazia.
RISCO    : BAIXO
REVERSÃO : rodar 11_Perfis.ps1 -Apply de novo
IMPACTO  : - Process Lasso volta às regras anteriores (inclusive as máscaras rígidas de OBS/PCSX2,
             que a seção 10.2 proíbe) e é reiniciado uma vez.
           - OBS volta a se promover para a prioridade que tinha (High).
           - Perfis "WinOpt A/B" saem da lista do OBS: as pastas são MOVIDAS para
             _baseline\arquivos\11_Perfis\removidos_<data> (nada é apagado).
           - D:\Gravacoes OBS só é removida se estiver VAZIA — gravações nunca são apagadas.
TESTE    : Process Lasso abre com as regras antigas; OBS abre no perfil "Sem nome".
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_11_Perfis' -Apply:$Apply

$plIni = 'C:\ProgramData\ProcessLasso\config\prolasso.ini'
try {
    if (Get-Process -Name obs64 -ErrorAction SilentlyContinue) {
        Write-WOErro 'OBS está aberto — feche antes de reverter (ele regravaria o global.ini e os perfis).'
    } else {
        $estado = Read-WOEstado -Modulo '11_Perfis'
        $temPL = ($null -ne $estado) -and $estado.Contains("arq|$plIni")
        if ($temPL) {
            [void](Invoke-WOAcao -Descricao 'parar o Process Lasso (GUI e núcleo) para restaurar o .ini sem ser sobrescrito' -Acao {
                Get-Process -Name 'ProcessLasso', 'bitsumsessionagent' -ErrorAction SilentlyContinue | Stop-Process -Force
                Stop-Service -Name 'ProcessGovernor' -Force -ErrorAction Stop
                Start-Sleep -Seconds 2
            })
        }

        Write-WOEtapa 'Restaurando arquivos e itens gravados pelo 11_Perfis'
        $errosAntes = (Get-WOContexto).Contadores.Erros
        $outros = Restore-WOEstadoCompleto -Modulo '11_Perfis'

        $arquivo = Join-Path (Join-Path (Join-Path (Get-WORaiz) '_baseline\arquivos') '11_Perfis') ("removidos_{0}" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        foreach ($o in $outros) {
            $v = ConvertTo-WOHashtable $o.Valor
            if ($o.Chave -like 'obsperfil|*') {
                if (Test-Path -LiteralPath $v.Destino) {
                    [void](Invoke-WOAcao -Descricao "tirar o perfil do OBS (mover para $arquivo): $($v.Destino)" -Acao {
                        if (-not (Test-Path -LiteralPath $arquivo)) { New-Item -ItemType Directory -Path $arquivo -Force | Out-Null }
                        Move-Item -LiteralPath $v.Destino -Destination $arquivo -Force
                    })
                } else { Write-WOJa "perfil já fora do OBS: $($v.Destino)" }
            } elseif ($o.Chave -like 'dir|*') {
                if (Test-Path -LiteralPath $v.Caminho) {
                    if (@(Get-ChildItem -LiteralPath $v.Caminho -Force).Count -eq 0) {
                        [void](Invoke-WOAcao -Descricao "remover pasta vazia criada pelo módulo: $($v.Caminho)" -Acao { Remove-Item -LiteralPath $v.Caminho -Force })
                    } else { Write-WOAviso "$($v.Caminho) contém arquivos (gravações) — mantida de propósito" }
                }
            } else { Write-WOAviso "item não reconhecido no estado: $($o.Chave)" }
        }

        if ($temPL) {
            [void](Invoke-WOAcao -Descricao 'subir o Process Lasso de novo (núcleo + GUI)' -Acao {
                Start-Service -Name 'ProcessGovernor' -ErrorAction Stop
                foreach ($t in 'Process Lasso Management Console (GUI)', 'Session agent for Process Lasso') {
                    Start-ScheduledTask -TaskPath '\' -TaskName $t -ErrorAction SilentlyContinue
                }
            })
        }
        if ((Test-WOApply) -and $null -ne $estado -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) { Move-WOEstadoRevertido -Modulo '11_Perfis' }
    }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
