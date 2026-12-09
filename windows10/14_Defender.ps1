<#
MÓDULO   : 14_Defender
OBJETIVO : Implementar a seção 9.3 — Windows Defender ATIVO, com exclusões para a carga de jogo/gravação e
           assinaturas por fonte independente do Windows Update (MMPC).
RISCO    : BAIXO (religa proteção; as exclusões reduzem a varredura só onde o I/O da gravação importa)
REVERSÃO : RB_14_Defender.ps1
IMPACTO  : Encontrado em 04/10/2026: proteção em tempo real DESLIGADA por política e por preferência local,
           Tamper Protection desligado, atualização agendada de assinaturas desativada. Este módulo:
           1) Exclusões de CAMINHO: D:\Gravacoes OBS (saída do OBS), E:\ARENA-alunos\jogos (ROMs/ISOs),
              cache/proxies do Shotcut (%LOCALAPPDATA%\Meltytech\Shotcut) e a pasta do projeto.
              Exclusões de PROCESSO por caminho completo: obs64.exe, rpcs3.exe, pcsx2-qt.exe, shotcut.exe
              (mesmo efeito dos nomes pedidos na 9.3, sem dar exclusão a qualquer .exe com o mesmo nome).
              Exclusões que já existiam (pastas de jogos) são mantidas.
           2) SignatureFallbackOrder = "MMPC" + tarefa agendada diária "Update-MpSignature -UpdateSource MMPC"
              (assinaturas chegam mesmo com o Windows Update sob controle manual).
           3) Proteção em tempo real LIGADA: remove a política que a desligava e liga a preferência local.
           4) (Fase 4 da auditoria, 07/10/2026 — 9.3 "mínimo indispensável", C-15) Acesso Controlado a Pastas
              DESLIGADO (bloqueou o gravador do OBS 8 vezes e jogos salvando) e varredura agendada em prioridade
              baixa de CPU. Tempo real e assinaturas continuam.
           NÃO faz: desligar/remover o Defender (proibido — 9.3); mexer em MAPS/Spynet (camada de privacidade);
           ligar o Tamper Protection (o Windows não permite por script — passo manual, registrado).
TESTE    : Segurança do Windows → Proteção contra vírus e ameaças: "Proteção em tempo real = Ativado";
           gravação de 20 min sem encoding lag a mais que antes; Get-MpComputerStatus com assinaturas de hoje.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
# MAPS/Spynet pertencem à camada de privacidade (módulo 13 / O&O): fora do escopo deste módulo.
Initialize-WinOpt -Modulo '14_Defender' -Apply:$Apply -RegistroProibido @('HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet')

# Caminhos REAIS conferidos em 07/10/2026 (Fase 4 da auditoria): os emuladores e a biblioteca de ROMs/ISOs (205,8 GB:
# PS2, PS3, Xbox 360, PSP...) ficam no NVMe, dentro do projeto ARENA-unificado do Rafael; a pasta E:\ARENA-alunos de
# 04/10 não existe mais. Só a CONFIGURAÇÃO do Defender aponta para lá — nenhum arquivo do ARENA é tocado.
$arena = 'C:\Projetos\Criador De Apps Pedagógicos\ARENA\ARENA-unificado'
$pastas = @('D:\Gravacoes OBS', (Join-Path $arena 'jogos'), (Join-Path $env:LOCALAPPDATA 'Meltytech\Shotcut'), (Get-WORaiz))
$processos = @('C:\Program Files\obs-studio\bin\64bit\obs64.exe', (Join-Path $arena 'emuladores\RPCS3\RPCS3\rpcs3.exe'),
               (Join-Path $arena 'emuladores\PCSX2\PCSX2\pcsx2-qt.exe'), 'C:\Program Files\Shotcut\shotcut.exe')
# Exclusões que ESTE módulo criou em 04/10 e cujo alvo deixou de existir: saem (uma exclusão de pasta inexistente no
# SSD USB passaria a valer se alguém recriasse a pasta, sem varredura). O estado de 04/10 continua gravado (o RB_14
# sabe que foram criadas pelo módulo; remover de novo é inofensivo).
$antigas = @('E:\ARENA-alunos\jogos', 'E:\ARENA-alunos\emuladores\RPCS3\RPCS3\rpcs3.exe', 'E:\ARENA-alunos\emuladores\PCSX2\PCSX2\pcsx2-qt.exe')
$tarefaCaminho = '\WinOptimizador\'
$tarefaNome = 'Defender - assinaturas via MMPC'

try {
    $mp = Get-MpPreference -ErrorAction Stop

    # ------------------------------------------------------------------------
    Write-WOEtapa '1) Exclusões (antes de religar o tempo real, para não pesar no I/O da gravação)'
    foreach ($p in $pastas) {
        if (-not (Test-Path -LiteralPath $p)) { Write-WOAdiado -Oque "Exclusão de pasta do Defender (9.3): $p" -PorQue 'a pasta não existe agora (mudou de lugar?)' -ComoManual 'Achar o caminho novo e corrigir $pastas no 14_Defender.ps1; rodar de novo.'; continue }
        if (@($mp.ExclusionPath) -contains $p) { Write-WOJa "exclusão de pasta: $p"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        [void](Invoke-WOAcao -Descricao "Add-MpPreference -ExclusionPath '$p'" -Acao {
            Save-WOEstado -Chave "mp_excl_path|$p" -Valor ([ordered]@{ Caminho = $p; Existia = $false })
            Add-MpPreference -ExclusionPath $p -ErrorAction Stop
            if (@((Get-MpPreference).ExclusionPath) -notcontains $p) { throw 'a exclusão não apareceu (bloqueada?)' }
        })
    }
    foreach ($p in $processos) {
        if (-not (Test-Path -LiteralPath $p)) { Write-WOAdiado -Oque "Exclusão de processo do Defender (9.3): $p" -PorQue 'o executável não existe agora (mudou de lugar?)' -ComoManual 'Achar o caminho novo e corrigir $processos no 14_Defender.ps1; rodar de novo.'; continue }
        if (@($mp.ExclusionProcess) -contains $p) { Write-WOJa "exclusão de processo: $p"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        [void](Invoke-WOAcao -Descricao "Add-MpPreference -ExclusionProcess '$p'" -Acao {
            Save-WOEstado -Chave "mp_excl_proc|$p" -Valor ([ordered]@{ Caminho = $p; Existia = $false })
            Add-MpPreference -ExclusionProcess $p -ErrorAction Stop
            if (@((Get-MpPreference).ExclusionProcess) -notcontains $p) { throw 'a exclusão não apareceu (bloqueada?)' }
        })
    }
    foreach ($v in $antigas) {
        if (Test-Path -LiteralPath $v) { Write-WOInfo "alvo antigo voltou a existir, exclusão mantida: $v"; continue }
        $ehPasta = @($mp.ExclusionPath) -contains $v; $ehProc = @($mp.ExclusionProcess) -contains $v
        if (-not ($ehPasta -or $ehProc)) { Write-WOJa "exclusão antiga já removida: $v"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        [void](Invoke-WOAcao -Descricao "remover exclusão antiga sem alvo (criada por este módulo em 04/10): $v" -Acao {
            if ($ehPasta) { Remove-MpPreference -ExclusionPath $v -ErrorAction Stop }
            if ($ehProc)  { Remove-MpPreference -ExclusionProcess $v -ErrorAction Stop }
            $mpDepois = Get-MpPreference
            if (@($mpDepois.ExclusionPath) -contains $v -or @($mpDepois.ExclusionProcess) -contains $v) { throw 'a exclusão continua (bloqueada?)' }
        })
    }
    if (@($mp.ExclusionPath).Count -gt 0) { Write-WOInfo ("exclusões que já existiam (mantidas): {0}" -f ((@($mp.ExclusionPath) | Where-Object { $pastas -notcontains $_ -and $antigas -notcontains $_ }) -join ' | ')) }

    # ------------------------------------------------------------------------
    Write-WOEtapa '2) Assinaturas por fonte independente do Windows Update (MMPC)'
    if ("$($mp.SignatureFallbackOrder)" -eq 'MMPC') { Write-WOJa 'SignatureFallbackOrder = MMPC'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        [void](Invoke-WOAcao -Descricao "SignatureFallbackOrder: '$($mp.SignatureFallbackOrder)' -> 'MMPC' | Windows Update está sob controle manual (9.1)" -Acao {
            Save-WOEstado -Chave 'mp_fallback' -Valor ([ordered]@{ Valor = "$($mp.SignatureFallbackOrder)" })
            Set-MpPreference -SignatureFallbackOrder 'MMPC' -ErrorAction Stop
        })
    }
    $tk = Get-ScheduledTask -TaskPath $tarefaCaminho -TaskName $tarefaNome -ErrorAction SilentlyContinue
    if ($tk) { Write-WOJa "tarefa agendada '$tarefaNome' existe"; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        [void](Invoke-WOAcao -Descricao "criar tarefa $tarefaCaminho$tarefaNome (diária 06:00, roda ao ligar se perdeu o horário, como SYSTEM, só com rede)" -Acao {
            Save-WOEstado -Chave "tarefa_criada|$tarefaCaminho|$tarefaNome" -Valor ([ordered]@{ Caminho = $tarefaCaminho; Nome = $tarefaNome; Existia = $false })
            $acao = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
                -Argument '-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "Update-MpSignature -UpdateSource MMPC"'
            $gatilho = New-ScheduledTaskTrigger -Daily -At '06:00'
            # Prioridade 7 (abaixo do normal) e limite de 30 min: nunca disputa CPU com uma sessão de jogo.
            $config = New-ScheduledTaskSettingsSet -StartWhenAvailable -RunOnlyIfNetworkAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 30) -Priority 7
            $quem = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
            Register-ScheduledTask -TaskPath $tarefaCaminho -TaskName $tarefaNome -Action $acao -Trigger $gatilho -Settings $config -Principal $quem `
                -Description 'WinOptimizador módulo 14 (seção 9.3): assinaturas do Defender via MMPC, independente do Windows Update.' -ErrorAction Stop | Out-Null
        })
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa '3) Proteção em tempo real — LIGAR (decisão final da seção 9.3)'
    [void](Remove-WOReg -Caminho 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection' -Nome 'DisableRealtimeMonitoring' `
        -Motivo 'política que DESLIGAVA o tempo real (deixada por ferramenta anterior) — contraria a 9.3')
    $mpAgora = Get-MpPreference
    if ($mpAgora.DisableRealtimeMonitoring -eq $false) {
        Write-WOJa 'preferência local: tempo real ligado'; (Get-WOContexto).Contadores.JaNoAlvo++
    } elseif (-not (Test-WOApply)) {
        Write-WOPlano "Set-MpPreference -DisableRealtimeMonitoring `$false (preferência local hoje: $($mp.DisableRealtimeMonitoring))"
        (Get-WOContexto).Contadores.Planejadas++
    } else {
        [void](Invoke-WOAcao -Descricao 'Set-MpPreference -DisableRealtimeMonitoring $false' -Acao {
            Save-WOEstado -Chave 'mp_rtp_local' -Valor ([ordered]@{ DisableRealtimeMonitoring = [bool]$mp.DisableRealtimeMonitoring })
            Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction Stop
        })
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa '4) Atualizar assinaturas agora (MMPC) e conferir'
    if (Test-WOApply) {
        try { Update-MpSignature -UpdateSource MMPC -ErrorAction Stop; Write-WOOk 'Update-MpSignature -UpdateSource MMPC concluído' }
        catch { Write-WOAviso "atualização de assinaturas falhou agora ($($_.Exception.Message)) — a tarefa diária tenta de novo" }
        Start-Sleep -Seconds 3
        $st = Get-MpComputerStatus
        Write-WOInfo ("Tempo real: {0} | Antivírus: {1} | Tamper Protection: {2} | Assinaturas: {3} ({4})" -f $st.RealTimeProtectionEnabled, $st.AntivirusEnabled, $st.IsTamperProtected, $st.AntivirusSignatureVersion, $st.AntivirusSignatureLastUpdated)
        if (-not $st.RealTimeProtectionEnabled) { Write-WOErro 'tempo real continua DESLIGADO após as mudanças — conferir Segurança do Windows'; (Get-WOContexto).Contadores.Erros++ }
    } else { Write-WOPlano 'Update-MpSignature -UpdateSource MMPC (uma vez agora)' }

    # ------------------------------------------------------------------------
    # Fase 4 da auditoria (07/10/2026) — CLAUDE.md 9.3 ("Deixe apenas o mínimo indispensável para funcionar
    # apenas para ser bem leve") e 12.8; conflito C-15: ficam o tempo real e as assinaturas; os EXTRAS saem.
    Write-WOEtapa '5) Defender leve: só o mínimo indispensável (tempo real + assinaturas ficam)'
    $mpL = Get-MpPreference
    # Acesso Controlado a Pastas (anti-ransomware): bloqueia gravação de programa "não autorizado" em Documentos,
    # Vídeos, Imagens, Área de Trabalho e pastas extras. Histórico (log do Defender, eventos 1123/1124, de 09/06 a
    # 05/09/2026): 32 bloqueios — 7 do obs-ffmpeg-mux.exe e 1 do obs64.exe, jogos salvando configuração (GTA SA,
    # Batman AA), PowerShell e USBDeview. Hoje o OBS já está liberado e a saída de gravação (D:) não é pasta
    # protegida; o que SUSTENTA a mudança é a 9.3 ("mínimo indispensável", C-15) e o risco de o próximo programa novo
    # (emulador salvando em Documentos, Shotcut) ser bloqueado sem aviso no meio de uma sessão.
    # Custo de segurança aceito pelo dono na 9.3 ("mínimo indispensável"): a proteção em tempo real continua.
    if ([int]$mpL.EnableControlledFolderAccess -eq 0) { Write-WOJa 'Acesso Controlado a Pastas desligado'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        [void](Invoke-WOAcao -Descricao ("Acesso Controlado a Pastas: {0} -> Disabled | bloqueou o OBS 8 vezes e jogos salvando; extra fora do mínimo (9.3)" -f $mpL.EnableControlledFolderAccess) -Acao {
            Save-WOEstado -Chave 'mp_cfa' -Valor ([ordered]@{ Valor = [int]$mpL.EnableControlledFolderAccess })
            Set-MpPreference -EnableControlledFolderAccess Disabled -ErrorAction Stop
            if ([int](Get-MpPreference).EnableControlledFolderAccess -ne 0) { throw 'continua ligado — desligar pela tela: Segurança do Windows → Proteção contra vírus e ameaças → Proteção contra ransomware → Acesso controlado a pastas = Desativado (não mexer no Tamper Protection, 9.3)' }
        })
    }
    # Varredura agendada em prioridade BAIXA de CPU (documentado: Set-MpPreference -EnableLowCpuPriority): a
    # varredura diária das 02:00 só roda com o PC ocioso (ScanOnlyIfIdleEnabled já estava True) e, se rodar com
    # alguém usando, não disputa CPU com jogo/encoder.
    if ($mpL.EnableLowCpuPriority) { Write-WOJa 'varredura agendada em prioridade baixa de CPU'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        [void](Invoke-WOAcao -Descricao 'EnableLowCpuPriority: False -> True | varredura agendada nunca disputa CPU com jogo/OBS' -Acao {
            Save-WOEstado -Chave 'mp_lowcpu' -Valor ([ordered]@{ Valor = [bool]$mpL.EnableLowCpuPriority })
            Set-MpPreference -EnableLowCpuPriority $true -ErrorAction Stop
            if (-not (Get-MpPreference).EnableLowCpuPriority) { throw 'continua False (bloqueado?)' }
        })
    }
    Write-WOInfo ("mantidos (já no mínimo): nuvem/MAPS={0}, envio de amostras={1} (2 = nunca), proteção de rede={2}, PUA={3}, varredura só ociosa={4}, carga média de CPU da varredura={5}%" -f $mpL.MAPSReporting, $mpL.SubmitSamplesConsent, $mpL.EnableNetworkProtection, $mpL.PUAProtection, $mpL.ScanOnlyIfIdleEnabled, $mpL.ScanAvgCPULoadFactor)

    # ------------------------------------------------------------------------
    Write-WOEtapa '6) Tamper Protection'
    $tp = (Get-MpComputerStatus).IsTamperProtected
    if ($tp) { Write-WOJa 'Tamper Protection ligado'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        Write-WOAdiado -Oque 'Ligar o Tamper Protection do Defender' `
            -PorQue 'A seção 9.3 quer o Tamper Protection ligado, mas o Windows NÃO permite ligá-lo por script (só pela interface ou por gerenciamento corporativo). Não é falha do módulo — é proteção do próprio Windows.' `
            -ComoManual 'Segurança do Windows → Proteção contra vírus e ameaças → Gerenciar configurações → Proteção contra adulteração = Ativado. Faça DEPOIS deste módulo (com ele ligado, scripts não mudam mais o tempo real — é o objetivo).'
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
