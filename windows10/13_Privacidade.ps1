<#
MÓDULO   : 13_Privacidade
OBJETIVO : Camada de telemetria/privacidade NATIVA (seção 13.3) — substitui o O&O ShutUp10, que foi
           desinstalado, como DONO ÚNICO desta camada (seção 12: uma camada, um dono).
RISCO    : BAIXO
REVERSÃO : RB_13_Privacidade.ps1 (volta cada valor ao estado lido antes da 1ª alteração)
IMPACTO  : - Codifica, como política nativa, o que o O&O já tinha aplicado (perfil "Rafael Parise Passos"):
             itens que já estão no alvo só são confirmados (nada muda).
           - Fecha as lacunas da seção 13.3: CEIP, Typing Insights, experiências personalizadas,
             sincronização de configurações com a conta Microsoft, Spotlight/sugestões, Edge em 2º plano.
           - Libera o MICROFONE no nível do dispositivo e para apps: estava negado, o que fazia a
             fonte "Mic/Aux" do OBS gravar silêncio (seção 4.3: não derrubar a captura de som).
           - Remove a entrada órfã de autostart "OOShutUp10" (aponta para um .exe que não existe).
           - NÃO bloqueia contas Microsoft: a conta do Windows (passo) É uma conta Microsoft — bloquear
             trancaria o login. Decisão adiada (ver _logs\decisoes_adiadas.log).
           - Mantém: internet, Steam, EaseUS, YouTube, Sala do Futuro (conta escolar registrada no Windows).
TESTE    : Login normal; Edge abre YouTube e Sala do Futuro logados; Steam loga; OBS mostra nível no
           Mic/Aux ao falar; Configurações > Privacidade abre sem erro.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking

# Fronteiras de domínio: Windows Update é do módulo 05 e o Defender é do módulo 14.
Initialize-WinOpt -Modulo '13_Privacidade' -Apply:$Apply -RegistroProibido @(
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate',
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender',
    'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\NetworkList'
)

$HKLMPol = 'HKLM:\SOFTWARE\Policies\Microsoft'
$HKCUPol = 'HKCU:\Software\Policies\Microsoft'
$CDM     = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$ADV     = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$CAM     = 'Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore'

# Tabela: Categoria | Caminho | Nome | Tipo | Valor | Por quê
$itens = @(
    # ---------------- Telemetria e diagnóstico ----------------
    @('Telemetria', "$HKLMPol\Windows\DataCollection", 'AllowTelemetry', 'DWord', 0, 'Enterprise honra 0 = nível "Segurança": só dados mínimos de segurança'),
    @('Telemetria', "$HKLMPol\Windows\DataCollection", 'DoNotShowFeedbackNotifications', 'DWord', 1, 'sem pedidos de feedback'),
    @('Telemetria', "$HKLMPol\Windows\DataCollection", 'DisableOneSettingsDownloads', 'DWord', 1, 'não baixa configuração remota de diagnóstico (OneSettings)'),
    @('Telemetria', "$HKLMPol\Windows\DataCollection", 'LimitDiagnosticLogCollection', 'DWord', 1, 'limita coleta de logs de diagnóstico'),
    @('Telemetria', "$HKLMPol\Windows\DataCollection", 'LimitDumpCollection', 'DWord', 1, 'limita envio de dumps de memória'),
    @('Telemetria', "$HKLMPol\Windows\DataCollection", 'AllowDeviceNameInTelemetry', 'DWord', 0, 'nome do PC não vai junto da telemetria'),
    @('Telemetria', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection', 'AllowTelemetry', 'DWord', 0, 'espelho não-GPO da mesma política (alguns componentes leem aqui)'),
    @('Telemetria', "$HKLMPol\SQMClient\Windows", 'CEIPEnable', 'DWord', 0, 'desliga o Programa de Aperfeiçoamento da Experiência do Usuário (CEIP)'),
    @('Telemetria', "$HKLMPol\Windows\AppCompat", 'AITEnable', 'DWord', 0, 'desliga telemetria de aplicativos (Application Impact Telemetry)'),
    @('Telemetria', "$HKLMPol\Windows\AppCompat", 'DisableInventory', 'DWord', 1, 'desliga o Inventory Collector (inventário de apps enviado à Microsoft)'),
    @('Telemetria', "$HKLMPol\Windows\AppCompat", 'DisableUAR', 'DWord', 1, 'desliga o Gravador de Passos (Steps Recorder)'),
    @('Telemetria', "$HKLMPol\Windows\Windows Error Reporting", 'Disabled', 'DWord', 1, 'sem envio de relatórios de erro'),
    @('Telemetria', "$HKLMPol\Windows\HandwritingErrorReports", 'PreventHandwritingErrorReports', 'DWord', 1, 'sem relatórios de erro de escrita à mão'),
    @('Telemetria', "$HKLMPol\Windows\TabletPC", 'PreventHandwritingDataSharing', 'DWord', 1, 'sem compartilhar dados de escrita à mão'),
    @('Telemetria', "$HKLMPol\InputPersonalization", 'AllowInputPersonalization', 'DWord', 0, 'sem personalização de entrada (coleta de digitação/fala)'),
    @('Telemetria', 'HKCU:\SOFTWARE\Microsoft\InputPersonalization', 'RestrictImplicitInkCollection', 'DWord', 1, 'não coleta tinta/escrita implicitamente'),
    @('Telemetria', 'HKCU:\SOFTWARE\Microsoft\InputPersonalization', 'RestrictImplicitTextCollection', 'DWord', 1, 'não coleta texto digitado implicitamente'),
    @('Telemetria', 'HKCU:\SOFTWARE\Microsoft\InputPersonalization\TrainedDataStore', 'HarvestContacts', 'DWord', 0, 'não lê contatos para "aprender"'),
    @('Telemetria', 'HKCU:\Software\Microsoft\input\Settings', 'InsightsEnabled', 'DWord', 0, 'desliga Typing Insights (estatística de digitação)'),
    @('Telemetria', 'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy', 'HasAccepted', 'DWord', 0, 'sem reconhecimento de fala online'),
    @('Telemetria', 'HKCU:\SOFTWARE\Microsoft\Siuf\Rules', 'NumberOfSIUFInPeriod', 'DWord', 0, 'frequência de feedback = nunca'),
    @('Telemetria', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy', 'TailoredExperiencesWithDiagnosticDataEnabled', 'DWord', 0, 'sem "experiências personalizadas" com dados de diagnóstico'),
    @('Telemetria', "$HKCUPol\Windows\CloudContent", 'DisableTailoredExperiencesWithDiagnosticData', 'DWord', 1, 'mesma coisa, como política (não volta sozinho)'),
    @('Telemetria', "$HKLMPol\Windows\System", 'EnableActivityFeed', 'DWord', 0, 'sem histórico de atividades (linha do tempo)'),
    @('Telemetria', "$HKLMPol\Windows\System", 'PublishUserActivities', 'DWord', 0, 'não publica atividades'),
    @('Telemetria', "$HKLMPol\Windows\System", 'UploadUserActivities', 'DWord', 0, 'não envia atividades para a nuvem'),
    @('Telemetria', "$HKLMPol\Windows\System", 'AllowCrossDeviceClipboard', 'DWord', 0, 'área de transferência não sincroniza entre dispositivos'),
    @('Telemetria', "$HKLMPol\Windows\System", 'AllowClipboardHistory', 'DWord', 0, 'sem histórico da área de transferência (como o O&O já deixou)'),
    # ---------------- Publicidade ----------------
    @('Publicidade', "$HKLMPol\Windows\AdvertisingInfo", 'DisabledByGroupPolicy', 'DWord', 1, 'ID de publicidade desligado por política'),
    @('Publicidade', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo', 'Enabled', 'DWord', 0, 'ID de publicidade do usuário desligado'),
    # ---------------- Localização ----------------
    @('Localização', "$HKLMPol\Windows\LocationAndSensors", 'DisableLocation', 'DWord', 1, 'serviço de localização desligado'),
    @('Localização', "$HKLMPol\Windows\LocationAndSensors", 'DisableWindowsLocationProvider', 'DWord', 1, 'provedor de localização do Windows desligado'),
    @('Localização', "$HKLMPol\Windows\LocationAndSensors", 'DisableLocationScripting', 'DWord', 1, 'scripts não consultam localização'),
    @('Localização', "HKLM:\SOFTWARE\$CAM\location", 'Value', 'String', 'Deny', 'nenhum app acessa localização'),
    # ---------------- Conta Microsoft / sincronização ----------------
    @('Conta MS', "$HKLMPol\Windows\SettingSync", 'DisableSettingSync', 'DWord', 2, 'não sincroniza configurações com a conta Microsoft (o login MS continua funcionando)'),
    @('Conta MS', "$HKLMPol\Windows\SettingSync", 'DisableSettingSyncUserOverride', 'DWord', 1, 'usuário não religa a sincronização por engano'),
    @('Conta MS', $ADV, 'Start_AccountNotifications', 'DWord', 0, 'sem notificações de conta no Iniciar'),
    # ---------------- Notificações e sugestões ----------------
    @('Sugestões', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications', 'ToastEnabled', 'DWord', 0, 'notificações (toasts) desligadas — pedido da seção 13.3'),
    @('Sugestões', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement', 'ScoobeSystemSettingEnabled', 'DWord', 0, 'sem "vamos terminar de configurar o seu dispositivo"'),
    @('Sugestões', $CDM, 'SubscribedContent-338389Enabled', 'DWord', 0, 'sem dicas e sugestões ao usar o Windows'),
    @('Sugestões', $CDM, 'SubscribedContent-338393Enabled', 'DWord', 0, 'sem conteúdo sugerido no app Configurações'),
    @('Sugestões', $CDM, 'SubscribedContent-353694Enabled', 'DWord', 0, 'sem conteúdo sugerido no app Configurações'),
    @('Sugestões', $CDM, 'SubscribedContent-353696Enabled', 'DWord', 0, 'sem conteúdo sugerido no app Configurações'),
    @('Sugestões', $CDM, 'SubscribedContent-338388Enabled', 'DWord', 0, 'sem sugestões no Iniciar'),
    @('Sugestões', $CDM, 'SubscribedContent-338387Enabled', 'DWord', 0, 'sem curiosidades/dicas na tela de bloqueio'),
    @('Sugestões', $CDM, 'SubscribedContent-310093Enabled', 'DWord', 0, 'sem "experiência de boas-vindas" após atualizações'),
    @('Sugestões', $CDM, 'SilentInstalledAppsEnabled', 'DWord', 0, 'não instala apps sugeridos em silêncio'),
    @('Sugestões', $CDM, 'SystemPaneSuggestionsEnabled', 'DWord', 0, 'sem sugestões no painel do sistema'),
    @('Sugestões', $CDM, 'SoftLandingEnabled', 'DWord', 0, 'sem dicas "soft landing"'),
    @('Sugestões', $CDM, 'RotatingLockScreenOverlayEnabled', 'DWord', 0, 'sem textos sobre a tela de bloqueio'),
    @('Sugestões', "$HKLMPol\Windows\CloudContent", 'DisableWindowsConsumerFeatures', 'DWord', 1, 'Enterprise: sem apps/jogos promocionais instalados automaticamente'),
    @('Sugestões', "$HKLMPol\Windows\CloudContent", 'DisableCloudOptimizedContent', 'DWord', 1, 'sem conteúdo "otimizado pela nuvem" (promoções no Iniciar/Barra)'),
    @('Sugestões', "$HKCUPol\Windows\CloudContent", 'DisableWindowsSpotlightFeatures', 'DWord', 1, 'sem Windows Spotlight (fundo e dicas da Microsoft)'),
    @('Sugestões', "$HKCUPol\Windows\CloudContent", 'DisableSoftLanding', 'DWord', 1, 'sem dicas sobre recursos do Windows'),
    @('Sugestões', $ADV, 'Start_IrisRecommendations', 'DWord', 0, 'sem recomendações (dicas/apps) no Iniciar'),
    @('Sugestões', $ADV, 'Start_TrackProgs', 'DWord', 0, 'Iniciar não rastreia os apps mais usados'),
    @('Sugestões', $ADV, 'ShowSyncProviderNotifications', 'DWord', 0, 'sem propaganda de provedores de sincronização no Explorador'),
    # ---------------- Pesquisa, Copilot, IA, Widgets ----------------
    @('Pesquisa/IA', "$HKLMPol\Windows\Windows Search", 'AllowCortana', 'DWord', 0, 'Cortana desligada'),
    @('Pesquisa/IA', "$HKLMPol\Windows\Windows Search", 'DisableWebSearch', 'DWord', 1, 'pesquisa do Windows não vai à web'),
    @('Pesquisa/IA', "$HKLMPol\Windows\Windows Search", 'ConnectedSearchUseWeb', 'DWord', 0, 'sem resultados web na pesquisa'),
    @('Pesquisa/IA', "$HKLMPol\Windows\Windows Search", 'AllowCloudSearch', 'DWord', 0, 'sem pesquisa em conteúdo de nuvem'),
    @('Pesquisa/IA', "$HKLMPol\Windows\Windows Search", 'EnableDynamicContentInWSB', 'DWord', 0, 'sem "destaques da pesquisa"'),
    @('Pesquisa/IA', "$HKCUPol\Windows\Explorer", 'DisableSearchBoxSuggestions', 'DWord', 1, 'sem sugestões Bing na caixa de pesquisa'),
    @('Pesquisa/IA', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search', 'BingSearchEnabled', 'DWord', 0, 'Bing fora do Iniciar'),
    @('Pesquisa/IA', "$HKLMPol\Dsh", 'AllowNewsAndInterests', 'DWord', 0, 'Widgets (notícias) desligados — processo a menos em 2º plano'),
    @('Pesquisa/IA', "$HKCUPol\Windows\WindowsCopilot", 'TurnOffWindowsCopilot', 'DWord', 1, 'Copilot desligado (usuário)'),
    @('Pesquisa/IA', "$HKLMPol\Windows\WindowsCopilot", 'TurnOffWindowsCopilot', 'DWord', 1, 'Copilot desligado (máquina)'),
    @('Pesquisa/IA', "$HKLMPol\Windows\WindowsAI", 'DisableAIDataAnalysis', 'DWord', 1, 'sem análise de dados por IA (Recall)'),
    @('Pesquisa/IA', "$HKLMPol\Windows\WindowsAI", 'AllowRecallEnablement', 'DWord', 0, 'Recall não pode ser habilitado'),
    @('Pesquisa/IA', "$HKLMPol\Windows\WindowsAI", 'DisableClickToDo', 'DWord', 1, 'sem "Click to Do"'),
    # ---------------- Outros serviços em nuvem ----------------
    @('Nuvem', "$HKLMPol\Windows\DeliveryOptimization", 'DODownloadMode', 'DWord', 0, 'Otimização de Entrega só HTTP: o PC não serve updates para outros (sem P2P)'),
    @('Nuvem', "$HKLMPol\FindMyDevice", 'AllowFindMyDevice', 'DWord', 0, 'sem "Localizar meu dispositivo" (usa localização)'),
    @('Nuvem', "$HKLMPol\Windows\Personalization", 'NoLockScreenCamera', 'DWord', 1, 'sem câmera na tela de bloqueio'),
    @('2º plano', "$HKLMPol\Windows\AppPrivacy", 'LetAppsRunInBackground', 'DWord', 2, 'apps da Store não rodam em 2º plano (força negar)'),
    @('2º plano', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications', 'GlobalUserDisabled', 'DWord', 1, 'apps em 2º plano desligados para o usuário'),
    # ---------------- Edge (privacidade + processos residentes) ----------------
    @('Edge', "$HKLMPol\Edge", 'StartupBoostEnabled', 'DWord', 0, 'Edge não fica pré-carregado no boot'),
    @('Edge', "$HKLMPol\Edge", 'BackgroundModeEnabled', 'DWord', 0, 'Edge não continua rodando em 2º plano depois de fechado'),
    @('Edge', "$HKLMPol\Edge", 'PersonalizationReportingEnabled', 'DWord', 0, 'sem relatório de navegação para personalização'),
    @('Edge', "$HKLMPol\Edge", 'DiagnosticData', 'DWord', 0, 'diagnóstico do Edge: nenhum opcional'),
    @('Edge', "$HKLMPol\Edge", 'ShowRecommendationsEnabled', 'DWord', 0, 'sem recomendações/notificações do Edge'),
    @('Edge', "$HKLMPol\Edge", 'HubsSidebarEnabled', 'DWord', 0, 'sem barra lateral (Copilot/apps)'),
    @('Edge', "$HKLMPol\Edge", 'EdgeShoppingAssistantEnabled', 'DWord', 0, 'sem assistente de compras'),
    @('Edge', "$HKLMPol\Edge", 'UserFeedbackAllowed', 'DWord', 0, 'sem envio de feedback'),
    # ---------------- Permissões: microfone (correção para o OBS) ----------------
    @('Microfone', "HKLM:\SOFTWARE\$CAM\microphone", 'Value', 'String', 'Allow', 'chave-mestra do dispositivo estava em Deny: bloqueava até apps desktop e o Mic/Aux do OBS gravava silêncio (4.3)'),
    @('Microfone', "HKCU:\Software\$CAM\microphone", 'Value', 'String', 'Allow', '"permitir que apps acessem o microfone": necessário para a cadeia de consentimento chegar aos apps desktop'),
    @('Microfone', "HKCU:\Software\$CAM\microphone\NonPackaged", 'Value', 'String', 'Allow', 'apps desktop (OBS, Steam, emuladores) podem usar o microfone')
)

try {
    $categoria = ''
    foreach ($i in $itens) {
        if ($i[0] -ne $categoria) { $categoria = $i[0]; Write-WOEtapa $categoria }
        [void](Set-WOReg -Caminho $i[1] -Nome $i[2] -Tipo $i[3] -Valor $i[4] -Motivo $i[5])
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Resíduo do O&O ShutUp10 (camada agora nativa)'
    # O O&O foi desinstalado, mas o Run ainda tenta abrir OOSU10PE.exe a cada logon.
    $runOO = Get-WOReg -Caminho 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Nome 'OOShutUp10'
    if ($runOO.Existe -and ($runOO.Valor -match '"([^"]+)"') -and (Test-Path -LiteralPath $Matches[1])) {
        Write-WOAviso "OOShutUp10 no Run aponta para um executável que EXISTE ($($Matches[1])) — mantido (não é órfão)."
    } else {
        [void](Remove-WOReg -Caminho 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Nome 'OOShutUp10' -Motivo 'autostart órfão: OOSU10PE.exe não existe mais')
    }

    # Seção 12.3: a config do O&O é o rollback/registro desta camada — guardada em _baseline.
    $cfgOrigem = Join-Path $env:LOCALAPPDATA 'OO Software\OO ShutUp10\OOSU10PE.cfg'
    $cfgDestino = Join-Path (Get-WORaiz) '_baseline\oo_shutup10.cfg'
    if (Test-Path -LiteralPath $cfgDestino) { Write-WOJa '_baseline\oo_shutup10.cfg já existe'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    elseif (Test-Path -LiteralPath $cfgOrigem) {
        [void](Invoke-WOAcao -Descricao "copiar a configuração do O&O (perfil 'Rafael Parise Passos') para _baseline\oo_shutup10.cfg" -Acao {
            Copy-Item -LiteralPath $cfgOrigem -Destination $cfgDestino -Force
        })
    } else { Write-WOInfo 'configuração do O&O não encontrada — nada a guardar' }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Decisões que NÃO são executadas no modo autônomo'
    Write-WOAdiado -Oque 'Bloquear contas Microsoft (política NoConnectedUser) / desvincular a conta do Windows' `
        -PorQue 'A conta do Windows "SEU_USUARIO" É uma Conta Microsoft (PrincipalSource=MicrosoftAccount). NoConnectedUser=3 impediria o próprio login; =1 pode quebrar logins MS em apps. Desvincular = converter para conta local, decisão sua e com efeito no login.' `
        -ComoManual 'Configurações > Contas > Suas informações > "Entrar com uma conta local". Antes: anote a senha local que vai criar, confira que a conta escolar (Sala do Futuro) continua em "Acessar trabalho ou escola". Só depois, se quiser, secpol.msc > Diretivas Locais > Opções de Segurança > "Contas: bloquear contas da Microsoft" = "Os usuários não podem adicionar contas da Microsoft" (NUNCA a opção "não podem adicionar nem fazer logon" enquanto a conta for MS).'
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
