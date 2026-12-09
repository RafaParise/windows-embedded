<#
MÓDULO   : 31_EdgeLeve
OBJETIVO : Edge com o mínimo de memória e CPU: abas inativas dormem em 5 min e têm a memória descartada; a página
           de nova aba não fica pré-carregada; nada roda com o Edge fechado. (Privacidade e IA do Edge já estão
           desligadas por ~50 políticas do O&O ShutUp10 — camada dele, seção 12: este módulo não as toca.)
RISCO    : BAIXO — 3 políticas oficiais da máquina (HKLM\SOFTWARE\Policies\Microsoft\Edge), com volta exata.
REVERSÃO : RB_31_EdgeLeve.ps1
IMPACTO  : Aba deixada de lado por 5 min "dorme" (recarrega ao clicar; vídeo/áudio tocando e chamadas não dormem);
           a primeira nova aba demora alguns milissegundos a mais.
TESTE    : edge://policy mostra SleepingTabsEnabled, SleepingTabsTimeout=300, AutoDiscardSleepingTabsEnabled e
           NewTabPagePrerenderEnabled=0 como "OK"; edge://settings/system/managePerformance com o aviso de política.
FONTE    : learn.microsoft.com/deployedge/microsoft-edge-policies/ — sleepingtabsenabled, sleepingtabstimeout (300 =
           5 min), autodiscardsleepingtabsenabled, newtabpageprerenderenabled. Descartado: EfficiencyMode
           "AlwaysActive" (só funcionou até o Edge 109; em PC sem bateria o modo de energia não ativa).
           StartupBoostEnabled=0 e BackgroundModeEnabled=0 já estão gravados (O&O).
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
# só o ramo do Edge; Defender, Windows Update e demais políticas têm outros donos
Initialize-WinOpt -Modulo '31_EdgeLeve' -Apply:$Apply -RegistroProibido @('HKLM:\SOFTWARE\Policies\Microsoft\Windows', 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender', 'HKCU:\')
$ErrorActionPreference = 'Stop'

$E = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
try {
    Write-WOEtapa 'Edge: memória e CPU no mínimo'
    [void](Set-WOReg -Caminho $E -Nome 'SleepingTabsEnabled' -Tipo DWord -Valor 1 -Motivo 'abas inativas dormem (sem CPU, menos RAM)')
    [void](Set-WOReg -Caminho $E -Nome 'SleepingTabsTimeout' -Tipo DWord -Valor 300 -Motivo '5 min de inatividade (padrão: 2 h)')
    [void](Set-WOReg -Caminho $E -Nome 'AutoDiscardSleepingTabsEnabled' -Tipo DWord -Valor 1 -Motivo 'a aba dormindo libera a memória de vez')
    [void](Set-WOReg -Caminho $E -Nome 'NewTabPagePrerenderEnabled' -Tipo DWord -Valor 0 -Motivo 'sem página de nova aba carregada escondida')
    foreach ($n in 'StartupBoostEnabled', 'BackgroundModeEnabled') {
        $v = Get-WOReg -Caminho $E -Nome $n
        if ($v.Existe -and [int]$v.Valor -eq 0) { Write-WOJa "$n = 0 (O&O)"; (Get-WOContexto).Contadores.JaNoAlvo++ }
        else { Write-WOAviso "$n não está 0: é camada do O&O ShutUp10 (seção 12) — reaplicar a cfg dele" }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
