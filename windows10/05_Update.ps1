<#
MÓDULO   : 05_Update
OBJETIVO : Windows Update sob controle manual com build FIXADA (seção 9.1) — serviço vivo, sem reinício forçado.
RISCO    : BAIXO
REVERSÃO : RB_05_Update.ps1
IMPACTO  : Ordem da seção 9.1:
           1) AU: NoAutoUpdate=1 + AUOptions=2 (notifica, não baixa nem instala sozinho).
           2) TargetReleaseVersion=1 + ProductVersion="Windows 11" + TargetReleaseVersionInfo = versão LIDA de
              _baseline\sistema.txt (hoje 25H2; a política antiga apontava 24H2 — descompasso corrigido).
           3) Adiamento (recurso 365 dias, qualidade 7 dias) + sem reinício com usuário logado + tarefas de
              reinício/despertar do Update Orchestrator desativadas (o serviço continua vivo).
           4) DefaultMediaCost: pertence ao TrustedInstaller — só DETECTADO e avisado (módulo 06, não forçado aqui).
              Nesta máquina a rede é Wi-Fi: a trava de Ethernet não teria efeito.
           NUNCA: Set-Service wuauserv Disabled (bloqueado por código na biblioteca — seção 4.4).
           Mantido como estava: DisableWindowsUpdateAccess=1 (política anterior a este projeto: a tela do Windows
           Update fica bloqueada; para atualizar manualmente, ver RELATORIO_FINAL.md).
TESTE    : Configurações → Windows Update → "Procurar atualizações" falha/não retorna nada; Store abre;
           reiniciar 2x e confirmar que o WaaSMedicSvc não reverteu as políticas (rodar este script em
           DryRun: tudo deve aparecer "já no alvo").
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
# DefaultMediaCost é do módulo 06 (posse do TrustedInstaller): proibido escrever aqui.
Initialize-WinOpt -Modulo '05_Update' -Apply:$Apply -RegistroProibido @('HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\NetworkList\DefaultMediaCost')

$WU = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$AU = "$WU\AU"
$UO = '\Microsoft\Windows\UpdateOrchestrator\'

try {
    # ------------------------------------------------------------------------
    Write-WOEtapa 'Edição e versão (lidas de _baseline\sistema.txt)'
    $sis = Join-Path (Get-WORaiz) '_baseline\sistema.txt'
    if (-not (Test-Path $sis)) { throw '_baseline\sistema.txt ausente — rode 00_Baseline.ps1 antes.' }
    $txt = Get-Content $sis -Raw
    $edicao = if ($txt -match 'Edicao\s*:\s*(.+)') { $Matches[1].Trim() } else { '' }
    $versao = if ($txt -match 'Versao\s*:\s*(\S+)') { $Matches[1].Trim() } else { '' }
    $build  = if ($txt -match 'Build\s*:\s*(\S+)') { $Matches[1].Trim() } else { '' }
    Write-WOInfo "Edição: $edicao | versão: $versao | build: $build"
    if ($edicao -match 'Home') {
        Write-WOAviso 'Edição HOME: TargetReleaseVersion/adiamentos podem ser ignorados — trava alternativa: rede limitada + pausa manual. Nada aplicado nesse caso.'
        throw 'Edição Home detectada — revisar a seção 9.1 antes de aplicar.'
    }
    Write-WOInfo 'Edição Enterprise/Pro: as políticas da seção 9.1 são honradas.'
    if ($versao -notmatch '^\d{2}H\d$') { throw "Versão '$versao' não está no formato 24H2/25H2 — TargetReleaseVersionInfo não será inventado." }

    # ------------------------------------------------------------------------
    Write-WOEtapa '1) Atualizações automáticas: notificar, não baixar nem instalar'
    [void](Set-WOReg -Caminho $AU -Nome 'NoAutoUpdate' -Tipo DWord -Valor 1 -Motivo 'Atualizações Automáticas desligadas (o serviço segue vivo para busca manual)')
    [void](Set-WOReg -Caminho $AU -Nome 'AUOptions' -Tipo DWord -Valor 2 -Motivo '2 = notificar antes de baixar e de instalar (seção 9.1)')

    # ------------------------------------------------------------------------
    Write-WOEtapa "2) Build fixada na versão de recurso atual ($versao)"
    [void](Set-WOReg -Caminho $WU -Nome 'TargetReleaseVersion' -Tipo DWord -Valor 1 -Motivo 'liga a fixação de versão de recurso')
    [void](Set-WOReg -Caminho $WU -Nome 'ProductVersion' -Tipo String -Valor 'Windows 11' -Motivo 'produto alvo (exigido junto do TargetReleaseVersionInfo no Win11)')
    [void](Set-WOReg -Caminho $WU -Nome 'TargetReleaseVersionInfo' -Tipo String -Valor $versao -Motivo "fica no ramo $versao (lido do baseline): nada de upgrade de recurso surpresa")

    # ------------------------------------------------------------------------
    Write-WOEtapa '3) Adiamento e reinício'
    # Recurso: 365 dias (máximo) — redundante com a build fixada, de propósito (duas travas).
    [void](Set-WOReg -Caminho $WU -Nome 'DeferFeatureUpdates' -Tipo DWord -Valor 1 -Motivo 'adia atualizações de recurso')
    [void](Set-WOReg -Caminho $WU -Nome 'DeferFeatureUpdatesPeriodInDays' -Tipo DWord -Valor 365 -Motivo '365 dias (máximo)')
    # Qualidade: 7 dias — evita patch de "dia zero" quebrado sem atrasar demais correção de segurança.
    [void](Set-WOReg -Caminho $WU -Nome 'DeferQualityUpdates' -Tipo DWord -Valor 1 -Motivo 'adia atualizações de qualidade')
    [void](Set-WOReg -Caminho $WU -Nome 'DeferQualityUpdatesPeriodInDays' -Tipo DWord -Valor 7 -Motivo '7 dias: segurança sem pressa e sem patch quebrado do dia 1')
    [void](Set-WOReg -Caminho $AU -Nome 'NoAutoRebootWithLoggedOnUsers' -Tipo DWord -Valor 1 -Motivo 'nunca reinicia com você logado (gravação nunca é interrompida)')

    Write-WOEtapa '3b) Tarefas de reinício/despertar do Update Orchestrator (serviço continua vivo)'
    # 'Schedule Work' SAIU desta lista na Fase 4 da auditoria (07/10/2026): o próprio Windows reescreve o arquivo
    # dessa tarefa e a religa (visto em 05/10 05:28:35), então desativá-la não é durável; travar o arquivo exigiria
    # ACL em System32 (proibido, seção 3). Ela não é tarefa de REINÍCIO (a 9.1 manda desativar as de reinício) e o
    # trabalho que ela agenda já está travado pela política (NoAutoUpdate=1, AUOptions=2, build fixada). Mantê-la
    # na lista só gerava "deriva" falsa na regressão. O RB_05 a religa (original de 04/10) e depois o Windows decide.
    foreach ($t in 'Reboot', 'Reboot_AC', 'Reboot_Battery', 'Schedule Wake To Work', 'USO_UxBroker', 'MusUx_UpdateInterval') {
        $ok = Set-WOTarefa -Caminho $UO -Nome $t -Habilitada $false -Motivo 'reinício/despertar/execução automática de instalação'
        if (-not $ok -and (Test-WOApply)) {
            Write-WOAdiado -Oque "Desativar a tarefa $UO$t" `
                -PorQue 'O Windows protege as tarefas do Update Orchestrator: Administrador recebe "acesso negado". Forçar exigiria tomar posse de arquivos em C:\Windows\System32\Tasks (proibido — seção 8).' `
                -ComoManual "Com a política NoAutoUpdate=1 + AUOptions=2 o reinício automático já não acontece. Se quiser mesmo assim: Agendador de Tarefas → Biblioteca → Microsoft → Windows → UpdateOrchestrator → $t → Desabilitar (se a interface permitir)."
        }
    }
    foreach ($t in 'Schedule Scan', 'Schedule Scan Static Task') { Write-WOInfo "mantida: $UO$t (só procura e notifica — você decide instalar)" }

    # ------------------------------------------------------------------------
    Write-WOEtapa '4) DefaultMediaCost (trava secundária) — somente detecção'
    $dmc = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\NetworkList\DefaultMediaCost'
    $dono = (Get-Acl -Path $dmc).Owner   # -LiteralPath não funciona com o provedor de Registro no PS 5.1
    $eth = (Get-WOReg -Caminho $dmc -Nome 'Ethernet').Valor
    $wifi = (Get-WOReg -Caminho $dmc -Nome 'WiFi').Valor
    Write-WOInfo "dono da chave: $dono | Ethernet=$eth | WiFi=$wifi (1 = ilimitada, 2 = limitada)"
    $redes = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up'
    Write-WOInfo ("adaptadores físicos ativos: {0}" -f (($redes | ForEach-Object { "$($_.Name) ($($_.InterfaceDescription))" }) -join '; '))
    Write-WOAdiado -Oque 'DefaultMediaCost: marcar a conexão como LIMITADA (trava secundária contra download automático)' `
        -PorQue "A chave pertence a '$dono' — a seção 9.1 manda usar o módulo 06 e não forçar aqui. E nesta máquina a rede é Wi-Fi: mudar o padrão de Ethernet não teria efeito algum." `
        -ComoManual 'Para Wi-Fi não precisa de posse de chave: Configurações → Rede e Internet → Wi-Fi → (sua rede) → "Conexão limitada" = Ativado. Desfazer: mesma tela, Desativado. Efeito colateral: Store/OneDrive pausam downloads nessa rede; Steam e navegador não mudam.'

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Políticas que já existiam e foram mantidas'
    foreach ($n in 'DisableWindowsUpdateAccess', 'ExcludeWUDriversInQualityUpdate', 'DeferUpgrade', 'DeferUpgradePeriod', 'DeferUpdatePeriod', 'SetAllowOptionalContent', 'AllowOptionalContent') {
        $r = Get-WOReg -Caminho $WU -Nome $n
        if ($r.Existe) { Write-WOInfo "$n = $($r.Valor) (anterior a este projeto — não alterado)" }
    }
    Write-WOAviso 'DisableWindowsUpdateAccess=1 bloqueia a tela do Windows Update. Para atualizar quando VOCÊ decidir: ver passo a passo no RELATORIO_FINAL.md.'
    $svc = Get-WOServico -Nome 'wuauserv'
    Write-WOInfo "wuauserv: $($svc.Inicio) / $($svc.Estado) — vivo (seção 4.4)."
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
