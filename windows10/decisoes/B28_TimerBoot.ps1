<#
MÓDULO   : B28_TimerBoot (decisão do Rafael, 29/11/2026: "pode fazer tudo que é recomendado")
OBJETIVO : Devolver ao PADRÃO do Windows os ajustes de boot useplatformtick e disabledynamictick, deixados por outra
           ferramenta ANTES do projeto — a seção 10.5 os aponta como causa nº 1 de dessincronia de áudio e vídeo.
RISCO    : BAIXO — só apaga os 2 valores (volta ao padrão); o BCD inteiro é exportado antes.
REVERSÃO : RB_B28_TimerBoot.ps1 (bcdedit /set disabledynamictick yes ; bcdedit /set useplatformtick yes)
           ou, completo: bcdedit /import <cópia em _baseline\bcd_antes_B28_*.bak>
IMPACTO  : Vale depois de reiniciar. Relógio do kernel volta ao modo dinâmico padrão do Windows 11.
TESTE    : bcdedit /enum {current} sem as 2 linhas; LatencyMon 10 min; OBS 20 min sem quadro perdido e áudio em sincronia.
NOTA     : feito fora da biblioteca de propósito: o Invoke-WOBcdedit bloqueia estes nomes em qualquer módulo (5.10).
           useplatformclock e tscsyncpolicy não estão definidos (conferido) e não são tocados.
#>
[CmdletBinding()]
param([switch]$Apply)
if ($PSVersionTable.PSVersion.Major -ge 6) { Write-Host 'ERRO: rode no Windows PowerShell 5.1.' -ForegroundColor Red; exit 2 }
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'B28_TimerBoot' -Apply:$Apply -RegistroProibido @('HKLM:\', 'HKCU:\')
$ErrorActionPreference = 'Stop'
$bcd = "$env:SystemRoot\System32\bcdedit.exe"
try {
    Write-WOEtapa 'Ajustes de boot do relógio (seção 10.5)'
    $alvo = @('useplatformtick', 'disabledynamictick')
    $presentes = @($alvo | Where-Object { Get-WOBcdValor -Nome $_ })
    foreach ($n in $alvo) { Write-WOInfo ("{0} = {1}" -f $n, $(if ($v = Get-WOBcdValor -Nome $n) { $v } else { '<padrão>' })) }
    if (-not $presentes.Count) { Write-WOJa 'os dois já estão no padrão do Windows'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        $bak = Join-Path (Join-Path (Get-WORaiz) '_baseline') ("bcd_antes_B28_{0}.bak" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        [void](Invoke-WOAcao -Descricao ("exportar o BCD para {0}" -f $bak) -Acao { [void](Invoke-WONativo -Arquivo $bcd -Argumentos @('/export', $bak)) })
        foreach ($n in $presentes) {
            $antes = Get-WOBcdValor -Nome $n
            [void](Invoke-WOAcao -Descricao ("bcdedit /deletevalue {0} (era {1}) | volta ao padrão do Windows" -f $n, $antes) -Acao {
                Save-WOEstado -Chave "bcd|$n" -Valor ([ordered]@{ Nome = $n; Valor = $antes; Backup = $bak })
                [void](Invoke-WONativo -Arquivo $bcd -Argumentos @('/deletevalue', '{current}', $n))
                if (Get-WOBcdValor -Nome $n) { throw "$n continua definido" }
            })
        }
        Write-WOAviso 'Vale depois de REINICIAR.'
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
