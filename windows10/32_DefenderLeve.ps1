<#
MÓDULO   : 32_DefenderLeve
OBJETIVO : Complemento do 14 (seção 9.3, "só o mínimo indispensável, bem leve"): o Defender deixa de reanalisar o
           que muda o tempo todo DURANTE O JOGO E A GRAVAÇÃO (biblioteca da Steam, caches de shader, saídas do OBS,
           jogos e emuladores do ARENA nos lugares atuais), exclusões sem alvo saem, notificações "extras" e o ícone da
           bandeja não carregam.
RISCO    : MÉDIO (segurança) — exclusão = o Defender não olha aquela pasta, e elas são graváveis pelo usuário (aceito
           na 9.3 para jogo e gravação). Caches de pacotes e o RetroArch ficaram de FORA (revisão de segurança de
           29/11: não servem ao jogo). Proteção em tempo real, nuvem e varredura de tudo o resto continuam iguais.
           Depois deste módulo: ligar a Proteção contra Adulteração (trava as exclusões).
REVERSÃO : RB_32_DefenderLeve.ps1
IMPACTO  : Menos CPU/disco do MsMpEng ao jogar (shader compilado na hora), ao baixar/atualizar jogo e ao instalar
           pacote de programação. Ícone do escudo some da bandeja (o app Segurança do Windows e os alertas de ameaça
           continuam).
TESTE    : Get-MpPreference | select -exp ExclusionPath mostra as pastas novas; Segurança do Windows abre normal; o
           EICAR baixado para Downloads continua sendo pego (teste manual opcional).
FONTE    : learn.microsoft.com/defender-endpoint/configure-exclusions-microsoft-defender-antivirus (exclusão de pasta;
           "assess the risks"); policy-csp-defender (RealTimeScanDirection é para SERVIDOR: NÃO usado aqui);
           DisableEnhancedNotifications (ADMX WindowsDefenderSecurityCenter, Notifications).
NOTA     : a Proteção contra Adulteração está DESLIGADA (conferido 29/11); a 9.3 a quer ligada. Ligue pela tela DEPOIS
           deste módulo (com ela ligada, exclusões novas são recusadas).
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '32_DefenderLeve' -Apply:$Apply -RegistroProibido @('HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\', 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\')
$ErrorActionPreference = 'Stop'

$L = $env:LOCALAPPDATA; $U = $env:USERPROFILE
$novas = [ordered]@{
    'C:\Program Files (x86)\Steam\steamapps' = 'biblioteca da Steam (jogos, atualizações e cache de shader da Steam)'
    (Join-Path $L 'D3DSCache')               = 'cache de shader do DirectX (gravado durante o jogo)'
    (Join-Path $L 'AMD\DxCache')             = 'cache de shader do driver AMD (DirectX)'
    (Join-Path $L 'AMD\DxcCache')            = 'cache de shader do driver AMD (DXC)'
    (Join-Path $L 'AMD\VkCache')             = 'cache de shader do driver AMD (Vulkan: RPCS3, PCSX2)'
    (Join-Path $L 'AMD\GLCache')             = 'cache de shader do driver AMD (OpenGL)'
    # caminhos ATUAIS (29/11) do que o 14 excluía em lugares que não existem mais (9.3: gravação do OBS e jogos)
    (Join-Path $U 'Videos\Estudio\Jogos')    = 'saída de gravação do perfil Gravar_Jogos do OBS'
    'D:\Vídeos\Celular OBS'                  = 'saída de gravação do perfil Webcam_Celular do OBS'
    'C:\Projetos\arena-console\jogos'        = 'biblioteca de jogos do ARENA (lugar novo)'
}
$arena = 'C:\Projetos\arena-console'
$procNovos = [ordered]@{
    (Join-Path $arena 'emuladores\PCSX2\PCSX2\pcsx2-qt.exe') = 'PCSX2 do ARENA (lugar novo)'
    (Join-Path $arena 'emuladores\RPCS3\RPCS3\rpcs3.exe')    = 'RPCS3 do ARENA (lugar novo)'
}
# Revisão de segurança de 29/11 (achado "exclusão de pasta gravável pelo usuário"): estes saíram da lista — não estão
# na 9.3 e só aliviam a instalação de pacotes, não o jogo nem a gravação. Se o módulo os criou antes, ele os tira.
$retirar = @((Join-Path $L 'uv\cache'), (Join-Path $L 'pip\cache'), (Join-Path $L 'npm-cache'), (Join-Path $U '.cargo\registry'),
             (Join-Path $U '.bun\install\cache'), (Join-Path $arena 'retroarch\retroarch.exe'))

try {
    $mp = Get-MpPreference
    Write-WOEtapa '1) Exclusões de pasta (só o que muda muito e vem de fonte conhecida)'
    foreach ($p in $novas.Keys) {
        if (-not (Test-Path -LiteralPath $p)) { Write-WOInfo "não existe neste PC (pulado): $p"; continue }
        if (@($mp.ExclusionPath) -contains $p) { Write-WOJa "exclusão de pasta: $p"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        [void](Invoke-WOAcao -Descricao ("Add-MpPreference -ExclusionPath '{0}' | {1}" -f $p, $novas[$p]) -Acao {
            Save-WOEstado -Chave "mp_excl_path|$p" -Valor ([ordered]@{ Caminho = $p; Existia = $false })
            Add-MpPreference -ExclusionPath $p
            if (@((Get-MpPreference).ExclusionPath) -notcontains $p) { throw 'a exclusão não apareceu (Proteção contra Adulteração ligada?)' }
        })
    }

    foreach ($p in $procNovos.Keys) {
        if (-not (Test-Path -LiteralPath $p)) { Write-WOInfo "não existe neste PC (pulado): $p"; continue }
        if (@($mp.ExclusionProcess) -contains $p) { Write-WOJa "exclusão de processo: $p"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        [void](Invoke-WOAcao -Descricao ("Add-MpPreference -ExclusionProcess '{0}' | {1}" -f $p, $procNovos[$p]) -Acao {
            Save-WOEstado -Chave "mp_excl_proc|$p" -Valor ([ordered]@{ Caminho = $p; Existia = $false })
            Add-MpPreference -ExclusionProcess $p
            if (@((Get-MpPreference).ExclusionProcess) -notcontains $p) { throw 'a exclusão não apareceu (Proteção contra Adulteração ligada?)' }
        })
    }

    foreach ($p in $retirar) {
        $ehP = @($mp.ExclusionPath) -contains $p; $ehX = @($mp.ExclusionProcess) -contains $p
        $criada = (Get-WOContexto).Estado.Contains("mp_excl_path|$p") -or (Get-WOContexto).Estado.Contains("mp_excl_proc|$p")
        if (-not ($ehP -or $ehX)) { continue }
        if (-not $criada) { Write-WOInfo "exclusão que não é deste módulo, mantida: $p"; continue }
        [void](Invoke-WOAcao -Descricao "tirar a exclusão $p (fora da 9.3; revisão de segurança)" -Acao {
            if ($ehP) { Remove-MpPreference -ExclusionPath $p } else { Remove-MpPreference -ExclusionProcess $p }
        })
    }

    Write-WOEtapa '2) Exclusões sem alvo (pasta não existe mais: se alguém a recriar, ficaria sem análise)'
    foreach ($p in @($mp.ExclusionPath)) {
        if (-not $p -or (Test-Path -LiteralPath $p)) { continue }
        [void](Invoke-WOAcao -Descricao "remover a exclusão sem alvo: $p" -Acao {
            Save-WOEstado -Chave "mp_excl_rem|$p" -Valor ([ordered]@{ Caminho = $p; Tipo = 'Path' })
            Remove-MpPreference -ExclusionPath $p
        })
    }
    foreach ($p in @($mp.ExclusionProcess)) {
        if (-not $p -or (Test-Path -LiteralPath $p)) { continue }
        [void](Invoke-WOAcao -Descricao "remover a exclusão de processo sem alvo: $p" -Acao {
            Save-WOEstado -Chave "mp_excl_rem|$p" -Valor ([ordered]@{ Caminho = $p; Tipo = 'Process' })
            Remove-MpPreference -ExclusionProcess $p
        })
    }

    Write-WOEtapa '3) Interface do Defender: só o essencial'
    [void](Set-WOReg -Caminho 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications' -Nome 'DisableEnhancedNotifications' -Tipo DWord -Valor 1 -Motivo 'sem resumos e avisos "extras"; alerta de ameaça continua')
    $aprov = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    $ap = Get-WOReg -Caminho $aprov -Nome 'SecurityHealth'
    if ($ap.Existe -and @(3, 7) -contains [int](@($ap.Valor)[0])) { Write-WOJa 'ícone da bandeja do Defender já desligado'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else { [void](Set-WOReg -Caminho $aprov -Nome 'SecurityHealth' -Tipo Binary -Valor ([byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) -Motivo 'ícone da bandeja (SecurityHealthSystray) não abre no logon; o app e os alertas seguem') }

    Write-WOEtapa '4) Conferência (sem mudar)'
    $mp2 = Get-MpPreference; $st = Get-MpComputerStatus
    Write-WOInfo ("tempo real={0} | comportamento={1} | IOAV={2} | varredura só ociosa={3} | CPU da varredura={4}% | prioridade baixa={5}" -f $st.RealTimeProtectionEnabled, (-not $mp2.DisableBehaviorMonitoring), (-not $mp2.DisableIOAVProtection), $mp2.ScanOnlyIfIdleEnabled, $mp2.ScanAvgCPULoadFactor, $mp2.EnableLowCpuPriority)
    if (-not $st.IsTamperProtected) {
        Write-WOAdiado -Oque 'Ligar a Proteção contra Adulteração do Defender (estava desligada em 29/11/2026)' -PorQue 'a seção 9.3 a quer ligada e o Windows só deixa ligar pela tela' -ComoManual 'Segurança do Windows > Proteção contra vírus e ameaças > Gerenciar configurações > Proteção contra adulteração = Ativado (DEPOIS do 32_DefenderLeve)'
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
