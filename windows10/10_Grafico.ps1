<#
MÓDULO   : 10_Grafico
OBJETIVO : Camada gráfica e de latência (seção 10.5) — UM item por execução, para medir um por vez.
RISCO    : MÉDIO (-VBS mexe em segurança e no boot; os demais são BAIXO)
REVERSÃO : RB_10_Grafico.ps1 (item a item, com os valores LIDOS antes da alteração — não "padrões")
IMPACTO  : -MPO             OverlayTestMode=5: desliga Multi-Plane Overlay (flicker/stutter de captura em AMD).
           -HAGS            HwSchMode (2=ligado/1=desligado): imprime o valor atual antes; exige -HAGSEstado.
                            Pode ajudar OU piorar na Vega 7 — medir os dois estados.
           -GameDVR         desliga Game DVR/gravação em 2º plano (o OBS é quem grava; DVR duplica captura).
           -VBS             AVISO: DESLIGA o Isolamento de Núcleo (VBS/HVCI) e o hipervisor
                            (bcdedit /set hypervisorlaunchtype off — ÚNICA exceção autorizada da seção 5.10).
                            Escolha de segurança já tomada pelo dono da máquina (seção 10.5): não pede confirmação.
                            Efeito colateral: Hyper-V, WSL2, Windows Sandbox e Credential Guard não funcionam.
           -NTFS            fsutil disablelastaccess 1: NTFS para de gravar "último acesso" a cada leitura.
           -JanelaOtimizada mantém LIGADA a "Otimização para jogos em janela" (captura borderless de baixa
                            latência no OBS) — garante SwapEffectUpgradeEnable=1 sem apagar outras opções.
           PROIBIDO aqui e em qualquer módulo: useplatformclock, disabledynamictick, tscsyncpolicy (e
           useplatformtick): bloqueados por código. Valores já existentes deles são só DIAGNOSTICADOS.
TESTE    : Um switch por vez → reiniciar → 20 min de gravação na mesma cena. Registrar em _metricas\ o
           1% low e as duas contagens de frame perdido do log do OBS. Item sem ganho → RB_10 daquele item.

USO      : .\10_Grafico.ps1                       (só diagnóstico de todos os itens)
           .\10_Grafico.ps1 -NTFS                 (DryRun de um item)
           .\10_Grafico.ps1 -NTFS -Apply
           .\10_Grafico.ps1 -HAGS -HAGSEstado Desligado -Apply
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [switch]$MPO,
    [switch]$HAGS,
    [ValidateSet('', 'Ligado', 'Desligado')][string]$HAGSEstado = '',
    [switch]$GameDVR,
    [switch]$VBS,
    [switch]$NTFS,
    [switch]$JanelaOtimizada
)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
# Fronteira de domínio: chaves de driver AMD são do Adrenalin (seção 12) — este módulo não escreve lá.
Initialize-WinOpt -Modulo '10_Grafico' -Apply:$Apply -RegistroProibido @(
    'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}',
    'HKLM:\SOFTWARE\AMD', 'HKLM:\SOFTWARE\ATI Technologies'
)

$K_DWM   = 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm'
$K_GFX   = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
$K_DG    = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'
$K_HVCI  = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'
$K_LSA   = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
$K_DXU   = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'

function Get-NtfsLastAccess {
    $o = (& "$env:SystemRoot\System32\fsutil.exe" behavior query disablelastaccess 2>&1) | Out-String
    if ($o -match '=\s*(\d)') { return [int]$Matches[1] } return $null
}
function Show-Valor { param($Caminho, $Nome) $r = Get-WOReg -Caminho $Caminho -Nome $Nome; if ($r.Existe) { return "$($r.Valor)" } return '<ausente>' }

$codigo = 0
try {
    # ------------------------------------------------------------------------
    # Diagnóstico de todos os itens (sempre)
    # ------------------------------------------------------------------------
    Write-WOEtapa 'Diagnóstico atual (antes de qualquer mudança)'
    Write-WOInfo ("MPO      : OverlayTestMode = {0}   (5 = MPO desligado)" -f (Show-Valor $K_DWM 'OverlayTestMode'))
    Write-WOInfo ("HAGS     : HwSchMode       = {0}   (2 = ligado, 1 = desligado)" -f (Show-Valor $K_GFX 'HwSchMode'))
    Write-WOInfo ("GameDVR  : GameDVR_Enabled = {0} | AppCaptureEnabled = {1} | política AllowGameDVR = {2}" -f `
        (Show-Valor 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled'), (Show-Valor 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled'), (Show-Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR'))
    $vbsRodando = '?'
    try { $vbsRodando = (Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction Stop).VirtualizationBasedSecurityStatus } catch { }
    Write-WOInfo ("VBS      : status WMI = {0} (0=desligado, 2=rodando) | EnableVBS = {1} | HVCI = {2} | hypervisorlaunchtype = {3}" -f `
        $vbsRodando, (Show-Valor $K_DG 'EnableVirtualizationBasedSecurity'), (Show-Valor $K_HVCI 'Enabled'), (Get-WOBcdValor -Nome 'hypervisorlaunchtype'))
    Write-WOInfo ("NTFS     : disablelastaccess = {0}   (1 = desligado pelo usuário; 2 = gerenciado e LIGADO)" -f (Get-NtfsLastAccess))
    Write-WOInfo ("Janela   : DirectXUserGlobalSettings = {0}" -f (Show-Valor $K_DXU 'DirectXUserGlobalSettings'))

    # Timers do boot: proibidos de alterar (5.10/10.5). Só diagnosticar e registrar.
    Write-WOEtapa 'Diagnóstico de timers do boot (somente leitura — alteração PROIBIDA)'
    $timers = [ordered]@{}
    foreach ($t in 'useplatformclock', 'useplatformtick', 'disabledynamictick', 'tscsyncpolicy') { $timers[$t] = Get-WOBcdValor -Nome $t }
    foreach ($t in $timers.Keys) { $v = $timers[$t]; if (-not $v) { $v = '<padrão (ausente)>' }; Write-WOInfo ("{0,-20} = {1}" -f $t, $v) }
    $ruins = @($timers.Keys | Where-Object { $timers[$_] -and ($_ -ne 'useplatformclock' -or $timers[$_] -ne 'No') })
    if ($ruins.Count -gt 0) {
        Write-WOAviso ("Encontrado(s) no bcdedit, alterado(s) ANTES deste projeto: {0}. A seção 10.5 chama isso de causa nº 1 de dessincronia áudio/vídeo em gravação." -f (($ruins | ForEach-Object { "$_=$($timers[$_])" }) -join ', '))
        Write-WOAdiado -Oque ("bcdedit com timers não padrão: {0}" -f (($ruins | ForEach-Object { "$_=$($timers[$_])" }) -join ', ')) `
            -PorQue 'A seção 5.10 proíbe o agente de alterar useplatformclock/disabledynamictick sem pedido explícito seu e sem instrução de reversão. Os valores atuais (deixados por outra ferramenta) são exatamente os que a seção 10.5 aponta como causa de dessincronia de áudio e vídeo.' `
            -ComoManual 'Em PowerShell/Prompt ELEVADO, volte ao padrão do Windows: bcdedit /deletevalue disabledynamictick ; bcdedit /deletevalue useplatformtick ; bcdedit /deletevalue useplatformclock — reinicie e meça (LatencyMon + gravação 20 min). REVERSÃO desta volta ao padrão: bcdedit /set disabledynamictick yes ; bcdedit /set useplatformtick yes ; bcdedit /set useplatformclock no. Antes de tudo: bcdedit /export C:\Projetos\bcd_antes.bak (restaura com bcdedit /import).'
    }

    # ------------------------------------------------------------------------
    # Um item por vez
    # ------------------------------------------------------------------------
    $escolhidos = @()
    foreach ($n in 'MPO', 'HAGS', 'GameDVR', 'VBS', 'NTFS', 'JanelaOtimizada') { if ((Get-Variable -Name $n -ValueOnly).IsPresent) { $escolhidos += $n } }
    if ($escolhidos.Count -gt 1) {
        Write-WOErro ("Um item por execução (seção 10.5 / prompt do módulo 10): recebidos {0}. Rode um, reinicie, meça, depois o próximo." -f ($escolhidos -join ', '))
        $codigo = 1
    } elseif ($escolhidos.Count -eq 0) {
        Write-WOInfo 'Nenhum item escolhido: execução só de diagnóstico.'
    } else {
        switch ($escolhidos[0]) {
            'MPO' {
                Write-WOEtapa 'MPO (Multi-Plane Overlay)'
                # OverlayTestMode=5 desliga o MPO no DWM. Em AMD o MPO é causa conhecida de flicker e de
                # stutter na captura (o OBS captura um plano composto diferente do que vai para a tela).
                [void](Set-WOReg -Caminho $K_DWM -Nome 'OverlayTestMode' -Tipo DWord -Valor 5 -Motivo 'desliga MPO (flicker/stutter de captura em AMD)')
            }
            'HAGS' {
                Write-WOEtapa 'HAGS (agendamento de GPU acelerado por hardware)'
                Write-WOInfo ("Valor ATUAL de HwSchMode = {0} — anote para comparar ligado x desligado." -f (Show-Valor $K_GFX 'HwSchMode'))
                if (-not $HAGSEstado) {
                    Write-WOAviso 'Informe -HAGSEstado Ligado ou Desligado. Nada alterado.'
                } else {
                    $v = 1; if ($HAGSEstado -eq 'Ligado') { $v = 2 }
                    # HwSchMode: 2 = a GPU gerencia a própria fila (menos CPU, às vezes menos latência);
                    # 1 = agendamento clássico do Windows. Na Vega 7 o resultado é imprevisível: medir.
                    [void](Set-WOReg -Caminho $K_GFX -Nome 'HwSchMode' -Tipo DWord -Valor $v -Motivo "HAGS $HAGSEstado (medir os dois estados)")
                }
            }
            'GameDVR' {
                Write-WOEtapa 'Game DVR / gravação em segundo plano'
                # O OBS é o único gravador. O Game DVR mantém um buffer de captura e encoder ativos (VCN +
                # banda de RAM da APU) — captura duplicada.
                [void](Set-WOReg -Caminho 'HKCU:\System\GameConfigStore' -Nome 'GameDVR_Enabled' -Tipo DWord -Valor 0 -Motivo 'Game DVR desligado (OBS grava)')
                [void](Set-WOReg -Caminho 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Nome 'AppCaptureEnabled' -Tipo DWord -Valor 0 -Motivo 'captura de jogo do Windows desligada')
                [void](Set-WOReg -Caminho 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Nome 'HistoricalCaptureEnabled' -Tipo DWord -Valor 0 -Motivo 'sem gravação em 2º plano ("gravar o que aconteceu")')
                [void](Set-WOReg -Caminho 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' -Nome 'AllowGameDVR' -Tipo DWord -Valor 0 -Motivo 'política: gravação/transmissão de jogos do Windows desligada (Modo de Jogo continua)')
            }
            'VBS' {
                Write-WOEtapa 'VBS / HVCI (Isolamento de Núcleo) — AVISO: desliga proteção de segurança (decisão já tomada, seção 10.5)'
                [void](Set-WOReg -Caminho $K_DG -Nome 'EnableVirtualizationBasedSecurity' -Tipo DWord -Valor 0 -Motivo 'VBS desligado: menos overhead de virtualização em cada chamada ao kernel')
                [void](Set-WOReg -Caminho $K_HVCI -Nome 'Enabled' -Tipo DWord -Valor 0 -Motivo 'Integridade de Memória (HVCI) desligada: ganho de latência e de CPU')
                [void](Set-WOReg -Caminho $K_LSA -Nome 'LsaCfgFlags' -Tipo DWord -Valor 0 -Motivo 'Credential Guard desligado (depende de VBS)')
                $hlt = Get-WOBcdValor -Nome 'hypervisorlaunchtype'
                if ($hlt -eq 'Off') {
                    Write-WOJa 'bcdedit hypervisorlaunchtype = Off'; (Get-WOContexto).Contadores.JaNoAlvo++
                    Save-WOEstado -Chave 'bcd|hypervisorlaunchtype' -Valor ([ordered]@{ Valor = $hlt })
                } else {
                    Save-WOEstado -Chave 'bcd|hypervisorlaunchtype' -Valor ([ordered]@{ Valor = $hlt })
                    # ÚNICA exceção autorizada de bcdedit no projeto (seção 10.5). A função bloqueia qualquer outro parâmetro.
                    [void](Invoke-WOBcdedit -Argumentos @('/set', 'hypervisorlaunchtype', 'off') -Descricao "bcdedit /set hypervisorlaunchtype off (era: $hlt)")
                }
            }
            'NTFS' {
                Write-WOEtapa 'NTFS — atualização de "último acesso"'
                $atual = Get-NtfsLastAccess
                if ($atual -eq 1) { Write-WOJa 'disablelastaccess = 1'; (Get-WOContexto).Contadores.JaNoAlvo++; Save-WOEstado -Chave 'ntfs|disablelastaccess' -Valor ([ordered]@{ Valor = $atual }) }
                else {
                    # Cada leitura de arquivo gera uma escrita de metadado no NTFS. Desligar tira I/O
                    # inútil do NVMe e dos HDDs de gravação (nada no Windows depende disso).
                    [void](Invoke-WOAcao -Descricao "fsutil behavior set disablelastaccess 1 (era: $atual) | menos escrita de metadado a cada leitura" -Acao {
                        Save-WOEstado -Chave 'ntfs|disablelastaccess' -Valor ([ordered]@{ Valor = $atual })
                        [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\fsutil.exe" -Argumentos @('behavior', 'set', 'disablelastaccess', '1'))
                    })
                }
            }
            'JanelaOtimizada' {
                Write-WOEtapa 'Otimizações para jogos em janela — manter LIGADO'
                # DirectXUserGlobalSettings é uma lista "Chave=Valor;" com várias opções do DirectX.
                # Só garante SwapEffectUpgradeEnable=1 e preserva qualquer outra opção existente.
                $r = Get-WOReg -Caminho $K_DXU -Nome 'DirectXUserGlobalSettings'
                $partes = [ordered]@{}
                if ($r.Existe) { foreach ($p in ("$($r.Valor)" -split ';')) { if ($p -match '^\s*([^=]+)=(.*)$') { $partes[$Matches[1].Trim()] = $Matches[2].Trim() } } }
                $partes['SwapEffectUpgradeEnable'] = '1'
                $novo = (($partes.Keys | ForEach-Object { "$_=$($partes[$_])" }) -join ';') + ';'
                [void](Set-WOReg -Caminho $K_DXU -Nome 'DirectXUserGlobalSettings' -Tipo String -Valor $novo -Motivo 'flip model em jogos em janela/borderless: menor latência e captura borderless estável no OBS')
            }
        }
        Write-WOAviso 'Reinicie e meça ANTES de aplicar o próximo item (portão do módulo 10).'
    }
} finally {
    $r = Complete-WinOpt
    if ($codigo -eq 0) { $codigo = $r }
}
exit $codigo
