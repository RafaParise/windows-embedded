<#
MÓDULO   : 03_Registro
OBJETIVO : Registro de DESEMPENHO apenas (MMCSS e quantum do escalonador). Telemetria é do módulo 13.
RISCO    : BAIXO
REVERSÃO : RB_03_Registro.ps1 (reg import de _baseline\registro\mm_profile.reg e priority_ctrl.reg +
           remoção de valores que não existiam)
IMPACTO  : SystemResponsiveness 0 -> 20 (correção da auditoria em 07/10/2026; em 04/10 o módulo tinha posto 10 com a
           justificativa invertida — conflito C-07). VALE APÓS O REINÍCIO (o MMCSS lê ao iniciar): medir só
           depois de reiniciar. Nada mais muda de valor; os demais itens são confirmados.
           Tarefas agendadas de "experiência do cliente" são só LISTADAS (nenhuma é desativada).
TESTE    : LatencyMon idle 10 min; comparar com a referência em _metricas\. Se a latência DPC piorar,
           rodar RB_03 e isolar linha a linha.

ESCOPO PROIBIDO (seção 12 — dono é o módulo 13): DataCollection, AdvertisingInfo, Content Delivery Manager,
sugestões do Explorer/Iniciar. Bloqueado por código (-RegistroProibido).
Não toca em bcdedit nem em serviço (escopo do módulo 02).
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '03_Registro' -Apply:$Apply -RegistroProibido @(
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection',
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer',
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent',
    'HKCU:\Software\Policies\Microsoft\Windows\CloudContent'
)

$MM    = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
$GAMES = "$MM\Tasks\Games"
$PRIO  = 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl'

try {
    # ------------------------------------------------------------------------
    Write-WOEtapa 'MMCSS — perfil multimídia do sistema'
    # SystemResponsiveness — ORIGINAL LIDO EM 04/10/2026: 0.
    # Documentação do MMCSS (Microsoft, "Multimedia Class Scheduler Service", atualizada em 14/07/2025): é o % de
    # CPU GARANTIDO às tarefas de baixa prioridade (as que NÃO são MMCSS — o encoder x264 do OBS é uma delas)
    # enquanto há threads MMCSS (áudio, captura, jogos registrados) ativas; "valores abaixo de 10 e acima de 100
    # viram 20". Ou seja: o original 0 já valia 20. A versão de 04/10 pôs 10 achando que "garantia fatia ao OBS"
    # — o efeito é o CONTRÁRIO: reserva só 10% ao encoder (conflito C-07). Correção de 07/10/2026: 20 explícito
    # (= comportamento padrão do Windows, nível 1 de confiança: documentado). A/B 20 × 30 só com o log do OBS.
    [void](Set-WOReg -Caminho $MM -Nome 'SystemResponsiveness' -Tipo DWord -Valor 20 -Motivo 'reserva 20% às tarefas não-MMCSS (inclui o x264 do OBS) = padrão documentado; o original 0 já valia 20 (C-07)')

    # NetworkThrottlingIndex — ORIGINAL LIDO EM 04/10/2026: 10 (= padrão do Windows). MANTIDO.
    # O throttling de 10 pacotes/ms protege áudio/vídeo dos DPCs da rede enquanto há multimídia tocando.
    # A rede é Wi-Fi (Intel AX210): desligar (0xFFFFFFFF) só ajudaria download/streaming pesado durante a
    # sessão — não é o caso (gravação local) — e pode PIORAR a latência DPC (métrica 4). Medir antes de mudar.
    [void](Set-WOReg -Caminho $MM -Nome 'NetworkThrottlingIndex' -Tipo DWord -Valor 10 -Motivo 'mantido no padrão (protege áudio/vídeo de DPC de rede) — original 10')

    # ------------------------------------------------------------------------
    Write-WOEtapa 'MMCSS — tarefa "Games"'
    # Valores ORIGINAIS LIDOS EM 04/10/2026 (já ajustados por ferramenta anterior; padrão do Windows entre parênteses):
    #   GPU Priority = 8 (8) | Priority = 6 (2) | Scheduling Category = High (Medium) | SFIO Priority = High (Normal)
    # Valem para threads que se registram na tarefa MMCSS "Games". Estão no alvo — só confirmados.
    [void](Set-WOReg -Caminho $GAMES -Nome 'GPU Priority' -Tipo DWord -Valor 8 -Motivo 'prioridade de GPU da tarefa Games (padrão 8; valores acima não têm efeito documentado) — original 8')
    [void](Set-WOReg -Caminho $GAMES -Nome 'Priority' -Tipo DWord -Valor 6 -Motivo 'prioridade de CPU da tarefa Games — original 6')
    [void](Set-WOReg -Caminho $GAMES -Nome 'Scheduling Category' -Tipo String -Valor 'High' -Motivo 'categoria de agendamento MMCSS — original High')
    [void](Set-WOReg -Caminho $GAMES -Nome 'SFIO Priority' -Tipo String -Valor 'High' -Motivo 'prioridade de I/O agendado — original High')

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Quantum do escalonador (Win32PrioritySeparation)'
    # ORIGINAL LIDO EM 04/10/2026: 38 (0x26) = padrão de cliente: quantum curto, variável, foreground 3:1.
    # MANTIDO. Alternativa a MEDIR só se o perfil A (x264) acusar encoding lag: 0x28 (curto, fixo, 1:1 —
    # tira o bônus do jogo em primeiro plano e devolve tempo ao OBS em segundo plano). Sem medição, o
    # padrão é o valor de menor risco.
    [void](Set-WOReg -Caminho $PRIO -Nome 'Win32PrioritySeparation' -Tipo DWord -Valor 38 -Motivo 'mantido 0x26 (padrão cliente) — 0x28 é a alternativa a medir — original 0x26')

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Tarefas agendadas de experiência do cliente — SOMENTE LISTAGEM (nada é desativado)'
    $padroes = 'Application Experience|Autochk|CloudExperienceHost|Device Information|Diagnosis|Feedback|Flighting|Maintenance\\WinSAT|Maps|\\PI\\|Power Efficiency|Speech|Sustainability|WindowsAI|Location'
    $preservar = @('Secure-Boot-Update')   # atualização de chaves de Secure Boot: segurança, nunca candidata
    $cands = Get-ScheduledTask | Where-Object { $_.State -ne 'Disabled' -and ($_.TaskPath -match $padroes) -and ($preservar -notcontains $_.TaskName) } | Sort-Object TaskPath, TaskName
    $saida = foreach ($t in $cands) { "{0}{1}" -f $t.TaskPath, $t.TaskName }
    $saida | ForEach-Object { Write-WOInfo "candidata: $_" }
    Write-WOInfo ("{0} tarefas candidatas. Desativar é decisão sua (seção 12: o O&O/módulo 13 é dono da telemetria;" -f @($cands).Count)
    Write-WOInfo 'aqui só se lista). Lista salva em _logs\03_tarefas_candidatas.txt.'
    if (Test-WOApply) {
        $arq = Join-Path (Get-WORaiz) '_logs\03_tarefas_candidatas.txt'
        $cab = @("Tarefas de 'experiência do cliente' habilitadas em $(Get-Date -Format 'yyyy-MM-dd HH:mm') — CANDIDATAS, nenhuma foi desativada.",
                 "Para desativar uma (reversível): Disable-ScheduledTask -TaskPath '<caminho>' -TaskName '<nome>'",
                 "Para reativar: Enable-ScheduledTask -TaskPath '<caminho>' -TaskName '<nome>'", '')
        [IO.File]::WriteAllLines($arq, [string[]]($cab + $saida), (New-Object Text.UTF8Encoding($true)))
    }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
