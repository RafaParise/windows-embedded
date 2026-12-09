<#
MÓDULO   : 12_TimerResolution
OBJETIVO : Ligar/desligar GlobalTimerResolutionRequests (resolução de timer global) — e nada mais.
RISCO    : BAIXO
REVERSÃO : RB_12_TimerResolution.ps1 (devolve o valor EXATO lido antes da 1ª alteração)
IMPACTO  : Ligado (1): pedidos de timer de alta resolução (ISLC, jogos, emuladores) voltam a valer
           para o SISTEMA TODO, como antes do Windows 10 2004 — mais interrupções de relógio,
           possível ganho de frame pacing, possível custo de energia/DPC.
           Desligado (0): comportamento padrão do Win11 (resolução vale só para o processo que pediu).
TESTE    : Efeito na Vega 7 é DESCONHECIDO (seção 12.1) — nunca assumir. Medir os dois estados:
           LatencyMon 10 min idle + 20 min de gravação OBS na mesma cena, comparando 1% low e as
           duas contagens de frame perdido do log do OBS. Anotar em _metricas\.

USO      : powershell -ExecutionPolicy Bypass -File .\12_TimerResolution.ps1              (só mostra o estado)
           powershell -ExecutionPolicy Bypass -File .\12_TimerResolution.ps1 -Habilitar   (DryRun)
           powershell -ExecutionPolicy Bypass -File .\12_TimerResolution.ps1 -Habilitar -Apply
           powershell -ExecutionPolicy Bypass -File .\12_TimerResolution.ps1 -Desabilitar -Apply
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [switch]$Habilitar,
    [switch]$Desabilitar
)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking

Initialize-WinOpt -Modulo '12_TimerResolution' -Apply:$Apply
$codigo = 0
try {
    # Chave do kernel onde o Win11 (build 2004+) decide se a resolução de timer pedida por um
    # processo vale para o sistema inteiro. Sem este valor = 1, o "Custom timer resolution" do
    # ISLC só afeta o próprio ISLC.
    $chave = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel'
    $nome  = 'GlobalTimerResolutionRequests'

    $atual = Get-WOReg -Caminho $chave -Nome $nome
    $txt = '<ausente> (padrão do Win11 = por processo)'
    if ($atual.Existe) { $txt = "$($atual.Valor) ($($atual.Tipo))" }
    Write-WOEtapa 'Estado atual'
    Write-WOInfo "$chave\$nome = $txt"

    if ($Habilitar -and $Desabilitar) {
        Write-WOErro 'Use -Habilitar OU -Desabilitar, não os dois.'
        $codigo = 1
    } elseif ($Habilitar) {
        Write-WOEtapa 'Habilitar resolução de timer global'
        [void](Set-WOReg -Caminho $chave -Nome $nome -Tipo DWord -Valor 1 -Motivo 'pedidos de timer voltam a valer para o sistema todo (medir ON x OFF)')
    } elseif ($Desabilitar) {
        Write-WOEtapa 'Desabilitar resolução de timer global'
        [void](Set-WOReg -Caminho $chave -Nome $nome -Tipo DWord -Valor 0 -Motivo 'volta ao comportamento por processo do Win11 (medir ON x OFF)')
    } else {
        Write-WOInfo 'Nenhum switch informado: modo somente-consulta. Use -Habilitar ou -Desabilitar.'
    }
    Write-WOAviso 'A mudança só vale após REINICIAR.'
} finally {
    $r = Complete-WinOpt
    if ($codigo -eq 0) { $codigo = $r }
}
exit $codigo
