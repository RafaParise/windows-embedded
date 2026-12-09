<#
MÓDULO   : Inventario (ferramenta da auditoria — não é módulo de domínio)
OBJETIVO : Fotografar, SÓ LENDO, tudo o que roda e está configurado no Windows, com o "dono da camada" (seção 12) de cada item.
RISCO    : BAIXO — somente leitura. Não altera Registro, serviços, tarefas nem arquivos do sistema.
REVERSÃO : Não se aplica (não muda nada no sistema; por isso não tem par RB_).
IMPACTO  : Nenhum. Grava só os arquivos de saída (com -Apply) e o transcript em _logs\.
TESTE    : Rodar duas vezes seguidas: contagens de serviços, tarefas, Appx, drivers e políticas iguais
           (processos e portas variam naturalmente).
USO      : powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\ferramentas\Inventario.ps1 [-Apply]
               [-Saida <pasta>] [-ComponentStore] [-TamanhoPastas]
           Sem -Apply: só mostra as contagens. Com -Apply: grava JSON + INVENTARIO.md em -Saida
           (padrão: _auditoria\fase0\inventario).
           -ComponentStore: inclui DISM /AnalyzeComponentStore (lento; não rodar junto de outro DISM).
           -TamanhoPastas : mede as pastas grandes do C: (lento: percorre C:\Windows inteiro).
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [string]$Saida = '',
    [switch]$ComponentStore,
    [switch]$TamanhoPastas
)

# Seção 12.4 — só Windows PowerShell 5.1 (Appx e DISM não carregam nativamente no 7+)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
# Não usar $PSScriptRoot no param(): no 5.1 com [CmdletBinding()] ele chega vazio ali.
$Raiz = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $Raiz '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'Inventario' -Apply:$Apply
if ([string]::IsNullOrWhiteSpace($Saida)) { $Saida = Join-Path $Raiz '_auditoria\fase0\inventario' }
$ErrorActionPreference = 'Continue'

# Listas de preservação vêm da própria biblioteca (uma fonte de verdade só)
$Protegidos     = & (Get-Module WinOpt) { $script:ServicosProtegidos }
$AppxProtegidos = & (Get-Module WinOpt) { $script:AppxProtegidos }
# Componentes Microsoft que o dono decidiu manter (seção 12.8) além da 4.1
$AppxManter = @('Microsoft.WindowsNotepad','Microsoft.WindowsCalculator','Microsoft.WindowsTerminal','Microsoft.PowerShell',
                'Microsoft.WindowsStore','Microsoft.XboxGamingOverlay','Microsoft.GameInput','Microsoft.DesktopAppInstaller',
                'Microsoft.MicrosoftEdge*',          # Edge: não remover (navegador do usuário; WebView2 depende)
                'GuangzhouChickenRunNetwor*',        # = GameSir Nexus (controle G7 HE, seção 12.8)
                'NotepadPlusPlus')                   # extensão do menu de contexto do Notepad++ (ferramenta do usuário)

# ----------------------------------------------------------------------------
# O que cada módulo mudou (estado original gravado no _baseline\estado)
# Chave "tipo|id" -> nome do módulo. É o que diz "quem mexeu" em cada item.
# ----------------------------------------------------------------------------
$MudadoPor = @{}
Get-ChildItem (Join-Path $Raiz '_baseline\estado') -Filter '*.json' -ErrorAction SilentlyContinue | ForEach-Object {
    $mod = $_.BaseName
    try {
        $j = [IO.File]::ReadAllText($_.FullName) | ConvertFrom-Json
        foreach ($p in $j.PSObject.Properties) { $MudadoPor[$p.Name.ToLowerInvariant()] = $mod }
    } catch { Write-WOAviso ("estado ilegível: {0}" -f $_.Exception.Message) }
}
function Get-Modulo { param([string]$Chave) $k = $Chave.ToLowerInvariant(); if ($MudadoPor.ContainsKey($k)) { return $MudadoPor[$k] } return '' }

# ----------------------------------------------------------------------------
# Dono da camada (seção 12) a partir do caminho/empresa do binário
# A ordem importa: o mais específico vem antes ("Microsoft Edge" antes de "Microsoft").
# ----------------------------------------------------------------------------
$CacheEmpresa = @{}
function Get-Empresa {
    param([string]$Caminho)
    if ([string]::IsNullOrWhiteSpace($Caminho)) { return '' }
    $c = [Environment]::ExpandEnvironmentVariables($Caminho.Trim('"'))
    if ($CacheEmpresa.ContainsKey($c)) { return $CacheEmpresa[$c] }
    $e = ''
    try { if (Test-Path -LiteralPath $c -PathType Leaf) { $e = (Get-Item -LiteralPath $c -Force).VersionInfo.CompanyName } } catch { }
    if ($null -eq $e) { $e = '' }
    $CacheEmpresa[$c] = $e
    return $e
}
function Get-Executavel {
    # Tira o executável de uma linha de comando ("C:\x y\a.exe" -arg / C:\a.exe -arg / svchost -k ...)
    param([string]$Linha)
    if ([string]::IsNullOrWhiteSpace($Linha)) { return '' }
    $l = [Environment]::ExpandEnvironmentVariables($Linha.Trim())
    if ($l.StartsWith('"')) { $f = $l.IndexOf('"', 1); if ($f -gt 1) { return $l.Substring(1, $f - 1) } }
    $m = [regex]::Match($l, '^(.+?\.(exe|dll|sys|com|bat|cmd|ps1))\b', 'IgnoreCase')
    if ($m.Success) { return $m.Groups[1].Value }
    return ($l -split ' ')[0]
}
function Get-Dono {
    param([string]$Texto, [string]$Empresa = '')
    $t = "$Texto | $Empresa"
    switch -Regex ($t) {
        '^(System|System Idle Process|Registry|Memory Compression|MemCompression|Secure System)\b|^(smss|csrss|wininit|services|lsass|winlogon|fontdrvhost|LsaIso)\.exe\b' { return 'Windows (núcleo)' }
        'Anthropic|\\\.claude\\|\\claude\.exe|claude-code|^claude\.exe'    { return 'Claude Code (sessão da auditoria)' }
        # ParkControl ANTES de "Bitsum": as duas ferramentas são da Bitsum
        'ParkControl'                                                     { return 'ParkControl Pro (plano de energia em execução)' }
        'Bitsum|ProcessLasso|Process Lasso|ProcessGovernor|bitsumsession' { return 'Process Lasso Pro (afinidade e prioridade)' }
        'Highresolution|X-Mouse|XMouseButtonControl'                      { return 'X-Mouse Button Control (entrada — fora da tabela da seção 12)' }
        'Npcap|npcap|Nmap Software'                                       { return 'Npcap (captura de pacotes)' }
        'GuangzhouChickenRun'                                             { return 'GameSir Nexus' }
        '^NisSrv\.exe'                                                    { return 'Defender (seção 9.3)' }
        'Wagnardsoft|Intelligent standby list cleaner|\bISLC\b'           { return 'ISLC (standby list durante a sessão)' }
        'WiseCleaner|Wise Memory|WiseMemory|Lespeed'                      { return 'Wise Memory Optimizer (só antes da sessão)' }
        'Advanced Micro Devices|\\AMD\\|\bAMD\b|Radeon|atiesrxx|atieclxx|amdfendr|amdlog|AMDRS|amdow|\bAUEP' { return 'AMD (Adrenalin / driver)' }
        'Valve|\\Steam\\|steamservice|steamwebhelper'                     { return 'Steam' }
        'EaseUS|YIWO|Yiwo'                                                { return 'EaseUS Partition Master' }
        'HARMAN|\bJBL\b|QuantumENGINE'                                    { return 'JBL QuantumENGINE' }
        'OBS Project|obs-studio|obs64'                                    { return 'OBS Studio' }
        'Meltytech|Shotcut'                                               { return 'Shotcut' }
        'Piriform|Defraggler'                                             { return 'Defraggler (só HDDs)' }
        'GameSir'                                                         { return 'GameSir Nexus' }
        'AntiMicroX|antimicrox'                                           { return 'AntiMicroX' }
        'Microsoft Edge|msedge|EdgeUpdate|edgeupdate|WebView2|MicrosoftEdge' { return 'Microsoft Edge / WebView2' }
        'Notepad\+\+'                                                     { return 'Notepad++' }
        'Intel\b|Intel\(R\)|Intel Corporation'                           { return 'Intel (Wi-Fi/Bluetooth)' }
        'Realtek'                                                         { return 'Realtek' }
        'ASUSTeK|\bASUS\b|AURA|Armoury|LightingService'                   { return 'ASUS (RGB/AURA)' }
        'NVIDIA'                                                          { return 'NVIDIA (resto de driver?)' }
        'Google'                                                          { return 'Google' }
        'Git for Windows|\\Git\\'                                         { return 'Git' }
        'Node\.js|\\nodejs\\'                                             { return 'Node.js' }
        'MsMpEng|MpDefender|SecurityHealth|WinDefend|Windows Defender|\\Windows Defender' { return 'Defender (seção 9.3)' }
        'Microsoft|\\Windows\\|svchost|System32|SysWOW64'                 { return 'Windows' }
        default                                                           { return 'a investigar' }
    }
}

# Serviços do Windows com dono de camada conhecido (seção 12 + seções 4 e 9)
$DonoServico = @{}
foreach ($s in 'wuauserv','UsoSvc','WaaSMedicSvc','BITS','DoSvc','TrustedInstaller') { $DonoServico[$s] = 'Windows Update — módulo 05 (seção 9.1)' }
foreach ($s in 'WinDefend','WdNisSvc','MDCoreSvc','SecurityHealthService','wscsvc','Sense','mpssvc','BFE','webthreatdefsvc','webthreatdefusersvc') { $DonoServico[$s] = 'Defender/Firewall — seção 9.3 (preservar)' }
foreach ($s in 'DiagTrack','dmwappushservice','diagsvc','DPS','WdiServiceHost','WdiSystemHost','WerSvc','PcaSvc','InventorySvc','whesvc','CDPSvc','MapsBroker','lfsvc','RetailDemo','wisvc','PhoneSvc','SensorService','SensorDataService','SensrSvc','WpnService','diagnosticshub.standardcollector.service','TroubleshootingSvc','DusmSvc') { $DonoServico[$s] = 'Privacidade/telemetria — O&O ShutUp10 → módulo 13 (seção 12)' }
$DonoServico['WSearch']   = 'Windows Search — módulos 02/09 (seção 11.3)'
$DonoServico['defragsvc'] = 'Otimizar Unidades — TRIM do SSD (seção 11.2: manter)'
$DonoServico['SysMain']   = 'SysMain — módulo 02 (só com SSD confirmado)'
foreach ($s in 'XblAuthManager','XblGameSave','XboxGipSvc','XboxNetApiSvc','GameInputSvc','GamingServices','GamingServicesNet') { $DonoServico[$s] = 'Xbox/GameInput — seção 4.1 (preservar)' }
foreach ($s in 'vmms','vmcompute','HvHost','vmicguestinterface','vmicheartbeat','vmickvpexchange','vmicrdv','vmicshutdown','vmictimesync','vmicvmsession','vmicvss') { $DonoServico[$s] = 'Hyper-V (hipervisor desligado — seção 10.5)' }
$DonoServico['WlanSvc']   = 'Windows — Wi-Fi (única rede desta máquina: essencial)'
$DonoServico['Spooler']   = 'Windows — impressão'

function Get-DonoServico {
    param($Svc, [string]$Empresa)
    $base = $Svc.Name -replace '_[0-9a-f]{4,8}$', ''   # serviços por usuário: CDPUserSvc_1a2b3
    if ($Protegidos -contains $Svc.Name) { return 'Windows — preservado (seção 4)' }
    if ($DonoServico.ContainsKey($Svc.Name)) { return $DonoServico[$Svc.Name] }
    if ($DonoServico.ContainsKey($base)) { return $DonoServico[$base] }
    if ($base -match '^(CDPUserSvc|OneSyncSvc|UnistoreSvc|UserDataSvc|PimIndexMaintenanceSvc|MessagingService|ConsentUxUserSvc)$') { return 'Privacidade/sincronização de conta — módulo 13' }
    if ($base -match '^BcastDVRUserService$') { return 'Game DVR — módulo 10 (gravação é do OBS)' }
    return (Get-Dono -Texto ("{0} {1}" -f $Svc.Name, $Svc.PathName) -Empresa $Empresa)
}

$R = [ordered]@{ gerado_em = (Get-Date).ToString('s'); computador = $env:COMPUTERNAME; usuario = $env:USERNAME }
function Invoke-Secao {
    param([string]$Nome, [scriptblock]$Bloco)
    Write-WOEtapa $Nome
    $t0 = Get-Date
    # Nome da variável local NÃO pode ser $saida: o PowerShell não diferencia maiúsculas e ela
    # esconderia o parâmetro $Saida dentro do bloco (que roda num escopo filho desta função).
    $resultadoSecao = $null
    try { $resultadoSecao = & $Bloco } catch { Write-WOAviso ("{0}: {1}" -f $Nome, $_.Exception.Message); $resultadoSecao = [ordered]@{ erro = $_.Exception.Message } }
    Write-WOInfo ("({0:N1} s)" -f ((Get-Date) - $t0).TotalSeconds)
    return $resultadoSecao
}
function Test-Existe {
    # Só afirma "existe/não existe" para caminho absoluto; comando sem caminho (rundll32 ...) fica $null.
    param([string]$Caminho)
    if ([string]::IsNullOrWhiteSpace($Caminho)) { return $null }
    try { if (-not [IO.Path]::IsPathRooted($Caminho)) { return $null } } catch { return $null }
    return [bool](Test-Path -LiteralPath $Caminho)
}

# ============================================================================
# 1. Serviços
# ============================================================================
$R.servicos = Invoke-Secao 'Serviços (estado, início, conta, dependências, dono)' {
    $cfg = @{}
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue | ForEach-Object {
        $p = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
        $dll = (Get-ItemProperty -LiteralPath (Join-Path $_.PSPath 'Parameters') -ErrorAction SilentlyContinue).ServiceDll
        $cfg[$_.PSChildName] = @{ Atrasado = [bool]($p.DelayedAutostart -eq 1); Dll = $dll }
    }
    $todos = Get-CimInstance Win32_Service
    $depende = @{}
    foreach ($s in $todos) { $depende[$s.Name] = @() }
    try { Get-Service | ForEach-Object { $depende[$_.Name] = @($_.DependentServices | ForEach-Object { $_.Name }) } } catch { }
    foreach ($s in $todos | Sort-Object Name) {
        $c = $cfg[$s.Name]
        $bin = Get-Executavel $s.PathName
        if ($c -and $c.Dll -and $s.PathName -match 'svchost') { $bin = $c.Dll }
        $emp = Get-Empresa $bin
        $inicio = $s.StartMode
        if ($inicio -eq 'Auto' -and $c -and $c.Atrasado) { $inicio = 'Auto (atrasado)' }
        $req = @()
        try { $req = @((Get-Service -Name $s.Name -ErrorAction Stop).ServicesDependedOn | ForEach-Object { $_.Name }) } catch { }
        [ordered]@{
            nome = $s.Name; exibicao = $s.DisplayName; estado = $s.State; inicio = $inicio; conta = $s.StartName
            pid = $s.ProcessId; binario = $bin; empresa = $emp
            depende_de = $req; dependentes = $depende[$s.Name]
            protegido_secao4 = [bool]($Protegidos -contains $s.Name)
            mudado_por = (Get-Modulo ("svc|{0}" -f $s.Name))
            dono = (Get-DonoServico -Svc $s -Empresa $emp)
        }
    }
}

# ============================================================================
# 2. Processos (foto agora — a foto "em repouso" de verdade é a do Medir.ps1)
# ============================================================================
$R.processos = Invoke-Secao 'Processos (foto atual, com serviços hospedados no svchost)' {
    $hosp = @{}
    Get-CimInstance Win32_Service -Filter "State='Running'" | ForEach-Object {
        if (-not $hosp.ContainsKey([int]$_.ProcessId)) { $hosp[[int]$_.ProcessId] = @() }
        $hosp[[int]$_.ProcessId] += $_.Name
    }
    Get-CimInstance Win32_Process | Sort-Object Name | ForEach-Object {
        $emp = Get-Empresa $_.ExecutablePath
        $serv = @()
        if ($hosp.ContainsKey([int]$_.ProcessId)) { $serv = $hosp[[int]$_.ProcessId] }
        [ordered]@{
            nome = $_.Name; pid = [int]$_.ProcessId; pai = [int]$_.ParentProcessId; caminho = $_.ExecutablePath; empresa = $emp
            ram_mb = [math]::Round($_.WorkingSetSize / 1MB, 1); privada_mb = [math]::Round($_.PrivatePageCount / 1MB, 1)
            threads = [int]$_.ThreadCount; handles = [int]$_.HandleCount
            cpu_s = [math]::Round(([double]$_.KernelModeTime + [double]$_.UserModeTime) / 1e7, 1)
            sessao = [int]$_.SessionId; servicos = $serv
            dono = (Get-Dono -Texto ("{0} {1} {2}" -f $_.Name, $_.ExecutablePath, ($serv -join ' ')) -Empresa $emp)
        }
    }
}

# ============================================================================
# 3. Tarefas agendadas
# ============================================================================
$Candidatas03 = @()
$arqCand = Join-Path $Raiz '_logs\03_tarefas_candidatas.txt'
if (Test-Path -LiteralPath $arqCand) { $Candidatas03 = @(Get-Content -LiteralPath $arqCand | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
$R.tarefas = Invoke-Secao 'Tarefas agendadas (gatilhos, ação, última execução, dono)' {
    foreach ($t in Get-ScheduledTask | Sort-Object TaskPath, TaskName) {
        $info = $null
        try { $info = $t | Get-ScheduledTaskInfo -ErrorAction Stop } catch { }
        $acoes = @($t.Actions | ForEach-Object { if ($_.Execute) { ("{0} {1}" -f $_.Execute, $_.Arguments).Trim() } elseif ($_.ClassId) { "COM {0}" -f $_.ClassId } })
        $gat = @($t.Triggers | ForEach-Object {
            $tipo = ($_.CimClass.CimClassName -replace '^MSFT_Task', '' -replace 'Trigger$', '')
            $rep = ''
            if ($_.Repetition -and $_.Repetition.Interval) { $rep = " a cada {0}" -f $_.Repetition.Interval }
            $on = ''
            if ($_.Enabled -eq $false) { $on = ' (gatilho desligado)' }
            "$tipo$rep$on"
        })
        $completo = "{0}{1}" -f $t.TaskPath, $t.TaskName
        $exe = ''
        if ($t.Actions -and $t.Actions[0].Execute) { $exe = $t.Actions[0].Execute }
        $dono = 'Windows'
        switch -Regex ($t.TaskPath) {
            '\\WinOptimizador\\'                                   { $dono = 'WinOptimizador (módulo 14)'; break }
            'UpdateOrchestrator|\\WindowsUpdate\\|WaaSMedic|InstallService' { $dono = 'Windows Update — módulo 05 (seção 9.1)'; break }
            'Application Experience|Customer Experience|Feedback|DiskDiagnostic|CloudExperienceHost|\\Maps\\|\\PI\\|Flighting|Device Information|\\Clip\\|\\Location\\|\\Autochk\\|StateRepository|CloudRestore|\\Ras\\|\\SoftLanding\\' { $dono = 'Privacidade/telemetria — O&O → módulo 13'; break }
            '\\Defrag\\'                                           { $dono = 'Otimizar Unidades (seção 11.2: manter)'; break }
            'Windows Defender|ExploitGuard'                        { $dono = 'Defender (seção 9.3)'; break }
            '\\Microsoft\\Windows\\'                               { $dono = 'Windows'; break }
            default { $dono = Get-Dono -Texto ("{0} {1} {2}" -f $completo, $exe, $t.Author) -Empresa (Get-Empresa $exe) }
        }
        [ordered]@{
            tarefa = $completo; estado = [string]$t.State; autor = $t.Author; acoes = $acoes; gatilhos = $gat
            conta = $t.Principal.UserId; nivel = [string]$t.Principal.RunLevel
            ultima = $(if ($info -and $info.LastRunTime -and $info.LastRunTime.Year -gt 2000) { $info.LastRunTime.ToString('s') } else { '' })
            resultado = $(if ($info) { '0x{0:X}' -f [int64]$info.LastTaskResult } else { '' })
            proxima = $(if ($info -and $info.NextRunTime) { $info.NextRunTime.ToString('s') } else { '' })
            candidata_03 = [bool]($Candidatas03 | Where-Object { $_ -like "*$($t.TaskName)*" })
            dono = $dono
        }
    }
}

# ============================================================================
# 4. Itens de inicialização (Run, pastas Startup, tarefas de logon, serviços automáticos)
# ============================================================================
$R.inicializacao = Invoke-Secao 'Inicialização (Run, pastas Startup, tarefas de logon, serviços automáticos)' {
    $aprov = @{}
    foreach ($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run','HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32',
                   'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder','HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run',
                   'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32','HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder') {
        $p = Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue
        if ($p) { foreach ($v in $p.PSObject.Properties) { if ($v.Value -is [byte[]] -and $v.Value.Length -gt 0) { $aprov[$v.Name] = ($v.Value[0] % 2 -eq 0) } } }
    }
    $itens = @()
    foreach ($k in 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce',
                   'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce',
                   'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run','HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce') {
        $p = Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue
        if (-not $p) { continue }
        foreach ($v in $p.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' }) {
            $exe = Get-Executavel ([string]$v.Value)
            $hab = $true
            if ($aprov.ContainsKey($v.Name)) { $hab = $aprov[$v.Name] }
            $itens += [ordered]@{ origem = $k -replace '^HK(LM|CU):\\Software\\', 'HK$1\'; nome = $v.Name; comando = [string]$v.Value; habilitado = $hab
                                 existe = (Test-Existe $exe); dono = (Get-Dono -Texto ("{0} {1}" -f $v.Name, $v.Value) -Empresa (Get-Empresa $exe)) }
        }
    }
    $sh = New-Object -ComObject WScript.Shell
    foreach ($d in (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'), (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\StartUp')) {
        Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' } | ForEach-Object {
            $alvo = ''
            if ($_.Extension -eq '.lnk') { try { $alvo = $sh.CreateShortcut($_.FullName).TargetPath } catch { } }
            $hab = $true
            if ($aprov.ContainsKey($_.Name)) { $hab = $aprov[$_.Name] }
            $itens += [ordered]@{ origem = $d; nome = $_.Name; comando = $alvo; habilitado = $hab; existe = [bool]($alvo -and (Test-Path -LiteralPath $alvo))
                                 dono = (Get-Dono -Texto ("{0} {1}" -f $_.Name, $alvo) -Empresa (Get-Empresa $alvo)) }
        }
    }
    $logon = @($R.tarefas | Where-Object { $_.estado -ne 'Disabled' -and ($_.gatilhos -join ' ') -match 'Logon' } | ForEach-Object { [ordered]@{ tarefa = $_.tarefa; acoes = $_.acoes; dono = $_.dono } })
    $auto = @($R.servicos | Where-Object { $_.inicio -like 'Auto*' } | ForEach-Object { $_.nome })
    [ordered]@{ run_e_pastas = $itens; tarefas_de_logon = $logon; servicos_automaticos = $auto }
}

# ============================================================================
# 5. Appx, capabilities e recursos opcionais
# ============================================================================
$R.appx = Invoke-Secao 'Appx do usuário e provisionados' {
    function Test-Padrao { param([string]$Nome, [string[]]$Lista) foreach ($p in $Lista) { if ($Nome -like $p) { return $true } } return $false }
    $usr = Get-AppxPackage | Sort-Object Name | ForEach-Object {
        $classe = 'candidato (Fase 2)'
        if ($_.IsFramework) { $classe = 'framework/dependência' }
        elseif (Test-Padrao $_.Name $AppxProtegidos) { $classe = 'preservado (seção 4.1)' }
        elseif (Test-Padrao $_.Name $AppxManter) { $classe = 'manter (seção 12.8)' }
        elseif ($_.NonRemovable) { $classe = 'sistema (NonRemovable)' }
        [ordered]@{ nome = $_.Name; versao = [string]$_.Version; editor = ($_.Publisher -replace ',.*$', '' -replace '^CN=', ''); framework = [bool]$_.IsFramework
                    nao_removivel = [bool]$_.NonRemovable; assinatura = [string]$_.SignatureKind; classe = $classe
                    dono = (Get-Dono -Texto ("{0} {1}" -f $_.Name, $_.Publisher)) }
    }
    $prov = Get-AppxProvisionedPackage -Online | Sort-Object DisplayName | ForEach-Object { [ordered]@{ nome = $_.DisplayName; versao = [string]$_.Version } }
    [ordered]@{ usuario = @($usr); provisionados = @($prov) }
}
$R.capabilities = Invoke-Secao 'Capabilities (DISM)' {
    @(Get-WindowsCapability -Online | Where-Object { $_.State -eq 'Installed' } | Sort-Object Name | ForEach-Object { $_.Name })
}
$R.recursos = Invoke-Secao 'Recursos opcionais (DISM)' {
    @(Get-WindowsOptionalFeature -Online | Where-Object { $_.State -eq 'Enabled' } | Sort-Object FeatureName | ForEach-Object { $_.FeatureName })
}

# ============================================================================
# 6. Rede: adaptadores, perfis, DNS, ligações; firewall
# ============================================================================
$R.rede = Invoke-Secao 'Adaptadores de rede, perfis e DNS' {
    $ad = @(Get-NetAdapter -IncludeHidden -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object {
        [ordered]@{ nome = $_.Name; descricao = $_.InterfaceDescription; estado = [string]$_.Status; velocidade = $_.LinkSpeed
                    fisico = [bool]$_.HardwareInterface; oculto = [bool]$_.Hidden; driver = ("{0} {1}" -f $_.DriverProvider, $_.DriverVersion).Trim(); data_driver = $_.DriverDate }
    })
    $perf = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue | ForEach-Object { [ordered]@{ interface = $_.InterfaceAlias; rede = $_.Name; categoria = [string]$_.NetworkCategory; ipv4 = [string]$_.IPv4Connectivity } })
    $dns = @(Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.ServerAddresses } | ForEach-Object { [ordered]@{ interface = $_.InterfaceAlias; servidores = $_.ServerAddresses } })
    $lig = @()
    foreach ($a in Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' }) {
        $lig += @(Get-NetAdapterBinding -Name $a.Name -ErrorAction SilentlyContinue | ForEach-Object { [ordered]@{ adaptador = $a.Name; componente = $_.ComponentID; nome = $_.DisplayName; ligado = [bool]$_.Enabled } })
    }
    [ordered]@{ adaptadores = $ad; perfis = $perf; dns = $dns; ligacoes = $lig }
}
$R.firewall = Invoke-Secao 'Firewall: perfis e regras (com regras de programas que não existem mais)' {
    $perfis = @(Get-NetFirewallProfile | ForEach-Object { [ordered]@{ perfil = $_.Name; ligado = [string]$_.Enabled; entrada_padrao = [string]$_.DefaultInboundAction; saida_padrao = [string]$_.DefaultOutboundAction } })
    # O texto bruto de cada regra fica no Registro (rápido e completo); os nomes legíveis vêm do Get-NetFirewallRule.
    $bruto = @{}
    $p = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules' -ErrorAction SilentlyContinue
    if ($p) { foreach ($v in $p.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' }) { $bruto[$v.Name] = [string]$v.Value } }
    $regras = foreach ($r in Get-NetFirewallRule -ErrorAction SilentlyContinue) {
        $campos = @{}
        if ($bruto.ContainsKey($r.Name)) {
            foreach ($par in $bruto[$r.Name] -split '\|') { $i = $par.IndexOf('='); if ($i -gt 0) { $k = $par.Substring(0, $i); if (-not $campos.ContainsKey($k)) { $campos[$k] = $par.Substring($i + 1) } } }
        }
        $app = ''
        if ($campos.ContainsKey('App')) { $app = $campos['App'] }
        $existe = $true
        if ($app -and $app -ne 'System') { $existe = [bool](Test-Path -LiteralPath ([Environment]::ExpandEnvironmentVariables($app))) }
        [ordered]@{ nome = $r.DisplayName; grupo = $r.DisplayGroup; ligada = [string]$r.Enabled; direcao = [string]$r.Direction; acao = [string]$r.Action
                    perfil = [string]$r.Profile; programa = $app; servico = $(if ($campos.ContainsKey('Svc')) { $campos['Svc'] } else { '' })
                    porta_local = $(if ($campos.ContainsKey('LPort')) { $campos['LPort'] } else { '' }); programa_existe = $existe }
    }
    [ordered]@{ perfis = $perfis; regras = @($regras) }
}

# ============================================================================
# 7. Políticas aplicadas (todo valor nos ramos de política)
# ============================================================================
$R.politicas = Invoke-Secao 'Políticas aplicadas (ramos Policies do Registro)' {
    $lista = @()
    foreach ($base in 'HKLM:\SOFTWARE\Policies','HKCU:\SOFTWARE\Policies','HKLM:\SOFTWARE\WOW6432Node\Policies',
                      'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies') {
        if (-not (Test-Path -LiteralPath $base)) { continue }
        $chaves = @(Get-Item -LiteralPath $base) + @(Get-ChildItem -LiteralPath $base -Recurse -ErrorAction SilentlyContinue)
        foreach ($k in $chaves) {
            foreach ($nome in $k.GetValueNames()) {
                $caminho = $k.Name -replace '^HKEY_LOCAL_MACHINE', 'HKLM:' -replace '^HKEY_CURRENT_USER', 'HKCU:'
                $val = $k.GetValue($nome, $null, 'DoNotExpandEnvironmentNames')
                if ($val -is [byte[]]) { $val = 'binário ({0} bytes)' -f $val.Length } elseif ($val -is [array]) { $val = $val -join '; ' }
                $dono = 'a investigar'
                switch -Regex ($caminho) {
                    'WindowsUpdate|DeliveryOptimization'                                   { $dono = 'Windows Update — módulo 05'; break }
                    'Windows Defender|Microsoft Antimalware'                               { $dono = 'Defender — módulo 14 (9.3)'; break }
                    '\\Edge\\|\\Edge$|EdgeUpdate'                                          { $dono = 'Edge (políticas)'; break }
                    'Policies\\System$|Policies\\System\\'                                 { $dono = 'UAC/sistema — módulo 06'; break }
                    'DataCollection|AdvertisingInfo|CloudContent|Windows Search|Explorer|TabletPC|AppPrivacy|LocationAndSensors|System|Messaging|PushToInstall|SettingSync|Windows Chat|WindowsCopilot|WindowsAI|Feeds|Dsh|InputPersonalization|AppCompat|SQMClient|PreviewBuilds|HandwritingErrorReports|OneDrive|Personalization|GameDVR|Speech|Maps|FindMyDevice|Biometrics|WCN|NetCache|EnhancedStorageDevices|WinRM' { $dono = 'Privacidade — O&O ShutUp10 → módulo 13'; break }
                    'BraveSoftware'                                        { $dono = 'Brave (políticas; anterior ao projeto)'; break }
                    '\\Psched'                                             { $dono = 'Rede/QoS — ajuste anterior ao projeto (sem fonte? Fase 3e)'; break }
                    'NetworkConnectivityStatusIndicator'                   { $dono = 'NCSI (teste de conectividade) — anterior ao projeto (Fase 3e)'; break }
                    'Terminal Services'                                    { $dono = 'Área de Trabalho Remota — anterior ao projeto'; break }
                    'safer\\codeidentifiers'                               { $dono = 'Restrição de software (SRP) — anterior ao projeto'; break }
                    'MRT|Error Reporting|Device Metadata|DriverSearching|WMDRM|Software Protection|Bluetooth|CredUI|Internet Settings|WorkplaceJoin|WwanSvc|WcmSvc|\\Connect$|Network Connections|\\Paint|WindowsNotepad|\\TPM|\\Appx|Windows File Protection|MicrosoftEdge\\|\\Office\\|Servicing|Ext\\CLSID' { $dono = 'Anterior ao projeto (O&O ou outra ferramenta) — dono a confirmar'; break }
                    default { $dono = 'a investigar' }
                }
                $mod = Get-Modulo ("reg|{0}|{1}" -f $caminho, $nome)
                $lista += [ordered]@{ chave = $caminho; nome = $nome; valor = [string]$val; tipo = [string]$k.GetValueKind($nome); mudado_por = $mod; dono = $dono }
            }
        }
    }
    $lista
}

# ============================================================================
# 8. Associações de arquivo, atalhos e ícones
# ============================================================================
$R.associacoes = Invoke-Secao 'Associações de arquivo e protocolo (escolha do usuário) + Visualizador de Fotos' {
    $ext = @()
    $fe = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts'
    foreach ($k in Get-ChildItem -LiteralPath $fe -ErrorAction SilentlyContinue) {
        $uc = Get-ItemProperty -LiteralPath (Join-Path $k.PSPath 'UserChoice') -ErrorAction SilentlyContinue
        if ($uc -and $uc.ProgId) { $ext += [ordered]@{ extensao = $k.PSChildName; progid = $uc.ProgId } }
    }
    $prot = @()
    foreach ($pr in 'http','https','mailto','ftp','ms-settings') {
        $uc = Get-ItemProperty -LiteralPath ("HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\{0}\UserChoice" -f $pr) -ErrorAction SilentlyContinue
        $prot += [ordered]@{ protocolo = $pr; progid = $(if ($uc) { $uc.ProgId } else { '(padrão)' }) }
    }
    $pv = 'C:\Program Files\Windows Photo Viewer\PhotoViewer.dll'
    $cap = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows Photo Viewer\Capabilities\FileAssociations' -ErrorAction SilentlyContinue
    $capExt = @()
    if ($cap) { $capExt = @($cap.PSObject.Properties | Where-Object { $_.Name -like '.*' } | ForEach-Object { "{0}={1}" -f $_.Name, $_.Value }) }
    $xml = ''
    if (Test-WOApply) {
        $xml = Join-Path $Saida 'associacoes_padrao.xml'
        New-Item -ItemType Directory -Force -Path $Saida | Out-Null
        & dism.exe /Online /Export-DefaultAppAssociations:"$xml" | Out-Null
    }
    [ordered]@{ por_extensao = $ext; protocolos = $prot
                visualizador_fotos = [ordered]@{ dll_existe = [bool](Test-Path -LiteralPath $pv); extensoes_registradas = $capExt
                                                 extensoes_usando = @($ext | Where-Object { $_.progid -like 'PhotoViewer.FileAssoc*' } | ForEach-Object { $_.extensao }) }
                xml_padrao = $xml }
}
$R.atalhos_icones = Invoke-Secao 'Atalhos (área de trabalho, Iniciar, barra) e ícones do sistema' {
    $sh = New-Object -ComObject WScript.Shell
    function Get-Atalhos { param([string]$Pasta, [switch]$Recursivo)
        Get-ChildItem -LiteralPath $Pasta -File -Recurse:$Recursivo -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.lnk','.url' } | ForEach-Object {
            $alvo = ''; if ($_.Extension -eq '.lnk') { try { $alvo = $sh.CreateShortcut($_.FullName).TargetPath } catch { } }
            [ordered]@{ nome = $_.BaseName; alvo = $alvo; quebrado = [bool]($alvo -and -not (Test-Path -LiteralPath $alvo)) } } }
    $mesa = @(Get-Atalhos ([Environment]::GetFolderPath('Desktop'))) + @(Get-Atalhos (Join-Path $env:PUBLIC 'Desktop'))
    $iniciar = @(Get-Atalhos (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs') -Recursivo) + @(Get-Atalhos (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs') -Recursivo)
    $barra = @(Get-Atalhos (Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar'))
    $si = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons' -ErrorAction SilentlyContinue
    $shellIcons = @(); if ($si) { $shellIcons = @($si.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' } | ForEach-Object { [ordered]@{ indice = $_.Name; icone = [string]$_.Value } }) }
    $clsid = [ordered]@{ 'Este Computador' = '{20D04FE0-3AEA-1069-A2D8-08002B30309D}'; 'Lixeira' = '{645FF040-5081-101B-9F08-00AA002F954E}'
                         'Rede' = '{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}'; 'Arquivos do usuário' = '{59031a47-3f72-44a7-89c5-5595fe6b30ee}'
                         'Painel de Controle' = '{5399E694-6CE5-4D6C-8FCE-1D8870FDCBA0}' }
    $sistema = foreach ($n in $clsid.Keys) {
        $u = Get-ItemProperty -LiteralPath ("HKCU:\Software\Classes\CLSID\{0}\DefaultIcon" -f $clsid[$n]) -ErrorAction SilentlyContinue
        $m = Get-ItemProperty -LiteralPath ("HKLM:\SOFTWARE\Classes\CLSID\{0}\DefaultIcon" -f $clsid[$n]) -ErrorAction SilentlyContinue
        [ordered]@{ item = $n; usuario = $(if ($u) { [string]$u.'(default)' } else { '' }); sistema = $(if ($m) { [string]$m.'(default)' } else { '' })
                    lixeira_cheia = $(if ($u -and $u.full) { [string]$u.full } else { '' }); lixeira_vazia = $(if ($u -and $u.empty) { [string]$u.empty } else { '' }) }
    }
    $vis = Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel' -ErrorAction SilentlyContinue
    $visiveis = @(); if ($vis) { $visiveis = @($vis.PSObject.Properties | Where-Object { $_.Name -like '{*' } | ForEach-Object { "{0}={1}" -f $_.Name, $_.Value }) }
    $cur = Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\Cursors' -ErrorAction SilentlyContinue
    $cursores = @(); if ($cur) { $cursores = @($cur.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' } | ForEach-Object { "{0}={1}" -f $_.Name, $_.Value }) }
    [ordered]@{ area_de_trabalho = $mesa; menu_iniciar_total = $iniciar.Count; menu_iniciar_quebrados = @($iniciar | Where-Object { $_.quebrado }); barra_fixados = $barra
                shell_icons = $shellIcons; icones_sistema = @($sistema); icones_mesa_visiveis = $visiveis; cursores = $cursores }
}

# ============================================================================
# 9. Drivers e dispositivos
# ============================================================================
$R.drivers = Invoke-Secao 'Drivers (de terceiros, principais, com erro, em execução no kernel)' {
    $terceiros = @(Get-WindowsDriver -Online -ErrorAction SilentlyContinue | Sort-Object ProviderName, ClassName | ForEach-Object {
        [ordered]@{ inf = $_.Driver; original = (Split-Path $_.OriginalFileName -Leaf); fornecedor = $_.ProviderName; classe = $_.ClassName
                    versao = $_.Version; data = $(if ($_.Date) { $_.Date.ToString('yyyy-MM-dd') } else { '' }); boot_critico = [bool]$_.BootCritical } })
    $chave = @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue | Where-Object { $_.DeviceClass -in 'DISPLAY','MEDIA','NET','BLUETOOTH','SCSIADAPTER','HDCONTROLLER','SYSTEM','USB','HIDCLASS','AUDIOENDPOINT','XNACOMPOSITE' -and $_.DeviceName } |
        Sort-Object DeviceClass, DeviceName | ForEach-Object {
            [ordered]@{ classe = $_.DeviceClass; dispositivo = $_.DeviceName; fabricante = $_.Manufacturer; fornecedor = $_.DriverProviderName; versao = $_.DriverVersion
                        data = $(if ($_.DriverDate) { ([datetime]$_.DriverDate).ToString('yyyy-MM-dd') } else { '' }); inf = $_.InfName; id = ($_.DeviceID -replace '\\[^\\]+$', '') } })
    $erro = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.ConfigManagerErrorCode -ne 0 } | ForEach-Object {
        [ordered]@{ dispositivo = $_.Name; codigo = [int]$_.ConfigManagerErrorCode; status = $_.Status; id = $_.DeviceID; classe = $_.PNPClass } })
    $kernel = @(Get-CimInstance Win32_SystemDriver -Filter "State='Running'" -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object {
        $bin = [Environment]::ExpandEnvironmentVariables(($_.PathName -replace '^\\\?\?\\', '' -replace '^\\SystemRoot', $env:SystemRoot -replace '^system32', (Join-Path $env:SystemRoot 'system32')))
        $emp = Get-Empresa $bin
        [ordered]@{ nome = $_.Name; exibicao = $_.DisplayName; binario = $bin; empresa = $emp; terceiro = [bool]($emp -and $emp -notmatch 'Microsoft') } })
    $filtros = @(& fltmc.exe filters 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match '\S' })
    # Candidatos a latência DPC (seção 12.6): drivers de terceiros no kernel, áudio virtual, RGB, controle
    $dpc = @($kernel | Where-Object { $_.terceiro -or $_.nome -match 'JBL|Quantum|AURA|Asus|amdfendr|amdlog|Lasso|GameSir|vigem|HidHide|npcap|tap|wintun' } | ForEach-Object { "{0} ({1})" -f $_.nome, $_.empresa })
    [ordered]@{ terceiros = $terceiros; principais = $chave; com_erro = $erro; kernel_em_execucao = $kernel; minifiltros = $filtros; candidatos_dpc = $dpc }
}

# ============================================================================
# 10. Armazenamento
# ============================================================================
$R.armazenamento = Invoke-Secao 'Armazenamento: SMART, TRIM, mídia, pagefile, hibernação, restauração' {
    $discos = @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object DeviceId | ForEach-Object {
        $rc = $null; try { $rc = $_ | Get-StorageReliabilityCounter -ErrorAction Stop } catch { }
        [ordered]@{ id = $_.DeviceId; nome = $_.FriendlyName; modelo = $_.Model; midia = [string]$_.MediaType; barramento = [string]$_.BusType
                    gb = [math]::Round($_.Size / 1GB); saude = [string]$_.HealthStatus; firmware = $_.FirmwareVersion
                    temperatura_c = $(if ($rc) { $rc.Temperature } else { $null }); desgaste_pct = $(if ($rc) { $rc.Wear } else { $null })
                    erros_leitura = $(if ($rc) { $rc.ReadErrorsTotal } else { $null }); erros_escrita = $(if ($rc) { $rc.WriteErrorsTotal } else { $null })
                    horas_ligado = $(if ($rc) { $rc.PowerOnHours } else { $null }); ciclos = $(if ($rc) { $rc.StartStopCycleCount } else { $null }) } })
    $nvme = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.FriendlyName -match 'NVM|NVMe' -or $_.InstanceId -match 'NVME' } | ForEach-Object { "{0} | {1}" -f $_.FriendlyName, ($_.InstanceId -replace '(&SUBSYS.*)$', '') })
    $vol = @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter } | Sort-Object DriveLetter | ForEach-Object {
        [ordered]@{ letra = [string]$_.DriveLetter; rotulo = $_.FileSystemLabel; sistema = $_.FileSystem; gb = [math]::Round($_.Size / 1GB, 1)
                    livre_gb = [math]::Round($_.SizeRemaining / 1GB, 1); livre_pct = $(if ($_.Size) { [math]::Round(100 * $_.SizeRemaining / $_.Size, 1) } else { 0 }) } })
    $trim = @(& fsutil.exe behavior query DisableDeleteNotify 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ })
    $cs = Get-CimInstance Win32_ComputerSystem
    $pf = [ordered]@{ automatico = [bool]$cs.AutomaticManagedPagefile
                      arquivos = @(Get-CimInstance Win32_PageFileSetting -ErrorAction SilentlyContinue | ForEach-Object { [ordered]@{ arquivo = $_.Name; inicial_mb = $_.InitialSize; maximo_mb = $_.MaximumSize } })
                      uso = @(Get-CimInstance Win32_PageFileUsage -ErrorAction SilentlyContinue | ForEach-Object { [ordered]@{ arquivo = $_.Name; alocado_mb = $_.AllocatedBaseSize; em_uso_mb = $_.CurrentUsage; pico_mb = $_.PeakUsage } }) }
    $pw = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction SilentlyContinue
    $sm = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction SilentlyContinue
    $hib = [ordered]@{ HibernateEnabled = $(if ($pw) { $pw.HibernateEnabled } else { $null }); HiberbootEnabled_FastStartup = $(if ($sm) { $sm.HiberbootEnabled } else { $null })
                       hiberfil_existe = [bool](Test-Path -LiteralPath 'C:\hiberfil.sys'); powercfg_a = @(& powercfg.exe /a 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ }) }
    $srk = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' -ErrorAction SilentlyContinue
    $rest = [ordered]@{
        pontos = @(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | ForEach-Object { [ordered]@{ numero = $_.SequenceNumber; descricao = $_.Description; criado = $_.ConvertToDateTime($_.CreationTime).ToString('s') } })
        cota = @(& vssadmin.exe list shadowstorage 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ })
        SystemRestorePointCreationFrequency = $(if ($srk -and $null -ne $srk.SystemRestorePointCreationFrequency) { $srk.SystemRestorePointCreationFrequency } else { 'ausente (padrão do Windows: 1440 min)' })
        # Volumes com Proteção do Sistema ligada: lista do cliente SPP (C: aparece como "C%3A")
        protecao_volumes = @((Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SPP\Clients' -ErrorAction SilentlyContinue).'{09F7EDC5-294E-4180-AF6A-FB0E6A0E9513}' | ForEach-Object { [uri]::UnescapeDataString(("$_" -replace '^.*:\(', '' -replace '\)$', '')) }) }
    $reservado = @(& dism.exe /Online /Get-ReservedStorageState 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ -match ':|Reserv' })
    $grandes = [ordered]@{}
    foreach ($a in 'C:\pagefile.sys','C:\swapfile.sys','C:\hiberfil.sys') { $i = Get-Item -LiteralPath $a -Force -ErrorAction SilentlyContinue; if ($i) { $grandes[$a] = [math]::Round($i.Length / 1GB, 2) } }
    if ($TamanhoPastas) {
        foreach ($d in 'C:\Windows','C:\Program Files','C:\Program Files (x86)','C:\ProgramData','C:\Users','C:\WRB','C:\Projetos') {
            if (-not (Test-Path -LiteralPath $d)) { continue }
            $soma = (Get-ChildItem -LiteralPath $d -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
            $grandes[$d] = [math]::Round($soma / 1GB, 2)
            Write-WOInfo ("{0}: {1:N2} GB" -f $d, $grandes[$d])
        }
        Get-ChildItem -LiteralPath 'C:\' -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin 'Windows','Program Files','Program Files (x86)','ProgramData','Users','WRB','Projetos','$Recycle.Bin','System Volume Information','Recovery','Config.Msi','Documents and Settings' } | ForEach-Object {
            $soma = (Get-ChildItem -LiteralPath $_.FullName -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
            $grandes[$_.FullName] = [math]::Round($soma / 1GB, 2)
        }
    }
    $cstore = @()
    if ($ComponentStore) { $cstore = @(& dism.exe /Online /Cleanup-Image /AnalyzeComponentStore 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ -match ':' -and $_ -notmatch '^\[' }) }
    [ordered]@{ discos = $discos; controlador_nvme = $nvme; volumes = $vol; trim = $trim; pagefile = $pf; hibernacao = $hib; restauracao = $rest
                armazenamento_reservado = $reservado; tamanhos_gb = $grandes; component_store = $cstore }
}

# ============================================================================
# 11. Seção 9 do CLAUDE.md: Defender, atualizações, UAC, firewall (só registrar desvios)
# ============================================================================
$R.secao9 = Invoke-Secao 'Seção 9: Defender, atualizações, UAC e firewall (desvios só registrados)' {
    $mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
    $pref = Get-MpPreference -ErrorAction SilentlyContinue
    $wu = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -ErrorAction SilentlyContinue
    $au = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -ErrorAction SilentlyContinue
    $uac = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -ErrorAction SilentlyContinue
    $tarefaMmpc = Get-ScheduledTask -TaskPath '\WinOptimizador\' -ErrorAction SilentlyContinue | Select-Object -First 1
    $infoMmpc = $null; if ($tarefaMmpc) { $infoMmpc = $tarefaMmpc | Get-ScheduledTaskInfo -ErrorAction SilentlyContinue }
    $orq = @(Get-ScheduledTask -TaskPath '\Microsoft\Windows\UpdateOrchestrator\' -ErrorAction SilentlyContinue | ForEach-Object { "{0}={1}" -f $_.TaskName, $_.State })
    $itens = @()
    function Add-Item { param([string]$Item, [string]$Esperado, $Atual, [bool]$Ok, [string]$Nota = '')
        $script:itensSec9 += [ordered]@{ item = $Item; esperado = $Esperado; atual = [string]$Atual; desvio = (-not $Ok); nota = $Nota } }
    $script:itensSec9 = @()
    $rt = $null; $tp = $null; if ($mp) { $rt = $mp.RealTimeProtectionEnabled; $tp = $mp.IsTamperProtected }
    Add-Item 'Defender: proteção em tempo real' 'ligada' $rt ($rt -eq $true)
    Add-Item 'Defender: Tamper Protection' 'ligado (9.3)' $tp ($tp -eq $true) 'Ligar só pela tela Segurança do Windows (não há caminho por script)'
    Add-Item 'Defender: modo' 'Normal' $(if ($mp) { $mp.AMRunningMode } else { '' }) ($mp -and $mp.AMRunningMode -eq 'Normal')
    $idade = $null; if ($mp) { $idade = $mp.AntivirusSignatureAge }
    Add-Item 'Defender: idade das assinaturas (dias)' '<= 2' $idade ($null -ne $idade -and $idade -le 2) $(if ($mp) { "versão {0}, atualizada em {1}" -f $mp.AntivirusSignatureVersion, $mp.AntivirusSignatureLastUpdated } else { '' })
    $fb = ''; if ($pref) { $fb = $pref.SignatureFallbackOrder }
    Add-Item 'Defender: fonte independente do WU' 'SignatureFallbackOrder com MMPC' $fb ($fb -match 'MMPC')
    Add-Item 'Defender: tarefa de assinaturas via MMPC' 'existe, última execução OK' $(if ($tarefaMmpc) { "{0}{1} ({2}); última {3} resultado 0x{4:X}" -f $tarefaMmpc.TaskPath, $tarefaMmpc.TaskName, $tarefaMmpc.State, $infoMmpc.LastRunTime, [int64]$infoMmpc.LastTaskResult } else { 'ausente' }) ($tarefaMmpc -and $infoMmpc -and $infoMmpc.LastTaskResult -eq 0)
    $exPath = @(); $exProc = @(); $exExt = @()
    if ($pref) { $exPath = @($pref.ExclusionPath); $exProc = @($pref.ExclusionProcess); $exExt = @($pref.ExclusionExtension) }
    $unidade = @($exPath | Where-Object { $_ -match '^[A-Za-z]:\\?$' })
    Add-Item 'Defender: exclusões sem unidade inteira' 'nenhuma unidade inteira' ($unidade -join ', ') ($unidade.Count -eq 0)
    Add-Item 'Defender: exclusões sem extensão genérica' 'nenhuma extensão' ($exExt -join ', ') (@($exExt | Where-Object { $_ }).Count -eq 0)
    $svcWu = Get-CimInstance Win32_Service -Filter "Name='wuauserv'"
    Add-Item 'Windows Update: serviço vivo' 'wuauserv não Desabilitado' ("{0}/{1}" -f $svcWu.StartMode, $svcWu.State) ($svcWu.StartMode -ne 'Disabled')
    Add-Item 'WU: NoAutoUpdate' '1' $(if ($au) { $au.NoAutoUpdate } else { '' }) ($au -and $au.NoAutoUpdate -eq 1)
    Add-Item 'WU: AUOptions' '2 (notifica)' $(if ($au) { $au.AUOptions } else { '' }) ($au -and $au.AUOptions -eq 2)
    Add-Item 'WU: TargetReleaseVersion' '1' $(if ($wu) { $wu.TargetReleaseVersion } else { '' }) ($wu -and $wu.TargetReleaseVersion -eq 1)
    Add-Item 'WU: TargetReleaseVersionInfo' '25H2 (build atual)' $(if ($wu) { $wu.TargetReleaseVersionInfo } else { '' }) ($wu -and $wu.TargetReleaseVersionInfo -eq '25H2')
    Add-Item 'WU: DisableWindowsUpdateAccess (anterior ao projeto)' 'não exigido pela 9.1' $(if ($wu) { $wu.DisableWindowsUpdateAccess } else { '' }) $true 'Bloqueia a tela do Windows Update; atualizar exige tirar a política (ver RELATORIO_FINAL §8)'
    Add-Item 'WU: tarefas do Update Orchestrator' 'reinício automático desativado' ($orq -join '; ') $true 'Conferir item a item no relatório'
    $lua = $null; $cpba = $null; if ($uac) { $lua = $uac.EnableLUA; $cpba = $uac.ConsentPromptBehaviorAdmin }
    Add-Item 'UAC: EnableLUA' '1' $lua ($lua -eq 1)
    Add-Item 'UAC: ConsentPromptBehaviorAdmin' '0 (eleva sem prompt)' $cpba ($cpba -eq 0)
    foreach ($f in Get-NetFirewallProfile -ErrorAction SilentlyContinue) { Add-Item ("Firewall: perfil {0}" -f $f.Name) 'ligado' $f.Enabled ([string]$f.Enabled -eq 'True') }
    [ordered]@{ itens = $script:itensSec9; exclusoes_pasta = $exPath; exclusoes_processo = $exProc; exclusoes_extensao = $exExt; update_orchestrator = $orq }
}

# ============================================================================
# Resumo e gravação
# ============================================================================
Write-WOEtapa 'Resumo'
$res = [ordered]@{
    servicos = @($R.servicos).Count; servicos_rodando = @($R.servicos | Where-Object { $_.estado -eq 'Running' }).Count
    servicos_automaticos = @($R.servicos | Where-Object { $_.inicio -like 'Auto*' }).Count
    processos = @($R.processos).Count; svchost = @($R.processos | Where-Object { $_.nome -eq 'svchost.exe' }).Count
    tarefas = @($R.tarefas).Count; tarefas_habilitadas = @($R.tarefas | Where-Object { $_.estado -ne 'Disabled' }).Count
    inicializacao_run_pastas = @($R.inicializacao.run_e_pastas).Count; inicializacao_tarefas_logon = @($R.inicializacao.tarefas_de_logon).Count
    appx_usuario = @($R.appx.usuario).Count; appx_candidatos = @($R.appx.usuario | Where-Object { $_.classe -eq 'candidato (Fase 2)' }).Count; appx_provisionados = @($R.appx.provisionados).Count
    capabilities_instaladas = @($R.capabilities).Count; recursos_ligados = @($R.recursos).Count
    regras_firewall = @($R.firewall.regras).Count; regras_programa_inexistente = @($R.firewall.regras | Where-Object { -not $_.programa_existe }).Count
    politicas = @($R.politicas).Count; drivers_terceiros = @($R.drivers.terceiros).Count; dispositivos_com_erro = @($R.drivers.com_erro).Count
    desvios_secao9 = @($R.secao9.itens | Where-Object { $_.desvio }).Count
    itens_dono_a_investigar = @(@($R.servicos) + @($R.processos) | Where-Object { $_.dono -eq 'a investigar' }).Count
}
$R.resumo = $res
foreach ($k in $res.Keys) { Write-WOInfo ("{0,-32} {1}" -f $k, $res[$k]) }

if (Test-WOApply) {
    New-Item -ItemType Directory -Force -Path $Saida | Out-Null
    $utf8 = New-Object Text.UTF8Encoding($true)
    foreach ($k in @($R.Keys)) {
        if ($k -in 'gerado_em','computador','usuario') { continue }
        [IO.File]::WriteAllText((Join-Path $Saida ("{0}.json" -f $k)), ($R[$k] | ConvertTo-Json -Depth 8), $utf8)
    }
    Write-WOOk ("inventário gravado em {0}" -f $Saida)
    (Get-WOContexto).Contadores.Aplicadas++
} else {
    Write-WOPlano ("gravaria o inventário (JSON) em {0}" -f $Saida)
    (Get-WOContexto).Contadores.Planejadas++
}
exit (Complete-WinOpt)
