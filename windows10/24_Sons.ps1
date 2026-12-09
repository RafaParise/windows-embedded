<#
MÓDULO   : 24_Sons
OBJETIVO : Esquema de sons do Windows 98 ("Windows 98 (WinOptimizador)") com os sons clássicos que o próprio Windows
           ainda traz em C:\Windows\Media, + som de ligar do 98 por tarefa de logon (se o Rafael fornecer o arquivo).
RISCO    : BAIXO — só HKCU\AppEvents (sons do usuário) e, opcional, uma tarefa de logon SEM elevação que toca 1 som e
           termina (nenhum processo residente).
REVERSÃO : RB_24_Sons.ps1 (cada valor volta ao lido antes; a tarefa e as chaves criadas saem)
IMPACTO  : Bipe padrão = ding; erro/aviso/informação = chord (o "acorde" do 98); notificações modernas = ding (o 98
           não tinha notificações); USB, UAC, desbloqueio e "Pergunta" ficam em silêncio (não existiam no 98). Alarmes,
           chamadas e sons de voz NÃO mudam (silenciar quebraria função). O Painel Som mostra o esquema
           "Windows 98 (WinOptimizador)".
TESTE    : Painel Som (mmsys.cpl → Sons) com o esquema novo; uma caixa de erro toca o "chord"; ao entrar na conta toca
           o som do 98 (se o arquivo existir em Win97\assets_usuario\sons\).
FONTE    : Eventos: HKCU\AppEvents\Schemes\Apps\.Default\<evento>\.Current (estrutura documentada pela Microsoft em
           "Using PlaySound to Play System Sounds", learn.microsoft.com/windows/win32/multimedia). Mapeamento do 98 por
           fontes secundárias (não há tabela oficial evento a evento): Asterisco = chord.wav (DataDoctors, Win98);
           .Default = ding e Asterisco/Exclamação = chord (exportação de esquema "Windows" clássico); esquema padrão do
           98 "mínimo, muitas ações sem som" (IRCAM, Win98 SE); som de ligar = The Microsoft Sound.wav e de sair =
           logoff.wav (Winhistory; BetaArchive). O Windows 11 não toca mais "Sair do Windows"/"Logoff" (Win 8+):
           o som de sair fica fora (registrado). Ativos: os .wav de C:\Windows\Media são do próprio Windows; o som de
           ligar do 98 é da Microsoft — o agente NÃO baixa; usa só se o Rafael puser em Win97\assets_usuario\sons\.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
# APOSENTADO em 29/11/2026 (CLAUDE.md 13.2): a imitação do Windows 97 foi revogada pelo Rafael. Sem -Apply o
# script ainda mostra o que faria; com -Apply ele recusa. Para TIRAR o que restou, use o RB_ deste módulo.
if ($Apply) { Write-Host '[X] Módulo visual aposentado (CLAUDE.md 13.2, 29/11/2026): nada foi alterado. Para desfazer o que restou use o RB_.' -ForegroundColor Red; exit 3 }
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
# Aparência/sons não escrevem política
Initialize-WinOpt -Modulo '24_Sons' -Apply:$Apply -RegistroProibido @('HKLM:\', 'HKCU:\Software\Policies')
$ErrorActionPreference = 'Stop'

$media = Join-Path $env:SystemRoot 'Media'
$EVT = 'HKCU:\AppEvents\Schemes\Apps\.Default'
$esquema = 'WinOpt98'                                   # nome interno do esquema
$rotulo = 'Windows 98 (WinOptimizador)'                 # nome que aparece no Painel Som
$pastaSons = Join-Path $PSScriptRoot 'Win97\assets_usuario\sons'
$somLigar = Join-Path $pastaSons 'The Microsoft Sound.wav'
$tarefaCaminho = '\WinOptimizador\'; $tarefaNome = 'Som de ligar do 98'

$ding = Join-Path $media 'ding.wav'; $chord = Join-Path $media 'chord.wav'
# evento → arquivo ('' = silêncio). Comentário = confiança do mapeamento.
$mapa = [ordered]@{
    '.Default'              = $ding     # "Som padrão" do 98 = ding (alta)
    'SystemAsterisk'        = $chord    # Asterisco = chord (alta: DataDoctors, Win98)
    'SystemExclamation'     = $chord    # Exclamação = chord (média: esquema clássico)
    'SystemHand'            = $chord    # Parada crítica = chord (média)
    'SystemQuestion'        = ''        # Pergunta: sem som no 98 (média)
    'SystemNotification'    = $ding     # não existia no 98: bipe do 98 (escolha do projeto)
    'Notification.Default'  = $ding     # notificação moderna → bipe do 98 (escolha do projeto)
    'Notification.IM'       = $ding
    'Notification.Mail'     = $ding
    'Notification.Reminder' = $ding
    'Notification.SMS'      = $ding
    'MailBeep'              = $ding
    'MessageNudge'          = $ding
    'FaxBeep'               = $ding
    'Notification.Proximity' = ''       # não existia no 98
    'ProximityConnection'   = ''
    'DeviceConnect'         = ''        # USB: não existia no 98
    'DeviceDisconnect'      = ''
    'DeviceFail'            = ''
    'WindowsUAC'            = ''        # UAC: não existia no 98
    'WindowsUnlock'         = ''        # bloqueio: não existia no 98
    'WindowsLogon'          = ''        # o som de ligar do 98 toca pela tarefa de logon (o evento do Win11 tocaria outro)
}

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE o módulo.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}

try {
    Write-WOEtapa 'Arquivos de som do 98 que o próprio Windows traz'
    foreach ($f in $ding, $chord) { if (-not (Test-Path -LiteralPath $f)) { throw "som ausente: $f" } else { Write-WOInfo "ok: $f" } }

    Write-WOEtapa ('Esquema "{0}"' -f $rotulo)
    [void](Set-WOReg -Caminho "HKCU:\AppEvents\Schemes\Names\$esquema" -Nome '' -Tipo String -Valor $rotulo -Motivo 'nome do esquema no Painel Som')
    foreach ($ev in $mapa.Keys) {
        if (-not (Test-Path -LiteralPath (Join-Path $EVT $ev))) { Write-WOInfo "evento $ev não existe nesta build — pulado"; continue }
        # o arquivo do esquema nomeado (para o Painel Som listar) e o .Current (o que toca de fato)
        [void](Set-WOReg -Caminho (Join-Path $EVT "$ev\$esquema") -Nome '' -Tipo String -Valor $mapa[$ev] -Motivo 'esquema 98')
        [void](Set-WOReg -Caminho (Join-Path $EVT "$ev\.Current") -Nome '' -Tipo String -Valor $mapa[$ev] -Motivo 'som do 98')
    }
    # Revisão independente (08/10/2026): o Painel Som, ao reselecionar um esquema, aplica-o a TODOS os eventos — evento
    # sem a subchave do esquema vira silêncio (inclusive alarmes, chamadas e voz, que este módulo promete não mudar).
    # Por isso o esquema WinOpt98 também recebe, nos eventos FORA do mapa, o som que cada um toca hoje (.Current).
    foreach ($app in Get-ChildItem -LiteralPath 'HKCU:\AppEvents\Schemes\Apps') {
        foreach ($evk in Get-ChildItem -LiteralPath $app.PSPath) {
            if ($app.PSChildName -eq '.Default' -and $mapa.Contains($evk.PSChildName)) { continue }
            $cur = Get-WOReg -Caminho ("HKCU:\AppEvents\Schemes\Apps\{0}\{1}\.Current" -f $app.PSChildName, $evk.PSChildName) -Nome ''
            if (-not $cur.ChaveExiste) { continue }   # evento sem .Current: o Windows não toca nada nele
            [void](Set-WOReg -Caminho ("HKCU:\AppEvents\Schemes\Apps\{0}\{1}\{2}" -f $app.PSChildName, $evk.PSChildName, $esquema) -Nome '' -Tipo String -Valor ([string]$cur.Valor) -Motivo 'esquema completo (som de hoje mantido)')
        }
    }
    [void](Set-WOReg -Caminho 'HKCU:\AppEvents\Schemes' -Nome '' -Tipo String -Valor $esquema -Motivo 'esquema atual = Windows 98')

    Write-WOEtapa 'Som de ligar do 98 (tarefa de logon, sem elevação, toca e termina)'
    if (-not (Test-Path -LiteralPath $somLigar)) {
        Write-WOAviso ("falta o arquivo do som de ligar do 98: {0} — copie 'The Microsoft Sound.wav' para lá (o agente não baixa ativo da Microsoft) e rode este módulo de novo" -f $somLigar)
    } else {
        $tk = Get-ScheduledTask -TaskPath $tarefaCaminho -TaskName $tarefaNome -ErrorAction SilentlyContinue
        $cmdSom = "-NoProfile -NonInteractive -WindowStyle Hidden -Command `"(New-Object System.Media.SoundPlayer '$somLigar').PlaySync()`""
        if ($tk -and "$($tk.Principal.RunLevel)" -eq 'Limited' -and ($tk.Actions | Select-Object -First 1).Arguments -eq $cmdSom) { Write-WOJa "tarefa $tarefaCaminho$tarefaNome"; (Get-WOContexto).Contadores.JaNoAlvo++ }
        else {
            Invoke-Etapa "criar tarefa $tarefaCaminho$tarefaNome (logon de $env:USERDOMAIN\$env:USERNAME, sem elevação, 5 s depois do logon)" {
                Save-WOEstado -Chave "tarefa_criada|$tarefaCaminho|$tarefaNome" -Valor ([ordered]@{ Caminho = $tarefaCaminho; Nome = $tarefaNome; Existia = [bool]$tk })
                $usuario = "$env:USERDOMAIN\$env:USERNAME"
                $acao = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -Argument $cmdSom
                $gatilho = New-ScheduledTaskTrigger -AtLogOn -User $usuario; $gatilho.Delay = 'PT5S'
                $quem = New-ScheduledTaskPrincipal -UserId $usuario -LogonType Interactive -RunLevel Limited
                $conf = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 1) -MultipleInstances IgnoreNew
                Register-ScheduledTask -TaskPath $tarefaCaminho -TaskName $tarefaNome -Action $acao -Trigger $gatilho -Principal $quem -Settings $conf -Force `
                    -Description 'WinOptimizador módulo 24: toca o som de ligar do Windows 98 no logon e termina (sem elevação).' -ErrorAction Stop | Out-Null
            }
        }
    }
    Write-WOAviso 'O Windows 11 não toca mais "Sair do Windows" (desde o Windows 8): o som de desligar do 98 fica fora.'
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
