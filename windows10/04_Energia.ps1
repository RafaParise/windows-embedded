<#
MÓDULO   : 04_Energia
OBJETIVO : Linha de base de energia/latência: plano "WinOpt Ultimate" (cópia do Ultimate Performance com
           GUID FIXO — rodar duas vezes não cria cópia nova) + Fast Startup desligado.
RISCO    : BAIXO
REVERSÃO : RB_04_Energia.ps1 (reativa o plano original lido de _baseline\powercfg_planos.txt e apaga o plano criado)
IMPACTO  : Plano WinOpt Ultimate, AC e DC:
             PROCTHROTTLEMIN 100% / PROCTHROTTLEMAX 100%  — clock não desce entre quadros (frame pacing)
             CPMINCORES 100%                               — sem core parking (sem latência de "acordar" núcleo)
             Suspensão seletiva USB = desligada            — controle/dongle JBL nunca entram em suspensão
             USB 3 Link Power Management = desligado       — idem no nível do link USB 3
             PCIe ASPM = desligado                         — sem latência de saída de L0s/L1 no NVMe/GPU/Wi-Fi
             Disco: desligar após = nunca                  — HDD de gravação não para no meio da run
           Fast Startup (HiberbootEnabled) = 0 — já estava; só confirmado.
           ATENÇÃO (seção 12): o ParkControl Pro é o DONO do plano em runtime (Dynamic Boost troca entre
           "Bitsum Highest Performance" e "Alto desempenho"). Este módulo só define a linha de base.
           PROIBIDO aqui: useplatformclock, disabledynamictick, tscsyncpolicy, qualquer bcdedit.
TESTE    : LatencyMon idle + gravação simultânea de 20 min. Frame times no CapFrameX: 1% low >= referência.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '04_Energia' -Apply:$Apply

$PC       = "$env:SystemRoot\System32\powercfg.exe"
$GUID_ULT = 'e9a42b02-d5df-448d-aa00-03f14749eb61'   # Ultimate Performance (modelo oculto do Windows)
$GUID_WO  = '37096392-b6e5-409b-bf68-8a6a8bee74c0'   # GUID FIXO do plano deste projeto (idempotência)
$NOME_WO  = 'WinOpt Ultimate (modulo 04)'
$reGuid   = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'

# Subgrupo | configuração | alvo | rótulo
$ajustes = @(
    @('54533251-82be-4824-96c1-47b60b740d00', '893dee8e-2bef-41e0-89c6-b55d0929964c', 100, 'PROCTHROTTLEMIN (estado mínimo do processador %)'),
    @('54533251-82be-4824-96c1-47b60b740d00', 'bc5038f7-23e0-4960-96da-33abaf5935ec', 100, 'PROCTHROTTLEMAX (estado máximo do processador %)'),
    @('54533251-82be-4824-96c1-47b60b740d00', '0cc5b647-c1df-4637-891a-dec35c318583', 100, 'CPMINCORES (núcleos mínimos não estacionados %)'),
    @('2a737441-1930-4402-8d77-b2bebba308a3', '48e6b7a6-50f5-4782-a5d4-53bb8f07e226', 0,   'Suspensão seletiva USB (0 = desligada)'),
    @('2a737441-1930-4402-8d77-b2bebba308a3', 'd4e98f31-5ffe-4ce1-be31-1b38b384c009', 0,   'USB 3 Link Power Management (0 = desligado)'),
    @('501a4d13-42af-4429-9fd1-a8218c268e20', 'ee12f906-d277-404b-b6da-e5fa1a576df5', 0,   'PCIe Link State Power Management / ASPM (0 = desligado)'),
    @('0012ee47-9041-4b5d-9b77-535fba8b1442', '6738e2c4-e8a5-4a42-b16a-e040e769756e', 0,   'Disco: desligar após (0 = nunca)')
)

function Test-Plano { param([string]$Guid) return [bool](((& $PC /list) | Out-String) -match [regex]::Escape($Guid)) }
function Get-PlanoAtivo { $m = [regex]::Match(((& $PC /getactivescheme) | Out-String), $reGuid); return $m.Value.ToLowerInvariant() }

try {
    # ------------------------------------------------------------------------
    Write-WOEtapa 'Plano ativo original (baseline)'
    $arq = Join-Path (Get-WORaiz) '_baseline\powercfg_planos.txt'
    $original = $null
    if (Test-Path $arq) {
        # a última linha com GUID do arquivo é a saída de "powercfg /getactivescheme" gravada pelo 00_Baseline
        $linha = (Get-Content $arq | Where-Object { $_ -match $reGuid } | Select-Object -Last 1)
        if ($linha -match $reGuid) { $original = $Matches[0].ToLowerInvariant() }
    }
    if (-not $original) { $original = Get-PlanoAtivo; Write-WOAviso 'powercfg_planos.txt sem plano ativo legível — usando o ativo de agora como original' }
    Write-WOInfo "ativo no baseline: $original | ativo agora: $(Get-PlanoAtivo)"
    Save-WOEstado -Chave 'plano|ativo_original' -Valor ([ordered]@{ Guid = $original })

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Plano WinOpt Ultimate (GUID fixo)'
    if (Test-Plano $GUID_WO) {
        Write-WOJa "plano $GUID_WO existe"; (Get-WOContexto).Contadores.JaNoAlvo++
    } else {
        [void](Invoke-WOAcao -Descricao "criar plano: powercfg -duplicatescheme $GUID_ULT $GUID_WO + renomear '$NOME_WO'" -Acao {
            Save-WOEstado -Chave 'plano|criado' -Valor ([ordered]@{ Guid = $GUID_WO; Criado = $true })
            [void](Invoke-WONativo -Arquivo $PC -Argumentos @('-duplicatescheme', $GUID_ULT, $GUID_WO))
            [void](Invoke-WONativo -Arquivo $PC -Argumentos @('-changename', $GUID_WO, $NOME_WO, 'Linha de base do WinOptimizador (modulo 04). Runtime: ParkControl.'))
        })
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Ajustes do plano (AC e DC)'
    $existe = Test-Plano $GUID_WO
    foreach ($a in $ajustes) {
        if ($existe) {
            $atual = Get-WOPowerIndice -Esquema $GUID_WO -Sub $a[0] -Config $a[1]
            if ($null -eq $atual) { Write-WOAviso "$($a[3]): configuração não existe neste hardware/build — ignorada"; continue }
            if ($atual.AC -eq $a[2] -and $atual.DC -eq $a[2]) { Write-WOJa "$($a[3]) = $($a[2])"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
            $de = "AC=$($atual.AC)/DC=$($atual.DC)"
        } else { $de = '(plano ainda não criado)' }
        $sub = $a[0]; $cfg = $a[1]; $alvo = [string]$a[2]
        [void](Invoke-WOAcao -Descricao "$($a[3]): $de -> $alvo" -Acao {
            [void](Invoke-WONativo -Arquivo $PC -Argumentos @('/setacvalueindex', $GUID_WO, $sub, $cfg, $alvo) -Silencioso)
            [void](Invoke-WONativo -Arquivo $PC -Argumentos @('/setdcvalueindex', $GUID_WO, $sub, $cfg, $alvo) -Silencioso)
        })
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Ativar o plano'
    # Seção 12: o ParkControl é o DONO do plano em runtime. Com o Dynamic Boost ligado ele troca o plano
    # sozinho (ativo/ocioso); forçar a ativação aqui a cada execução seria uma briga de dois donos.
    $dynBoost = (Get-WOReg -Caminho 'HKCU:\SOFTWARE\ParkControl' -Nome 'DynPwr').Valor
    if ((Get-PlanoAtivo) -eq $GUID_WO) { Write-WOJa 'WinOpt Ultimate já é o plano ativo'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    elseif ("$dynBoost" -eq '1') {
        Write-WOInfo ("ParkControl Dynamic Boost LIGADO (plano agora: {0}) — ativação NÃO forçada: o runtime é do ParkControl." -f (Get-PlanoAtivo))
        Write-WOInfo 'Para usar o WinOpt Ultimate durante o jogo: ParkControl → Dynamic Boost → plano "ativo" = WinOpt Ultimate (12_Ferramentas.md §10).'
        (Get-WOContexto).Contadores.JaNoAlvo++
    } else {
        [void](Invoke-WOAcao -Descricao "powercfg /setactive $GUID_WO" -Acao { [void](Invoke-WONativo -Arquivo $PC -Argumentos @('/setactive', $GUID_WO)) })
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Fast Startup'
    # HiberbootEnabled=0: o "desligar" deixa de ser hibernação do kernel. Fast Startup preserva estado de
    # driver entre boots e é causa comum de estado inconsistente depois de módulos de otimização.
    [void](Set-WOReg -Caminho 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -Nome 'HiberbootEnabled' -Tipo DWord -Valor 0 -Motivo 'Fast Startup desligado (boot limpo de drivers)')
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
