<#
BIBLIOTECA : WinOpt.psm1 (infraestrutura comum do WinOptimizador)
OBJETIVO   : Dar a todos os módulos o mesmo comportamento de DryRun/Apply, log,
             baseline "write-once" para rollback exato e bloqueios por código
             das regras das seções 3, 4, 5.10 e 11.2 do CLAUDE.md.
RISCO      : NENHUM por si só — não altera nada; só oferece funções.
NOTA       : Não é um módulo de domínio (não muda o sistema). Cada NN_*.ps1
             importa esta biblioteca DEPOIS de checar a versão do PowerShell.

Convenções:
  - Sem -Apply, toda função de mudança apenas imprime "[DRYRUN] faria: ...".
  - O estado ORIGINAL de cada item é gravado em _baseline\estado\<Modulo>.json
    na primeira vez que o item é alterado (write-once). Rodar o módulo de novo
    nunca sobrescreve o original — é isso que permite ao RB_ voltar exatamente
    ao estado de antes, mesmo após várias execuções (idempotência, regra 5.5).
#>

# ----------------------------------------------------------------------------
# Contexto da execução
# ----------------------------------------------------------------------------
$script:Ctx = @{
    Modulo      = $null
    Apply       = $false
    Raiz        = (Split-Path -Parent $PSScriptRoot)
    DirBaseline = $null
    DirEstado   = $null
    DirLogs     = $null
    LogPath     = $null
    Estado      = $null      # hashtable em memória do estado original deste módulo
    Proibidos   = @()        # caminhos de Registro proibidos para ESTE módulo (prefixo)
    Contadores  = @{ Aplicadas = 0; Planejadas = 0; JaNoAlvo = 0; Bloqueadas = 0; Erros = 0; Adiadas = 0 }
}

# Seção 4.2 (boot), 4.3 (carga de trabalho), 4.1 (runtimes) e 4.4 (wuauserv).
# Qualquer tentativa de mudar o tipo de inicialização destes serviços é BLOQUEADA.
$script:ServicosProtegidos = @(
    'DcomLaunch','RpcSs','RpcEptMapper','LSM','ProfSvc','BrokerInfrastructure','Power','PlugPlay',
    'CoreMessagingRegistrar','SystemEventsBroker','Schedule','UserManager','EventLog','DeviceInstall',
    'StateRepository','gpsvc','AppXSvc','ClipSVC','TrustedInstaller','msiserver',
    'Audiosrv','AudioEndpointBuilder','AudioSrvGraphIsolation','Dhcp','Dnscache','nsi','NlaSvc',
    'AMD External Events Utility','Winmgmt','GameInputSvc','wuauserv',
    # Defender (seção 9.3 — ativo): nunca mexer na inicialização destes
    'WinDefend','MDCoreSvc','WdNisSvc','SecurityHealthService','wscsvc','mpssvc','BFE'
)

# Seção 4.1 + lista do prompt do módulo 01: padrões de pacote Appx que NUNCA saem.
$script:AppxProtegidos = @(
    'Microsoft.XboxGamingOverlay','Microsoft.XboxGameCallableUI','Microsoft.GamingApp','Microsoft.GameInput',
    'Microsoft.WindowsStore','Microsoft.StorePurchaseApp','Microsoft.VCLibs*','Microsoft.NET.Native*',
    'Microsoft.UI.Xaml*','Microsoft.WindowsCalculator','Microsoft.WindowsTerminal','Microsoft.DesktopAppInstaller',
    'Microsoft.SecHealthUI','Microsoft.WindowsNotepad','Microsoft.PowerShell','Microsoft.WindowsAppRuntime*',
    'MicrosoftCorporationII.WinAppRuntime*','Microsoft.Winget.Source','Microsoft.LanguageExperiencePack*',
    'Microsoft.Xbox.TCUI','Microsoft.XboxIdentityProvider','Microsoft.*VideoExtension*','Microsoft.*ImageExtension*',
    'Microsoft.WebMediaExtensions','Microsoft.ApplicationCompatibilityEnhancements','AdvancedMicroDevicesInc*'
)

# ----------------------------------------------------------------------------
# Saída padronizada (tudo vai para o transcript)
# ----------------------------------------------------------------------------
function Write-WOEtapa  { param([string]$Texto) Write-Host ""; Write-Host "== $Texto ==" -ForegroundColor Cyan }
function Write-WOInfo   { param([string]$Texto) Write-Host "    $Texto" -ForegroundColor Gray }
function Write-WOOk     { param([string]$Texto) Write-Host "[OK] $Texto" -ForegroundColor Green }
function Write-WOJa     { param([string]$Texto) Write-Host "[=]  já no alvo: $Texto" -ForegroundColor DarkGreen }
function Write-WOPlano  { param([string]$Texto) Write-Host "[DRYRUN] faria: $Texto" -ForegroundColor Magenta }
function Write-WOAviso  { param([string]$Texto) Write-Host "[!]  $Texto" -ForegroundColor Yellow }
function Write-WOErro   { param([string]$Texto) Write-Host "[X]  $Texto" -ForegroundColor Red }
function Write-WOBloqueio {
    param([string]$Texto)
    $script:Ctx.Contadores.Bloqueadas++
    Write-Host "[BLOQUEADO] $Texto" -ForegroundColor Red
}

function Test-WOApply { return [bool]$script:Ctx.Apply }
function Get-WORaiz   { return $script:Ctx.Raiz }
function Get-WOContexto { return $script:Ctx }

# ----------------------------------------------------------------------------
# Início / fim
# ----------------------------------------------------------------------------
function Initialize-WinOpt {
    param(
        [Parameter(Mandatory)][string]$Modulo,
        [bool]$Apply = $false,
        [string[]]$RegistroProibido = @(),
        # Só para ferramentas SOMENTE LEITURA (ex.: ferramentas\Medir.ps1 na tarefa de logon): rodar sem elevação
        # evita que uma tarefa elevada execute script de pasta que o usuário comum pode alterar (escalada de
        # privilégio). Módulos que mudam o sistema NUNCA usam esta opção.
        [switch]$PermitirSemAdmin
    )
    # Elevação: sem admin, metade das consultas volta vazia e as gravações falham.
    $ehAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
               ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $script:Ctx.Elevado = $ehAdmin
    if (-not $ehAdmin -and -not $PermitirSemAdmin) {
        Write-Host "ERRO: execute em PowerShell 5.1 ELEVADO (Administrador)." -ForegroundColor Red
        exit 2
    }

    $script:Ctx.Modulo      = $Modulo
    $script:Ctx.Apply       = $Apply
    $script:Ctx.DirBaseline = Join-Path $script:Ctx.Raiz '_baseline'
    $script:Ctx.DirEstado   = Join-Path $script:Ctx.DirBaseline 'estado'
    $script:Ctx.DirLogs     = Join-Path $script:Ctx.Raiz '_logs'
    $script:Ctx.Proibidos   = $RegistroProibido
    foreach ($d in $script:Ctx.DirBaseline, $script:Ctx.DirEstado, $script:Ctx.DirLogs) {
        if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    }

    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $script:Ctx.LogPath = Join-Path $script:Ctx.DirLogs ("{0}_{1}.log" -f $Modulo, $stamp)
    try { Start-Transcript -LiteralPath $script:Ctx.LogPath -Force | Out-Null } catch { }

    $script:Ctx.Estado = Read-WOEstado -Modulo $Modulo
    if ($null -eq $script:Ctx.Estado) { $script:Ctx.Estado = [ordered]@{} }

    $modo = 'DRY-RUN (nada é alterado)'
    if ($Apply) { $modo = 'APPLY (alterações reais)' }
    Write-Host ('=' * 78) -ForegroundColor White
    Write-Host (" {0}  |  modo: {1}" -f $Modulo, $modo) -ForegroundColor White
    Write-Host (" raiz: {0}" -f $script:Ctx.Raiz) -ForegroundColor White
    Write-Host (" log : {0}" -f $script:Ctx.LogPath) -ForegroundColor White
    Write-Host (" PS {0} | {1} | {2}" -f $PSVersionTable.PSVersion, $env:USERNAME, (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) -ForegroundColor White
    Write-Host ('=' * 78) -ForegroundColor White
}

function Complete-WinOpt {
    $c = $script:Ctx.Contadores
    Write-Host ""
    Write-Host ('-' * 78) -ForegroundColor White
    Write-Host (" RESUMO {0}: aplicadas={1} planejadas={2} já_no_alvo={3} adiadas={4} bloqueadas={5} erros={6}" -f `
        $script:Ctx.Modulo, $c.Aplicadas, $c.Planejadas, $c.JaNoAlvo, $c.Adiadas, $c.Bloqueadas, $c.Erros) -ForegroundColor White
    if ($c.Bloqueadas -gt 0) { Write-Host " ATENÇÃO: houve tentativa bloqueada por regra do CLAUDE.md — revisar antes de -Apply." -ForegroundColor Red }
    Write-Host ('-' * 78) -ForegroundColor White
    try { Stop-Transcript | Out-Null } catch { }
    $codigo = 0
    if ($c.Erros -gt 0) { $codigo = 1 }
    if ($c.Bloqueadas -gt 0) { $codigo = 3 }
    return $codigo
}

# ----------------------------------------------------------------------------
# Execução DryRun-aware
# ----------------------------------------------------------------------------
function Invoke-WOAcao {
    param([Parameter(Mandatory)][string]$Descricao, [Parameter(Mandatory)][scriptblock]$Acao)
    if (-not $script:Ctx.Apply) {
        Write-WOPlano $Descricao
        $script:Ctx.Contadores.Planejadas++
        return $true
    }
    # Diário de mudanças (regra 6 da auditoria): uma linha ANTES de cada alteração (a descrição já traz
    # "de -> para" nas funções de Registro e serviço) e outra com o resultado. O original exato fica no
    # _baseline\estado (write-once); o diário é a linha do tempo de tudo que foi feito.
    Write-WODiario -Fase 'antes' -Acao $Descricao
    try {
        # $null = ... : a saída de comandos dentro da ação não pode "vazar" para o valor de retorno
        $null = & $Acao
        Write-WOOk $Descricao
        $script:Ctx.Contadores.Aplicadas++
        Write-WODiario -Fase 'ok' -Acao $Descricao
        return $true
    } catch {
        Write-WOErro ("{0} — {1}" -f $Descricao, $_.Exception.Message)
        $script:Ctx.Contadores.Erros++
        Write-WODiario -Fase 'erro' -Acao $Descricao -Erro $_.Exception.Message
        return $false
    }
}

function Write-WODiario {
    param([string]$Fase, [string]$Acao, [string]$Erro = '')
    try {
        $linha = [ordered]@{ quando = (Get-Date).ToString('s'); modulo = $script:Ctx.Modulo; fase = $Fase; acao = $Acao }
        if ($Erro) { $linha.erro = $Erro }
        $arq = Join-Path $script:Ctx.DirLogs ("{0}_diario.jsonl" -f $script:Ctx.Modulo)
        [IO.File]::AppendAllText($arq, ((ConvertTo-Json -InputObject $linha -Compress) + "`r`n"), (New-Object Text.UTF8Encoding($false)))
    } catch { }   # o diário nunca pode impedir a ação nem esconder o erro dela
}

# Ponto de restauração VERIFICADO (regra 8 da auditoria). O Checkpoint-Computer só emite AVISO (não erro)
# quando a frequência mínima (SystemRestorePointCreationFrequency) barra o ponto: sem esta conferência a
# etapa sairia [OK] sem ponto nenhum. Lança exceção se o ponto não aparecer.
function New-WOPontoRestauracao {
    param([Parameter(Mandatory)][string]$Descricao)
    $inicio = (Get-Date).AddSeconds(-5)
    Checkpoint-Computer -Description $Descricao -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop -WarningAction SilentlyContinue
    $novo = Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Where-Object { $_.Description -eq $Descricao -and $_.ConvertToDateTime($_.CreationTime) -ge $inicio }
    if (-not $novo) { throw ("o ponto de restauração '{0}' NÃO foi criado (frequência mínima? proteção do sistema desligada?)" -f $Descricao) }
}

# Executa binário nativo, joga a saída no transcript e lança exceção se o
# código de saída não estiver na lista de aceitos (nativos não lançam sozinhos).
function Invoke-WONativo {
    param([Parameter(Mandatory)][string]$Arquivo, [string[]]$Argumentos = @(), [int[]]$CodigosOk = @(0), [switch]$Silencioso)
    $saida = & $Arquivo @Argumentos 2>&1
    $codigo = $LASTEXITCODE
    if (-not $Silencioso) { $saida | ForEach-Object { Write-WOInfo ("{0}" -f $_) } }
    if ($CodigosOk -notcontains $codigo) {
        throw ("{0} {1} terminou com código {2}" -f $Arquivo, ($Argumentos -join ' '), $codigo)
    }
    return $saida
}

# ----------------------------------------------------------------------------
# Estado original (baseline por módulo, write-once)
# ----------------------------------------------------------------------------
function ConvertTo-WOHashtable {
    param($Objeto)
    if ($null -eq $Objeto) { return $null }
    if ($Objeto -is [System.Collections.IDictionary]) { return $Objeto }
    if ($Objeto -is [System.Management.Automation.PSCustomObject]) {
        $h = [ordered]@{}
        foreach ($p in $Objeto.PSObject.Properties) { $h[$p.Name] = ConvertTo-WOHashtable $p.Value }
        return $h
    }
    if ($Objeto -is [System.Collections.IEnumerable] -and -not ($Objeto -is [string])) {
        $lista = @()
        foreach ($i in $Objeto) { $lista += ,(ConvertTo-WOHashtable $i) }
        return ,$lista
    }
    return $Objeto
}

function Get-WOCaminhoEstado { param([string]$Modulo) return (Join-Path (Join-Path (Join-Path $script:Ctx.Raiz '_baseline') 'estado') ("{0}.json" -f $Modulo)) }

function Read-WOEstado {
    param([Parameter(Mandatory)][string]$Modulo)
    $p = Get-WOCaminhoEstado -Modulo $Modulo
    if (-not (Test-Path -LiteralPath $p)) { return $null }
    $txt = [IO.File]::ReadAllText($p)
    if ([string]::IsNullOrWhiteSpace($txt)) { return $null }
    return (ConvertTo-WOHashtable (ConvertFrom-Json $txt))
}

function Save-WOEstadoArquivo {
    $p = Get-WOCaminhoEstado -Modulo $script:Ctx.Modulo
    $json = $script:Ctx.Estado | ConvertTo-Json -Depth 8
    [IO.File]::WriteAllText($p, $json, (New-Object Text.UTF8Encoding($true)))
}

# Grava o valor ORIGINAL de um item. Se já existir, mantém o antigo (write-once).
# Em DryRun não grava nada (DryRun não pode ter efeito colateral).
function Save-WOEstado {
    param([Parameter(Mandatory)][string]$Chave, [Parameter(Mandatory)]$Valor)
    if (-not $script:Ctx.Apply) { return }
    if ($script:Ctx.Estado.Contains($Chave)) { return }
    $script:Ctx.Estado[$Chave] = $Valor
    Save-WOEstadoArquivo
}

function Get-WOEstadoItem { param([string]$Chave) if ($script:Ctx.Estado.Contains($Chave)) { return $script:Ctx.Estado[$Chave] } return $null }

# ----------------------------------------------------------------------------
# Registro
# ----------------------------------------------------------------------------
function Split-WORegCaminho {
    param([string]$Caminho)
    if ($Caminho -notmatch '^(HKLM|HKCU|HKU|HKCR):\\(.*)$') { throw "Caminho de Registro não suportado: $Caminho" }
    $raiz = switch ($Matches[1]) {
        'HKLM' { [Microsoft.Win32.Registry]::LocalMachine }
        'HKCU' { [Microsoft.Win32.Registry]::CurrentUser }
        'HKU'  { [Microsoft.Win32.Registry]::Users }
        'HKCR' { [Microsoft.Win32.Registry]::ClassesRoot }
    }
    return @{ Raiz = $raiz; Sub = $Matches[2].TrimEnd('\') }
}

function Get-WOReg {
    param([Parameter(Mandatory)][string]$Caminho, [Parameter(Mandatory)][AllowEmptyString()][string]$Nome)
    $r = [ordered]@{ Caminho = $Caminho; Nome = $Nome; ChaveExiste = $false; Existe = $false; Tipo = $null; Valor = $null }
    $s = Split-WORegCaminho $Caminho
    $k = $s.Raiz.OpenSubKey($s.Sub, $false)
    if ($null -eq $k) { return [pscustomobject]$r }
    try {
        $r.ChaveExiste = $true
        if ($k.GetValueNames() -contains $Nome) {
            $r.Existe = $true
            $r.Tipo   = $k.GetValueKind($Nome).ToString()
            $v = $k.GetValue($Nome, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            if ($v -is [byte[]]) { $v = [int[]]$v }
            $r.Valor = $v
        }
    } finally { $k.Close() }
    return [pscustomobject]$r
}

function Test-WORegIgual {
    param($Atual, $Novo, [string]$Tipo = '')
    # DWORD volta do .NET como Int32 com sinal (0xFFFFFFFF = -1): compara como 32 bits sem sinal
    if ($Tipo -eq 'DWord') {
        try { return ((([int64]$Atual) -band 4294967295) -eq (([int64]$Novo) -band 4294967295)) } catch { return $false }
    }
    if ($Tipo -eq 'QWord') { try { return ([int64]$Atual -eq [int64]$Novo) } catch { return $false } }
    if ($Atual -is [array] -or $Novo -is [array]) { return ((@($Atual) -join ',') -ceq (@($Novo) -join ',')) }
    return ("$Atual" -ceq "$Novo")
}

# Primeira chave da cadeia que NÃO existe (ex.: para HKCU:\A\B\C, se só HKCU:\A existe, devolve HKCU:\A\B).
# É gravada no estado para o rollback apagar o que o módulo criou, sem deixar chave vazia para trás.
function Get-WOAncestralAusente {
    param([string]$Caminho)
    $s = Split-WORegCaminho $Caminho
    $partes = $s.Sub -split '\\'
    $prefixo = ($Caminho -split ':\\')[0]
    for ($i = 1; $i -le $partes.Count; $i++) {
        $sub = ($partes[0..($i - 1)] -join '\')
        $k = $s.Raiz.OpenSubKey($sub, $false)
        if ($null -eq $k) { return ("{0}:\{1}" -f $prefixo, $sub) }
        $k.Close()
    }
    return $null
}

function Test-WORegArvoreVazia {
    param($Raiz, [string]$Sub)
    $k = $Raiz.OpenSubKey($Sub, $false)
    if ($null -eq $k) { return $true }
    try {
        if ($k.ValueCount -gt 0) { return $false }
        foreach ($f in $k.GetSubKeyNames()) { if (-not (Test-WORegArvoreVazia -Raiz $Raiz -Sub "$Sub\$f")) { return $false } }
        return $true
    } finally { $k.Close() }
}

function Test-WORegProibido {
    param([string]$Caminho, [string]$Nome, $Valor)
    # Seção 9.2: EnableLUA = 0 é proibido em qualquer módulo (quebra todo app UWP, inclusive Game Bar).
    if ($Nome -eq 'EnableLUA' -and "$Valor" -eq '0') { return 'EnableLUA=0 é proibido (seção 9.2)' }
    foreach ($p in $script:Ctx.Proibidos) {
        if ($Caminho.ToLowerInvariant().StartsWith($p.ToLowerInvariant())) { return "caminho fora do escopo deste módulo: $p" }
    }
    return $null
}

function New-WORegChave {
    param([string]$Caminho)
    $s = Split-WORegCaminho $Caminho
    $k = $s.Raiz.CreateSubKey($s.Sub)   # abre se existir; cria a cadeia se faltar (não apaga nada)
    if ($k) { $k.Close() }
}

function Write-WORegValor {
    param([string]$Caminho, [string]$Nome, [string]$Tipo, $Valor)
    New-WORegChave $Caminho
    $s = Split-WORegCaminho $Caminho
    $k = $s.Raiz.OpenSubKey($s.Sub, $true)
    try {
        $kind = [Microsoft.Win32.RegistryValueKind]$Tipo
        switch ($kind) {
            # DWORD acima de 0x7FFFFFFF precisa virar Int32 negativo para o .NET aceitar
            'DWord'       { $v = [int64]$Valor; if ($v -gt 2147483647) { $v -= 4294967296 }; $Valor = [int32]$v }
            'QWord'       { $Valor = [int64]$Valor }
            # Binary/None vazio: $null ou @() viram byte[] VAZIO ([byte[]]@($null) daria um byte 0); REG_NONE (ex.: os
            # valores de OpenWithProgids) volta do .NET como byte[] e só aceita byte[] (revisão de 29/11, 34_FirefoxFora)
            { $_ -in 'Binary', 'None', 'Unknown' } { if ($null -eq $Valor -or @($Valor).Count -eq 0) { $Valor = [byte[]]@() } else { $Valor = [byte[]]@($Valor) } }
            'MultiString' { $Valor = [string[]]@($Valor) }
            default       { $Valor = [string]$Valor }
        }
        $k.SetValue($Nome, $Valor, $kind)
    } finally { $k.Close() }
}

function Set-WOReg {
    param(
        [Parameter(Mandatory)][string]$Caminho,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Nome,
        [Parameter(Mandatory)][ValidateSet('DWord','QWord','String','ExpandString','MultiString','Binary')][string]$Tipo,
        [Parameter(Mandatory)]$Valor,
        [string]$Motivo = ''
    )
    $rotulo = "{0}\{1}" -f $Caminho, $Nome
    $bloq = Test-WORegProibido -Caminho $Caminho -Nome $Nome -Valor $Valor
    if ($bloq) { Write-WOBloqueio "$rotulo = $Valor — $bloq"; return $false }

    $atual = Get-WOReg -Caminho $Caminho -Nome $Nome
    $chave = "reg|$Caminho|$Nome"
    if ($atual.Existe -and $atual.Tipo -eq $Tipo -and (Test-WORegIgual $atual.Valor $Valor $Tipo)) {
        Save-WOEstado -Chave $chave -Valor $atual
        Write-WOJa ("{0} = {1}" -f $rotulo, (@($Valor) -join ','))
        $script:Ctx.Contadores.JaNoAlvo++
        return $true
    }
    $de = '<ausente>'
    if ($atual.Existe) { $de = "{0} ({1})" -f (@($atual.Valor) -join ','), $atual.Tipo }
    $desc = "{0}: {1} -> {2} ({3})" -f $rotulo, $de, (@($Valor) -join ','), $Tipo
    if ($Motivo) { $desc += " | $Motivo" }
    return (Invoke-WOAcao -Descricao $desc -Acao {
        Save-WOEstado -Chave $chave -Valor $atual
        $criada = Get-WOAncestralAusente $Caminho
        if ($criada) { Save-WOEstado -Chave "regkey|$criada" -Valor ([ordered]@{ Caminho = $criada }) }
        Write-WORegValor -Caminho $Caminho -Nome $Nome -Tipo $Tipo -Valor $Valor
    })
}

function Remove-WOReg {
    param([Parameter(Mandatory)][string]$Caminho, [Parameter(Mandatory)][AllowEmptyString()][string]$Nome, [string]$Motivo = '')
    $rotulo = "{0}\{1}" -f $Caminho, $Nome
    $bloq = Test-WORegProibido -Caminho $Caminho -Nome $Nome -Valor $null
    if ($bloq) { Write-WOBloqueio "remover $rotulo — $bloq"; return $false }
    $atual = Get-WOReg -Caminho $Caminho -Nome $Nome
    $chave = "reg|$Caminho|$Nome"
    if (-not $atual.Existe) {
        Write-WOJa "$rotulo ausente"
        $script:Ctx.Contadores.JaNoAlvo++
        return $true
    }
    $desc = "remover {0} (era {1})" -f $rotulo, (@($atual.Valor) -join ',')
    if ($Motivo) { $desc += " | $Motivo" }
    return (Invoke-WOAcao -Descricao $desc -Acao {
        Save-WOEstado -Chave $chave -Valor $atual
        $s = Split-WORegCaminho $Caminho
        $k = $s.Raiz.OpenSubKey($s.Sub, $true)
        try { $k.DeleteValue($Nome, $false) } finally { $k.Close() }
    })
}

# Restaura um registro gravado por Get-WOReg (usado pelos RB_).
function Restore-WOReg {
    param([Parameter(Mandatory)]$Registro)
    $Registro = ConvertTo-WOHashtable $Registro
    $caminho = $Registro.Caminho; $nome = $Registro.Nome
    $rotulo = "{0}\{1}" -f $caminho, $nome
    $agora = Get-WOReg -Caminho $caminho -Nome $nome
    if ($Registro.Existe) {
        if ($agora.Existe -and $agora.Tipo -eq $Registro.Tipo -and (Test-WORegIgual $agora.Valor $Registro.Valor $Registro.Tipo)) {
            Write-WOJa ("{0} = {1} (original)" -f $rotulo, (@($Registro.Valor) -join ',')); $script:Ctx.Contadores.JaNoAlvo++; return
        }
        [void](Invoke-WOAcao -Descricao ("restaurar {0} = {1} ({2})" -f $rotulo, (@($Registro.Valor) -join ','), $Registro.Tipo) -Acao {
            Write-WORegValor -Caminho $caminho -Nome $nome -Tipo $Registro.Tipo -Valor $Registro.Valor
        })
    } else {
        if ($agora.Existe) {
            [void](Invoke-WOAcao -Descricao ("restaurar {0}: remover (não existia antes)" -f $rotulo) -Acao {
                $s = Split-WORegCaminho $caminho
                $k = $s.Raiz.OpenSubKey($s.Sub, $true)
                try { $k.DeleteValue($nome, $false) } finally { $k.Close() }
            })
        } else { Write-WOJa "$rotulo já ausente (original)"; $script:Ctx.Contadores.JaNoAlvo++ }
        # Se a CHAVE inteira não existia e ficou vazia, remove para não deixar resíduo.
        if (-not $Registro.ChaveExiste) {
            $s = Split-WORegCaminho $caminho
            $k = $s.Raiz.OpenSubKey($s.Sub, $false)
            if ($k) {
                $vazia = ($k.ValueCount -eq 0 -and $k.SubKeyCount -eq 0); $k.Close()
                if ($vazia) {
                    [void](Invoke-WOAcao -Descricao "remover chave vazia criada pelo módulo: $caminho" -Acao {
                        $pai = Split-Path $s.Sub -Parent; $folha = Split-Path $s.Sub -Leaf
                        $kp = $s.Raiz.OpenSubKey($pai, $true)
                        try { $kp.DeleteSubKey($folha, $false) } finally { $kp.Close() }
                    })
                }
            }
        }
    }
}

# ----------------------------------------------------------------------------
# Serviços (lidos do Registro: independente do idioma do Windows)
# ----------------------------------------------------------------------------
function Get-WOServico {
    param([Parameter(Mandatory)][string]$Nome)
    $r = [ordered]@{ Nome = $Nome; Existe = $false; Inicio = $null; Estado = $null }
    $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("SYSTEM\CurrentControlSet\Services\$Nome", $false)
    if ($null -eq $k) { return [pscustomobject]$r }
    try {
        $start = $k.GetValue('Start', $null)
        if ($null -eq $start) { return [pscustomobject]$r }
        $r.Existe = $true
        $delayed = $k.GetValue('DelayedAutostart', 0)
        $r.Inicio = switch ([int]$start) {
            0 { 'Boot' } 1 { 'System' }
            2 { if ([int]$delayed -eq 1) { 'AutomaticDelayed' } else { 'Automatic' } }
            3 { 'Manual' } 4 { 'Disabled' } default { "Start=$start" }
        }
    } finally { $k.Close() }
    $svc = Get-Service -Name $Nome -ErrorAction SilentlyContinue
    if ($svc) { $r.Estado = $svc.Status.ToString() }
    return [pscustomobject]$r
}

function Test-WOServicoProtegido { param([string]$Nome) return ($script:ServicosProtegidos -contains $Nome) }

function Set-WOServico {
    param(
        [Parameter(Mandatory)][string]$Nome,
        [Parameter(Mandatory)][ValidateSet('Automatic','AutomaticDelayed','Manual','Disabled')][string]$Inicio,
        [string]$Motivo = ''
    )
    if (Test-WOServicoProtegido $Nome) { Write-WOBloqueio "serviço $Nome está na lista de preservação (seção 4) — mudança recusada"; return $false }
    $atual = Get-WOServico -Nome $Nome
    if (-not $atual.Existe) { Write-WOInfo "serviço $Nome não existe neste sistema — ignorado"; return $true }
    $chave = "svc|$Nome"
    if ($atual.Inicio -eq $Inicio) {
        Save-WOEstado -Chave $chave -Valor $atual
        Write-WOJa "serviço $Nome = $Inicio"; $script:Ctx.Contadores.JaNoAlvo++; return $true
    }
    $sc = @{ Automatic = 'auto'; AutomaticDelayed = 'delayed-auto'; Manual = 'demand'; Disabled = 'disabled' }[$Inicio]
    $desc = "serviço {0}: {1} -> {2}" -f $Nome, $atual.Inicio, $Inicio
    if ($Motivo) { $desc += " | $Motivo" }
    return (Invoke-WOAcao -Descricao $desc -Acao {
        Save-WOEstado -Chave $chave -Valor $atual
        [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\sc.exe" -Argumentos @('config', $Nome, 'start=', $sc) -Silencioso)
    })
}

function Restore-WOServico {
    param([Parameter(Mandatory)]$Registro)
    $Registro = ConvertTo-WOHashtable $Registro
    if (-not $Registro.Existe) { return }
    $nome = $Registro.Nome
    $agora = Get-WOServico -Nome $nome
    if ($agora.Inicio -eq $Registro.Inicio) { Write-WOJa "serviço $nome = $($Registro.Inicio) (original)"; $script:Ctx.Contadores.JaNoAlvo++; return }
    $sc = @{ Automatic = 'auto'; AutomaticDelayed = 'delayed-auto'; Manual = 'demand'; Disabled = 'disabled'; Boot = 'boot'; System = 'system' }[$Registro.Inicio]
    if (-not $sc) { Write-WOAviso "serviço ${nome}: início original '$($Registro.Inicio)' não mapeável — restaurar à mão"; return }
    [void](Invoke-WOAcao -Descricao ("restaurar serviço {0}: {1} -> {2}" -f $nome, $agora.Inicio, $Registro.Inicio) -Acao {
        [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\sc.exe" -Argumentos @('config', $nome, 'start=', $sc) -Silencioso)
    })
}

# ----------------------------------------------------------------------------
# Tarefas agendadas
# ----------------------------------------------------------------------------
function Get-WOTarefa {
    param([Parameter(Mandatory)][string]$Caminho, [Parameter(Mandatory)][string]$Nome)
    $t = Get-ScheduledTask -TaskPath $Caminho -TaskName $Nome -ErrorAction SilentlyContinue
    $r = [ordered]@{ Caminho = $Caminho; Nome = $Nome; Existe = [bool]$t; Habilitada = $null }
    if ($t) { $r.Habilitada = ($t.State.ToString() -ne 'Disabled') }
    return [pscustomobject]$r
}

function Set-WOTarefa {
    param([Parameter(Mandatory)][string]$Caminho, [Parameter(Mandatory)][string]$Nome, [Parameter(Mandatory)][bool]$Habilitada, [string]$Motivo = '')
    $atual = Get-WOTarefa -Caminho $Caminho -Nome $Nome
    $rotulo = "$Caminho$Nome"
    if (-not $atual.Existe) { Write-WOInfo "tarefa $rotulo não existe — ignorada"; return $true }
    $chave = "task|$Caminho|$Nome"
    if ($atual.Habilitada -eq $Habilitada) {
        Save-WOEstado -Chave $chave -Valor $atual
        Write-WOJa ("tarefa {0} habilitada={1}" -f $rotulo, $Habilitada); $script:Ctx.Contadores.JaNoAlvo++; return $true
    }
    $verbo = 'desabilitar'; if ($Habilitada) { $verbo = 'habilitar' }
    $desc = "{0} tarefa {1}" -f $verbo, $rotulo
    if ($Motivo) { $desc += " | $Motivo" }
    return (Invoke-WOAcao -Descricao $desc -Acao {
        Save-WOEstado -Chave $chave -Valor $atual
        if ($Habilitada) { Enable-ScheduledTask -TaskPath $Caminho -TaskName $Nome -ErrorAction Stop | Out-Null }
        else { Disable-ScheduledTask -TaskPath $Caminho -TaskName $Nome -ErrorAction Stop | Out-Null }
    })
}

function Restore-WOTarefa {
    param([Parameter(Mandatory)]$Registro)
    $Registro = ConvertTo-WOHashtable $Registro
    if (-not $Registro.Existe) { return }
    $agora = Get-WOTarefa -Caminho $Registro.Caminho -Nome $Registro.Nome
    $rotulo = "$($Registro.Caminho)$($Registro.Nome)"
    if (-not $agora.Existe) { Write-WOAviso "tarefa $rotulo sumiu — nada a restaurar"; return }
    if ($agora.Habilitada -eq $Registro.Habilitada) { Write-WOJa "tarefa $rotulo (original)"; $script:Ctx.Contadores.JaNoAlvo++; return }
    $c = $Registro.Caminho; $n = $Registro.Nome; $h = [bool]$Registro.Habilitada
    [void](Invoke-WOAcao -Descricao ("restaurar tarefa {0} habilitada={1}" -f $rotulo, $h) -Acao {
        if ($h) { Enable-ScheduledTask -TaskPath $c -TaskName $n -ErrorAction Stop | Out-Null }
        else { Disable-ScheduledTask -TaskPath $c -TaskName $n -ErrorAction Stop | Out-Null }
    })
}

# ----------------------------------------------------------------------------
# Gravação e execução SEGURAS em processo elevado. Revisão de segurança automática de 08/10/2026 sobre o commit
# 44b4c89: "toctou-elevated-exec" (20_OpenShell) e "elevated-write-user-controlled-dir" (23_Logon). Princípio: o
# processo ELEVADO nunca executa nem grava em caminho que um usuário comum consiga trocar entre a conferência e o
# uso — nem por junção/link (desvio da gravação para outra pasta), nem trocando o arquivo depois do SHA-256.
# ----------------------------------------------------------------------------

# Verdadeiro se o próprio item ou qualquer pasta acima dele (até a raiz da unidade) for ponto de nova análise
# (junção, link simbólico, ponto de montagem): é por aí que uma gravação elevada é desviada.
function Test-WOTemReparse {
    param([Parameter(Mandatory)][string]$Caminho)
    $c = [IO.Path]::GetFullPath($Caminho)
    while ($c) {
        if (Test-Path -LiteralPath $c) {
            $it = Get-Item -LiteralPath $c -Force -ErrorAction Stop
            # Só junção e link simbólico desviam a gravação. Arquivo/pasta "de nuvem" do OneDrive também tem o atributo
            # ReparsePoint, mas com LinkType vazio (revisão independente de 08/10/2026): não é desvio, não recusa.
            if (($it.Attributes -band [IO.FileAttributes]::ReparsePoint) -and ("$($it.LinkType)" -in 'Junction', 'SymbolicLink')) { return $true }
        }
        $pai = [IO.Path]::GetDirectoryName($c)
        if (-not $pai -or $pai -eq $c) { break }
        $c = $pai
    }
    return $false
}

# Pasta protegida: dono Administradores; DACL protegida (sem herança do ProgramData, que deixa Usuários CRIAR coisas):
# SISTEMA e Administradores com controle total; Usuários só leitura/execução.
$script:SddlProtegida = 'O:BAG:SYD:PAI(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)(A;OICI;0x1200a9;;;BU)'
$script:SidsAdmin = @('S-1-5-18', 'S-1-5-32-544', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464')   # SISTEMA, Administradores, TrustedInstaller
$script:MascaraEscrita = 0xD0156 -bor 0x40000000 -bor 0x10000000   # WriteData, AppendData, WriteEA, DeleteChild, WriteAttributes, Delete, WRITE_DAC, WRITE_OWNER, GENERIC_WRITE, GENERIC_ALL

# Verdadeiro se a pasta tem dono administrativo e NINGUÉM além de SISTEMA/Administradores/TrustedInstaller pode gravar.
function Test-WOPastaProtegida {
    param([Parameter(Mandatory)][string]$Caminho)
    $acl = Get-Acl -LiteralPath $Caminho
    if ($script:SidsAdmin -notcontains $acl.GetOwner([Security.Principal.SecurityIdentifier]).Value) { return $false }
    foreach ($r in $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if ($r.AccessControlType -ne 'Allow') { continue }
        if ($script:SidsAdmin -contains $r.IdentityReference.Value) { continue }
        if (([int64]$r.FileSystemRights -band $script:MascaraEscrita) -ne 0) { return $false }
    }
    return $true
}

# Garante uma pasta que só administradores alteram e devolve o caminho. Se não existe, cria JÁ com a ACL protegida
# (sem janela com a ACL herdada). Se existe, exige que não passe por junção e que já seja protegida; com
# -PodeCorrigir (só quando o estado do módulo prova que FOI ELE que criou a pasta), salva a ACL atual com
# "icacls /save" em _baseline\acl\ (CLAUDE.md 5.8) e aplica a protegida.
function Initialize-WOPastaProtegida {
    param([Parameter(Mandatory)][string]$Caminho, [switch]$PodeCorrigir)
    if (Test-WOTemReparse -Caminho $Caminho) { throw "o caminho $Caminho passa por junção/link: recusado para processo elevado" }
    if (-not (Test-Path -LiteralPath $Caminho)) {
        $sd = New-Object System.Security.AccessControl.DirectorySecurity
        $sd.SetSecurityDescriptorSddlForm($script:SddlProtegida)
        [void][IO.Directory]::CreateDirectory($Caminho, $sd)
    }
    if (Test-WOPastaProtegida -Caminho $Caminho) { return $Caminho }
    if (-not $PodeCorrigir) { throw "a pasta $Caminho existe e outro usuário pode gravar nela: recusado para processo elevado" }
    $dirAcl = Join-Path $script:Ctx.DirBaseline 'acl'
    if (-not (Test-Path -LiteralPath $dirAcl)) { New-Item -ItemType Directory -Path $dirAcl -Force | Out-Null }
    $bk = Join-Path $dirAcl ('acl_{0}_{1}.txt' -f (($Caminho -replace '[:\\ ]', '_').Trim('_')), (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $p = Start-Process -FilePath 'icacls.exe' -ArgumentList ('"{0}"' -f $Caminho), '/save', ('"{0}"' -f $bk), '/t' -Wait -PassThru -WindowStyle Hidden
    if ($p.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $bk)) { throw "icacls /save falhou (código $($p.ExitCode)): ACL não alterada" }
    $sd2 = Get-Acl -LiteralPath $Caminho
    $sd2.SetSecurityDescriptorSddlForm($script:SddlProtegida)
    Set-Acl -LiteralPath $Caminho -AclObject $sd2 -ErrorAction Stop
    if (-not (Test-WOPastaProtegida -Caminho $Caminho)) { throw "a ACL de $Caminho não ficou protegida" }
    Write-WOInfo ("ACL de {0} protegida (cópia da anterior: {1})" -f $Caminho, (Split-Path $bk -Leaf))
    return $Caminho
}

# Copia um arquivo baixado (instalador, zip) para a pasta protegida e confere o SHA-256 DA CÓPIA: é a cópia que o
# processo elevado executa ou lê. Fecha a janela "conferi o hash e depois alguém trocou o arquivo" (TOCTOU).
# Devolve { Arquivo, CriouPasta, CriouRaiz } para Remove-WOVerificado apagar a cópia (e as pastas que ESTA chamada
# criou, se ficarem vazias) logo depois do uso — a cópia é temporária, não fica resto.
function Copy-WOVerificado {
    # -Sha256 vazio: só copia para a pasta protegida (quem chama confere o CONTEÚDO da cópia, ex.: cabeçalhos de um .reg)
    param([Parameter(Mandatory)][string]$Origem, [AllowEmptyString()][string]$Sha256 = '',
          [string]$Pasta = (Join-Path $env:ProgramData 'WinOptimizador\verificados'))
    $raiz = Split-Path $Pasta -Parent
    $criouRaiz = -not (Test-Path -LiteralPath $raiz); $criouPasta = -not (Test-Path -LiteralPath $Pasta)
    [void](Initialize-WOPastaProtegida -Caminho $raiz)
    [void](Initialize-WOPastaProtegida -Caminho $Pasta)
    $dest = Join-Path $Pasta (Split-Path $Origem -Leaf)
    Copy-Item -LiteralPath $Origem -Destination $dest -Force -ErrorAction Stop
    $h = (Get-FileHash -LiteralPath $dest -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
    $copia = [pscustomobject]@{ Arquivo = $dest; CriouPasta = $criouPasta; CriouRaiz = $criouRaiz; Sha256 = $h }
    if ($Sha256 -and $h -ne $Sha256.ToLowerInvariant()) {
        Remove-WOVerificado -Copia $copia
        throw ("SHA-256 da cópia protegida NÃO confere ({0}): nada foi executado" -f $h)
    }
    return $copia
}

function Remove-WOVerificado {
    param([Parameter(Mandatory)]$Copia)
    if (Test-Path -LiteralPath $Copia.Arquivo) { Remove-Item -LiteralPath $Copia.Arquivo -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $Copia.Arquivo) { Write-WOAviso "a cópia temporária $($Copia.Arquivo) não foi apagada (pasta protegida: sem risco; apagar à mão)" }
    $pasta = Split-Path $Copia.Arquivo -Parent; $raiz = Split-Path $pasta -Parent
    if ($Copia.CriouPasta -and (Test-Path -LiteralPath $pasta) -and -not @(Get-ChildItem -LiteralPath $pasta -Force).Count) { Remove-Item -LiteralPath $pasta -Force -ErrorAction SilentlyContinue }
    if ($Copia.CriouRaiz -and (Test-Path -LiteralPath $raiz) -and -not @(Get-ChildItem -LiteralPath $raiz -Force).Count) { Remove-Item -LiteralPath $raiz -Force -ErrorAction SilentlyContinue }
}

# ----------------------------------------------------------------------------
# Arquivos de configuração (backup write-once antes de editar)
# ----------------------------------------------------------------------------
function Backup-WOArquivo {
    param([Parameter(Mandatory)][string]$Origem)
    $chave = "arq|$Origem"
    if ($script:Ctx.Estado.Contains($chave)) { return $script:Ctx.Estado[$chave] }
    # Processo elevado: nada de seguir junção/link plantado no caminho (revisão de segurança de 08/10/2026)
    if (Test-WOTemReparse -Caminho $Origem) { throw "$Origem passa por junção/link: recusado para processo elevado" }
    $dir = Join-Path (Join-Path $script:Ctx.DirBaseline 'arquivos') $script:Ctx.Modulo
    $existia = Test-Path -LiteralPath $Origem
    $destino = $null
    if ($existia) {
        $destino = Join-Path $dir (($Origem -replace '[:\\/ ]', '_').TrimStart('_'))
    }
    $reg = [ordered]@{ Origem = $Origem; Existia = $existia; Backup = $destino }
    if ($script:Ctx.Apply) {
        if ($existia) {
            if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
            if (Test-Path -LiteralPath $Origem -PathType Container) {
                Copy-Item -LiteralPath $Origem -Destination $destino -Recurse -Force
            } else {
                Copy-Item -LiteralPath $Origem -Destination $destino -Force
            }
        }
        Save-WOEstado -Chave $chave -Valor $reg
    }
    return $reg
}

function Restore-WOArquivo {
    param([Parameter(Mandatory)]$Registro)
    $Registro = ConvertTo-WOHashtable $Registro
    $orig = $Registro.Origem
    if (Test-WOTemReparse -Caminho $orig) {
        Write-WOErro "$orig passa por junção/link: não restauro nem apago por processo elevado (revisão de segurança de 08/10/2026)"
        $script:Ctx.Contadores.Erros++; return
    }
    if ($Registro.Existia) {
        if (-not (Test-Path -LiteralPath $Registro.Backup)) { Write-WOErro "backup ausente: $($Registro.Backup)"; $script:Ctx.Contadores.Erros++; return }
        [void](Invoke-WOAcao -Descricao "restaurar $orig a partir do backup em _baseline" -Acao {
            if (Test-Path -LiteralPath $Registro.Backup -PathType Container) {
                if (Test-Path -LiteralPath $orig) { Remove-Item -LiteralPath $orig -Recurse -Force }
                Copy-Item -LiteralPath $Registro.Backup -Destination $orig -Recurse -Force
            } else {
                Copy-Item -LiteralPath $Registro.Backup -Destination $orig -Force
            }
        })
    } else {
        if (Test-Path -LiteralPath $orig) {
            [void](Invoke-WOAcao -Descricao "remover $orig (criado pelo módulo; não existia antes)" -Acao { Remove-Item -LiteralPath $orig -Recurse -Force })
        } else { Write-WOJa "$orig já ausente (original)"; $script:Ctx.Contadores.JaNoAlvo++ }
    }
}

# ----------------------------------------------------------------------------
# Rollback genérico: lê o estado ORIGINAL gravado pelo módulo e restaura tudo
# em ordem reversa (o último item alterado volta primeiro). Itens com prefixo
# próprio do módulo (ex.: plano de energia, pacote Appx) são devolvidos ao RB.
# ----------------------------------------------------------------------------
function Restore-WOEstadoCompleto {
    # -Ignorar: padrões (curinga) de chaves do estado que o RB NÃO devolve de propósito — ex.: um "original" que
    # hoje seria proibido pelo CLAUDE.md (o Defender sem tempo real, seção 9.3). O item é só avisado, não conta erro.
    param([Parameter(Mandatory)][string]$Modulo, [switch]$Arquivar, [string[]]$Ignorar = @())
    $estado = Read-WOEstado -Modulo $Modulo
    if ($null -eq $estado -or $estado.Count -eq 0) {
        Write-WOAviso "Nenhum estado gravado para $Modulo em _baseline\estado — nada a reverter (o módulo nunca rodou com -Apply?)."
        return @()
    }
    $chaves = @($estado.Keys); [array]::Reverse($chaves)
    $outros = @(); $criadas = @()
    $errosAntes = $script:Ctx.Contadores.Erros
    foreach ($ch in $chaves) {
        $item = $estado[$ch]
        $pular = $false
        foreach ($padrao in $Ignorar) { if ($ch -like $padrao) { $pular = $true; break } }
        if ($pular) { Write-WOAviso "não devolvido de propósito (decisão travada do CLAUDE.md): $ch"; continue }
        if     ($ch -like 'reg|*')    { Restore-WOReg -Registro $item }
        elseif ($ch -like 'svc|*')    { Restore-WOServico -Registro $item }
        elseif ($ch -like 'task|*')   { Restore-WOTarefa -Registro $item }
        elseif ($ch -like 'arq|*')    { Restore-WOArquivo -Registro $item }
        elseif ($ch -like 'regkey|*') { $criadas += $item.Caminho }
        else   { $outros += [pscustomobject]@{ Chave = $ch; Valor = $item } }
    }
    foreach ($c in ($criadas | Sort-Object { $_.Length } -Descending)) {
        $s = Split-WORegCaminho $c
        $k = $s.Raiz.OpenSubKey($s.Sub, $false)
        if ($null -eq $k) { continue }
        $k.Close()
        if (Test-WORegArvoreVazia -Raiz $s.Raiz -Sub $s.Sub) {
            [void](Invoke-WOAcao -Descricao "remover chave criada pelo módulo (vazia): $c" -Acao { $s.Raiz.DeleteSubKeyTree($s.Sub, $false) })
        } else { Write-WOAviso "chave $c foi criada pelo módulo mas hoje tem conteúdo de terceiros — mantida" }
    }
    if ($Arquivar -and $script:Ctx.Apply -and $script:Ctx.Contadores.Erros -eq $errosAntes -and $outros.Count -eq 0) {
        Move-WOEstadoRevertido -Modulo $Modulo
    }
    return $outros
}

# Depois de um rollback completo e sem erro, o estado vira histórico: assim o
# próximo -Apply do módulo captura um "original" novo em vez de um velho.
function Move-WOEstadoRevertido {
    param([Parameter(Mandatory)][string]$Modulo)
    $p = Get-WOCaminhoEstado -Modulo $Modulo
    if (Test-Path -LiteralPath $p) {
        $novo = "{0}.revertido_{1}" -f $p, (Get-Date -Format 'yyyyMMdd_HHmmss')
        Move-Item -LiteralPath $p -Destination $novo -Force
        Write-WOOk ("estado de {0} arquivado: {1}" -f $Modulo, (Split-Path $novo -Leaf))
    }
}

# ----------------------------------------------------------------------------
# Decisões adiadas (seção 14.2) — log único, sem duplicar entradas
# ----------------------------------------------------------------------------
function Write-WOAdiado {
    param([Parameter(Mandatory)][string]$Oque, [Parameter(Mandatory)][string]$PorQue, [Parameter(Mandatory)][string]$ComoManual)
    $script:Ctx.Contadores.Adiadas++
    Write-Host "[ADIADO] $Oque" -ForegroundColor DarkYellow
    Write-WOInfo "motivo: $PorQue"
    if (-not $script:Ctx.Apply) { return }
    $log = Join-Path $script:Ctx.DirLogs 'decisoes_adiadas.log'
    $assinatura = "[{0}] {1}" -f $script:Ctx.Modulo, $Oque
    if (Test-Path -LiteralPath $log) {
        if ((Get-Content -LiteralPath $log -Encoding UTF8) -contains "ITEM   : $assinatura") { return }
    }
    $bloco = @(
        ('=' * 78),
        ("DATA   : {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')),
        "ITEM   : $assinatura",
        "POR QUÊ: $PorQue",
        "MANUAL : $ComoManual",
        ''
    )
    $enc = New-Object Text.UTF8Encoding($true)
    [IO.File]::AppendAllText($log, (($bloco -join "`r`n") + "`r`n"), $enc)
}

# ----------------------------------------------------------------------------
# Energia — índice AC/DC independente do idioma (os 2 últimos hex da saída)
# ----------------------------------------------------------------------------
function Get-WOPowerIndice {
    param([Parameter(Mandatory)][string]$Esquema, [Parameter(Mandatory)][string]$Sub, [Parameter(Mandatory)][string]$Config)
    # /qh inclui configurações OCULTAS (ex.: CPMINCORES, USB 3 LPM) — /q não as mostra
    $out = (& "$env:SystemRoot\System32\powercfg.exe" /qh $Esquema $Sub $Config 2>&1) | Out-String
    $m = [regex]::Matches($out, '0x[0-9a-fA-F]{8}')
    if ($m.Count -lt 2) { return $null }
    return [pscustomobject]@{ AC = [Convert]::ToInt32($m[$m.Count - 2].Value, 16); DC = [Convert]::ToInt32($m[$m.Count - 1].Value, 16) }
}

# ----------------------------------------------------------------------------
# bcdedit — guarda da seção 5.10 / 10.5
# ----------------------------------------------------------------------------
function Invoke-WOBcdedit {
    param([Parameter(Mandatory)][string[]]$Argumentos, [string]$Descricao = '')
    $linha = ($Argumentos -join ' ').ToLowerInvariant()
    foreach ($proibido in 'useplatformclock','disabledynamictick','tscsyncpolicy','useplatformtick') {
        if ($linha -match $proibido) { Write-WOBloqueio "bcdedit $linha — '$proibido' é PROIBIDO (seções 5.10 e 10.5)"; return $false }
    }
    if ($linha -notmatch 'hypervisorlaunchtype') { Write-WOBloqueio "bcdedit $linha — só hypervisorlaunchtype é autorizado (seção 10.5)"; return $false }
    if (-not $Descricao) { $Descricao = "bcdedit $($Argumentos -join ' ')" }
    return (Invoke-WOAcao -Descricao $Descricao -Acao {
        [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\bcdedit.exe" -Argumentos $Argumentos)
    })
}

function Get-WOBcdValor {
    param([Parameter(Mandatory)][string]$Nome)
    $out = & "$env:SystemRoot\System32\bcdedit.exe" /enum '{current}' 2>&1
    foreach ($l in $out) { if ($l -match ("^\s*{0}\s+(\S+)" -f [regex]::Escape($Nome))) { return $Matches[1] } }
    return $null
}

# ----------------------------------------------------------------------------
# Appx — guarda da seção 4.1
# ----------------------------------------------------------------------------
function Test-WOAppxProtegido {
    param([Parameter(Mandatory)][string]$Nome)
    foreach ($p in $script:AppxProtegidos) { if ($Nome -like $p) { return $true } }
    return $false
}

Export-ModuleMember -Function *-WO*, Initialize-WinOpt, Complete-WinOpt, ConvertTo-WOHashtable
