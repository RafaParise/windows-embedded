<#
MÓDULO   : Comparar-Baseline (ferramenta da auditoria — não é módulo de domínio)
OBJETIVO : Comparar o _baseline original com uma foto nova (00_Baseline.ps1 -Raiz <outra pasta>) e achar
           (1) mudanças ÓRFÃS: divergências sem módulo nem log que as explique;
           (2) itens REVERTIDOS: o módulo mudou, mas hoje o valor voltou ao original.
RISCO    : BAIXO — somente leitura (Registro, serviços, tarefas, Defender, fsutil, bcdedit só são consultados).
REVERSÃO : Não se aplica (não muda nada no sistema; por isso não tem par RB_).
IMPACTO  : Nenhum. Com -Apply grava comparacao.json e COMPARACAO.md em -Saida; o transcript vai para _logs\.
TESTE    : Comparar o _baseline com ele mesmo (-Depois _baseline): zero divergências.
USO      : powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\ferramentas\Comparar-Baseline.ps1 [-Apply]
               [-Antes <pasta _baseline>] [-Depois <pasta _baseline da foto nova>] [-Saida <pasta>]
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [string]$Antes = '',
    [string]$Depois = '',
    [string]$Saida = ''
)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
$Raiz = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $Raiz '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'Comparar-Baseline' -Apply:$Apply
if (-not $Antes)  { $Antes  = Join-Path $Raiz '_baseline' }
if (-not $Depois) { $Depois = Join-Path $Raiz '_auditoria\fase0\atual\_baseline' }
if (-not $Saida)  { $Saida  = Join-Path $Raiz '_auditoria\fase0\comparacao' }
$ErrorActionPreference = 'Continue'
Write-WOInfo ("antes : {0}" -f $Antes)
Write-WOInfo ("depois: {0}" -f $Depois)

# ----------------------------------------------------------------------------
# O que cada módulo mudou (estado original write-once em _baseline\estado)
# ----------------------------------------------------------------------------
$Itens = @()      # cada item de estado: modulo, tipo, id, original
foreach ($arq in Get-ChildItem (Join-Path $Antes 'estado') -Filter '*.json' -ErrorAction SilentlyContinue) {
    $j = [IO.File]::ReadAllText($arq.FullName) | ConvertFrom-Json
    foreach ($p in $j.PSObject.Properties) {
        $partes = $p.Name -split '\|', 2
        $Itens += [pscustomobject]@{ Modulo = $arq.BaseName; Tipo = $partes[0]; Id = $partes[1]; Original = $p.Value }
    }
}
$RegMod = @{}; $RegChaveMod = @{}; $SvcMod = @{}; $TarefaMod = @{}
foreach ($i in $Itens) {
    switch ($i.Tipo) {
        'reg'    { $RegMod[$i.Id.ToLowerInvariant()] = $i.Modulo }
        'regkey' { $RegChaveMod[$i.Id.ToLowerInvariant()] = $i.Modulo }
        'svc'    { $SvcMod[$i.Id.ToLowerInvariant()] = $i.Modulo }
        'task'   { $TarefaMod[($i.Id -replace '\|', '').ToLowerInvariant()] = $i.Modulo }
    }
}
$TarefaMod['\winoptimizador\defender - assinaturas via mmpc'] = '14_Defender'
$TarefaMod['\microsoft\windows\defrag\scheduleddefrag'] = '09_Disco'

# Linhas "[OK]" dos logs dos módulos: prova de que o módulo aplicou algo (para separar "revertido" de "nunca mudou")
$LinhasOk = @{}
foreach ($l in Get-ChildItem (Join-Path $Raiz '_logs') -Filter '*.log' -ErrorAction SilentlyContinue) {
    $mod = ($l.BaseName -replace '_\d{8}_\d{6}$', '')
    if (-not $LinhasOk.ContainsKey($mod)) { $LinhasOk[$mod] = New-Object System.Collections.Generic.List[string] }
    foreach ($linha in [IO.File]::ReadAllLines($l.FullName)) { if ($linha.StartsWith('[OK]')) { $LinhasOk[$mod].Add($linha) } }
}
# Casa a linha EXATA que a biblioteca escreve ao aplicar (Set-WOReg: "[OK] <caminho>\<nome>: de -> para";
# Set-WOServico: "[OK] serviço <nome>: de -> para"; Set-WOTarefa: "[OK] desabilitar tarefa <caminho><nome>" — "desabilitar" não tem "h").
# Casar por pedaço de nome ("Enabled", "Value") dava falso positivo.
function Test-Aplicou { param([string]$Modulo, [string]$Regex)
    if (-not $LinhasOk.ContainsKey($Modulo)) { return $false }
    foreach ($l in $LinhasOk[$Modulo]) { if ($l -match $Regex) { return $true } }
    return $false }
function Test-Restaurado { param([string]$Modulo, [string]$Rotulo)
    $rb = "RB_$Modulo"
    if (-not $LinhasOk.ContainsKey($rb)) { return $false }
    $r = '^\[OK\] restaurar (serviço )?' + [regex]::Escape($Rotulo) + '(\s|:|=|$)'
    foreach ($l in $LinhasOk[$rb]) { if ($l -match $r) { return $true } }
    return $false }

$Divergencias = New-Object System.Collections.Generic.List[object]
function Add-Div { param([string]$Area, [string]$Item, [string]$Antes_, [string]$Depois_, [string]$Classe, [string]$Explicacao)
    $Divergencias.Add([pscustomobject]@{ area = $Area; item = $Item; antes = $Antes_; depois = $Depois_; classe = $Classe; explicacao = $Explicacao }) }

# ----------------------------------------------------------------------------
# A) Serviços (servicos.csv)
# ----------------------------------------------------------------------------
Write-WOEtapa 'Serviços'
$sa = @{}; Import-Csv (Join-Path $Antes 'servicos.csv') | ForEach-Object { $sa[$_.Name] = $_ }
$sd = @{}; Import-Csv (Join-Path $Depois 'servicos.csv') | ForEach-Object { $sd[$_.Name] = $_ }
foreach ($n in $sa.Keys) {
    if (-not $sd.ContainsKey($n)) { Add-Div 'serviço' $n $sa[$n].StartMode '(não existe mais)' 'órfã' 'serviço removido sem módulo'; continue }
    $a = $sa[$n]; $d = $sd[$n]
    if ($a.StartMode -ne $d.StartMode) {
        $m = $SvcMod[$n.ToLowerInvariant()]
        if ($m) { Add-Div 'serviço' $n $a.StartMode $d.StartMode 'explicada' ("módulo {0}" -f $m) }
        else { Add-Div 'serviço' $n $a.StartMode $d.StartMode 'órfã' 'tipo de início mudou sem módulo' }
    }
    if ($a.PathName -ne $d.PathName) { Add-Div 'serviço (binário)' $n $a.PathName $d.PathName 'atualização' 'caminho/versão do binário mudou (atualização de programa ou driver)' }
    if ($a.State -ne $d.State) { Add-Div 'serviço (estado)' $n $a.State $d.State 'volátil' 'estado em execução muda sozinho (gatilho, demanda, módulo 02 sem reinício)' }
}
foreach ($n in $sd.Keys) { if (-not $sa.ContainsKey($n)) { Add-Div 'serviço' $n '(não existia)' $sd[$n].StartMode 'órfã' ("serviço novo: {0}" -f $sd[$n].PathName) } }

# ----------------------------------------------------------------------------
# B) Tarefas habilitadas (tarefas.csv lista só as que NÃO estão desativadas)
# ----------------------------------------------------------------------------
Write-WOEtapa 'Tarefas agendadas'
$ta = @{}; Import-Csv (Join-Path $Antes 'tarefas.csv') | ForEach-Object { $ta[("{0}{1}" -f $_.TaskPath, $_.TaskName)] = $_ }
$td = @{}; Import-Csv (Join-Path $Depois 'tarefas.csv') | ForEach-Object { $td[("{0}{1}" -f $_.TaskPath, $_.TaskName)] = $_ }
foreach ($k in $ta.Keys) {
    if ($td.ContainsKey($k)) { continue }
    $existe = $null; try { $existe = Get-ScheduledTask -TaskPath ($k.Substring(0, $k.LastIndexOf('\') + 1)) -TaskName ($k.Substring($k.LastIndexOf('\') + 1)) -ErrorAction Stop } catch { }
    $agora = '(removida)'; if ($existe) { $agora = [string]$existe.State }
    $m = $TarefaMod[$k.ToLowerInvariant()]
    if ($m) { Add-Div 'tarefa' $k 'habilitada' $agora 'explicada' ("módulo {0}" -f $m) }
    else { Add-Div 'tarefa' $k 'habilitada' $agora 'órfã' 'desativada/removida sem módulo' }
}
foreach ($k in $td.Keys) {
    if ($ta.ContainsKey($k)) { continue }
    $m = $TarefaMod[$k.ToLowerInvariant()]
    if ($m) { Add-Div 'tarefa' $k '(desativada ou inexistente)' 'habilitada' 'explicada' ("módulo {0}" -f $m) }
    else { Add-Div 'tarefa' $k '(desativada ou inexistente)' 'habilitada' 'órfã' ("nova ou religada; ação: {0}" -f $td[$k].Acao) }
}

# ----------------------------------------------------------------------------
# C) Appx (usuário e provisionados), D) inicialização
# ----------------------------------------------------------------------------
Write-WOEtapa 'Appx e inicialização'
foreach ($par in @(@('appx_usuario.csv', 'Name', 'Version', 'Appx do usuário'), @('appx_provisionado.csv', 'DisplayName', 'Version', 'Appx provisionado'))) {
    $xa = @{}; Import-Csv (Join-Path $Antes $par[0]) | ForEach-Object { $xa[$_.($par[1])] = $_.($par[2]) }
    $xd = @{}; Import-Csv (Join-Path $Depois $par[0]) | ForEach-Object { $xd[$_.($par[1])] = $_.($par[2]) }
    $explicaAppx = @($Itens | Where-Object { $_.Tipo -eq 'appx_reg' } | ForEach-Object { $_.Id })
    foreach ($n in $xa.Keys) {
        if (-not $xd.ContainsKey($n)) { Add-Div $par[3] $n $xa[$n] '(removido)' 'órfã' 'pacote removido sem módulo' }
        elseif ($xa[$n] -ne $xd[$n]) { Add-Div $par[3] $n $xa[$n] $xd[$n] 'atualização' 'versão nova (Store/Windows Update de apps)' }
    }
    foreach ($n in $xd.Keys) {
        if ($xa.ContainsKey($n)) { continue }
        if ($explicaAppx -contains $n) { Add-Div $par[3] $n '(ausente)' $xd[$n] 'explicada' 'módulo 01_Appx (registrado a partir dos arquivos locais)' }
        else { Add-Div $par[3] $n '(ausente)' $xd[$n] 'órfã' 'pacote novo sem módulo' }
    }
}
$ia = @{}; Import-Csv (Join-Path $Antes 'startup.csv') | ForEach-Object { $ia[("{0}|{1}" -f $_.Name, $_.Location)] = $_.Command }
$id = @{}; Import-Csv (Join-Path $Depois 'startup.csv') | ForEach-Object { $id[("{0}|{1}" -f $_.Name, $_.Location)] = $_.Command }
foreach ($k in $ia.Keys) { if (-not $id.ContainsKey($k)) { $nm = ($k -split '\|')[0]; $modIni = @($LinhasOk.Keys | Where-Object { $_ -notlike 'RB_*' } | Where-Object { Test-Aplicou $_ ('^\[OK\] remover HK..:\\Software\\Microsoft\\Windows\\CurrentVersion\\Run\\' + [regex]::Escape($nm) + ' ') }) | Select-Object -First 1; if ($modIni) { Add-Div 'inicialização' $k $ia[$k] '(saiu)' 'explicada' ("módulo {0} (linha [OK] no log)" -f $modIni) } else { Add-Div 'inicialização' $k $ia[$k] '(saiu)' 'órfã' 'item de inicialização removido sem módulo' } } elseif ($ia[$k] -ne $id[$k]) { Add-Div 'inicialização' $k $ia[$k] $id[$k] 'órfã' 'comando mudou' } }
foreach ($k in $id.Keys) { if (-not $ia.ContainsKey($k)) { Add-Div 'inicialização' $k '(não existia)' $id[$k] 'órfã' 'item de inicialização novo sem módulo' } }

# ----------------------------------------------------------------------------
# E) Textos: energia, bcdedit, Defender (linha a linha)
# ----------------------------------------------------------------------------
Write-WOEtapa 'Energia, bcdedit e Defender (texto)'
foreach ($par in @(@('powercfg_planos.txt', 'energia', '04_Energia (plano WinOpt Ultimate) ou ParkControl (troca de plano em execução)'),
                   @('bcdedit.txt', 'bcdedit', '10_Grafico (hypervisorlaunchtype)'),
                   @('defender.txt', 'Defender', '14_Defender (tempo real, exclusões, MMPC)'))) {
    $la = @(Get-Content -LiteralPath (Join-Path $Antes $par[0]) -Encoding UTF8 | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $ld = @(Get-Content -LiteralPath (Join-Path $Depois $par[0]) -Encoding UTF8 | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $dif = Compare-Object -ReferenceObject $la -DifferenceObject $ld
    foreach ($x in $dif) {
        $lado = 'depois'; if ($x.SideIndicator -eq '<=') { $lado = 'antes' }
        Add-Div $par[1] $x.InputObject $(if ($lado -eq 'antes') { 'presente' } else { '' }) $(if ($lado -eq 'depois') { 'presente' } else { '' }) 'explicada?' $par[2]
    }
}

# ----------------------------------------------------------------------------
# F) Registro: os 7 ramos exportados pelo 00_Baseline
# ----------------------------------------------------------------------------
function Read-Reg {
    param([string]$Arquivo)
    $mapa = @{}
    $txt = [IO.File]::ReadAllText($Arquivo)          # reg export grava UTF-16 com BOM: o .NET detecta
    $chave = $null; $acum = ''
    foreach ($l in ($txt -split "`r?`n")) {
        if ($acum) { $l = $acum + $l.TrimStart(); $acum = '' }
        if (-not $l.StartsWith('[') -and $l.EndsWith('\')) { $acum = $l.Substring(0, $l.Length - 1); continue }
        if ($l.StartsWith('[') -and $l.EndsWith(']')) { $chave = $l.Substring(1, $l.Length - 2); if (-not $mapa.ContainsKey($chave)) { $mapa[$chave] = @{} }; continue }
        if (-not $chave -or -not $l) { continue }
        if ($l.StartsWith('@=')) { $mapa[$chave]['(padrão)'] = $l.Substring(2); continue }
        $m = [regex]::Match($l, '^"((?:[^"\\]|\\.)*)"=(.*)$')
        if ($m.Success) { $mapa[$chave][($m.Groups[1].Value -replace '\\(.)', '$1')] = $m.Groups[2].Value }
    }
    return $mapa
}
# Chaves e valores que mudam sozinhos (concessão de DHCP, histórico do Explorer, contadores)
$ChaveVolatil = '\\VSS\\Diag|Tcpip\\Parameters\\Health|DsmSvc\\State|\\Enum($|\\)|\\bam\\|\\dam\\|Parameters\\Interfaces\\|\\Dhcp\\|SharedAccess\\Epoch|\\W32Time\\|NlaSvc\\Parameters\\Internet|\\Performance$|\\iphlpsvc\\|\\WinSock2\\|DeviceAssociationService\\State|RecentDocs|UserAssist|FeatureUsage|ComDlg32|RunMRU|TypedPaths|WordWheelQuery|SessionInfo|StreamMRU|\\Streams|BagMRU|\\Bags|CIDSave|CIDOpen|LastVisited|OpenSave|MountPoints2|Discardable|StartPage2|Taskband|TWinUI|SearchPlatform|AutoComplete|MenuOrder|\\Modules\\|StuckRects|VirtualDesktops|Wallpapers|\\CLSID\\|OpenWithList|OpenWithProgids|\\Ribbon|\\Search\\|\\CabinetState|\\Package Installation|\\NetworkList\\|\\ApplicationFrame|\\SyncRootManager|\\Feeds'
# (HideDesktopIcons, StartupApproved, Shell Folders e Accent NÃO entram: são configuração — o módulo 15 e o usuário mexem nelas)
$ValorVolatil = '^(Lease|LeaseObtainedTime|LeaseTerminatesTime|T1|T2|Dhcp\w*|IsServerNapAware|AddressType|Epoch|\w*Timestamp\w*|LastUpdate\w*|\w*LastWrite\w*|\w*Time|\w*Count|Count|\w*Counter|MRUList\w*|Health|SessionNumber)$'
function ConvertTo-Ps { param([string]$Chave) return ($Chave -replace '^HKEY_LOCAL_MACHINE', 'HKLM:' -replace '^HKEY_CURRENT_USER', 'HKCU:') }
$volateis = 0
foreach ($ramo in Get-ChildItem (Join-Path $Antes 'registro') -Filter '*.reg' -ErrorAction SilentlyContinue) {
    $arqD = Join-Path (Join-Path $Depois 'registro') $ramo.Name
    if (-not (Test-Path -LiteralPath $arqD)) { Add-Div 'registro' $ramo.Name 'exportado' '(falta na foto nova)' 'órfã' 'ramo não exportado na foto nova'; continue }
    Write-WOInfo ("ramo {0} ..." -f $ramo.BaseName)
    $ma = Read-Reg $ramo.FullName; $md = Read-Reg $arqD
    $chaves = New-Object System.Collections.Generic.HashSet[string]
    foreach ($k in $ma.Keys) { [void]$chaves.Add($k) }; foreach ($k in $md.Keys) { [void]$chaves.Add($k) }
    foreach ($k in $chaves) {
        $kp = ConvertTo-Ps $k
        $volK = [bool]($k -match $ChaveVolatil)
        if (-not $ma.ContainsKey($k) -or -not $md.ContainsKey($k)) {
            $lado = 'chave nova'; if (-not $md.ContainsKey($k)) { $lado = 'chave removida' }
            if ($volK) { $volateis++; continue }
            $m = $RegChaveMod[$kp.ToLowerInvariant()]
            if (-not $m) { $m = ($RegMod.Keys | Where-Object { $_.StartsWith($kp.ToLowerInvariant() + '|') } | Select-Object -First 1 | ForEach-Object { $RegMod[$_] }) }
            if ($m) { Add-Div ("registro ({0})" -f $ramo.BaseName) $kp '' $lado 'explicada' ("módulo {0}" -f $m) }
            else { Add-Div ("registro ({0})" -f $ramo.BaseName) $kp '' $lado 'órfã' 'chave inteira sem módulo' }
            continue
        }
        $va = $ma[$k]; $vd = $md[$k]
        $nomes = New-Object System.Collections.Generic.HashSet[string]
        foreach ($n in $va.Keys) { [void]$nomes.Add($n) }; foreach ($n in $vd.Keys) { [void]$nomes.Add($n) }
        foreach ($n in $nomes) {
            $a = $va[$n]; $d = $vd[$n]
            if ($a -eq $d) { continue }
            if ($volK -or $n -match $ValorVolatil) { $volateis++; continue }
            $m = $RegMod[("{0}|{1}" -f $kp, $n).ToLowerInvariant()]
            if (-not $m -and $kp -match '\\Services\\([^\\]+)$' -and $n -in 'Start','DelayedAutostart') { $m = $SvcMod[$Matches[1].ToLowerInvariant()] }
            if (-not $m -and $kp -match 'FirewallRules$' -and "$d" -match 'PFN=([^|_]+)') { $pfn = $Matches[1]; if (@($Itens | Where-Object { $_.Tipo -eq 'appx_reg' -and $_.Id -eq $pfn }).Count) { $m = '01_Appx (regras que o Windows cria ao registrar o pacote)' } }
            if ($m) { Add-Div ("registro ({0})" -f $ramo.BaseName) ("{0}\{1}" -f $kp, $n) ([string]$a) ([string]$d) 'explicada' ("módulo {0}" -f $m) }
            else { Add-Div ("registro ({0})" -f $ramo.BaseName) ("{0}\{1}" -f $kp, $n) ([string]$a) ([string]$d) 'órfã' 'valor mudou sem módulo' }
        }
    }
}
Write-WOInfo ("diferenças voláteis ignoradas (DHCP, histórico do Explorer, contadores): {0}" -f $volateis)

# ----------------------------------------------------------------------------
# G) REVERTIDOS: cada item que um módulo mudou, comparado ao valor ORIGINAL de hoje
# ----------------------------------------------------------------------------
Write-WOEtapa 'Itens mudados pelos módulos: continuam mudados?'
$Revisao = New-Object System.Collections.Generic.List[object]
function Add-Rev { param($I, [string]$Original, [string]$Atual, [bool]$IgualOriginal, [string]$Nota = '', $Aplicou = $null, [bool]$Restaurado = $false)
    # Igual ao original + o log prova que o módulo aplicou  -> REVERTIDO (pelo Windows, por outra ferramenta ou pelo RB_)
    # Igual ao original + nenhum [OK] no log                -> já estava no alvo (o módulo só registrou o original)
    $sit = 'mantido (diferente do original)'
    if ($IgualOriginal) {
        if ($Restaurado) { $sit = 'restaurado pelo RB_' }
        elseif ($Aplicou -eq $true) { $sit = 'REVERTIDO' }
        elseif ($Aplicou -eq $false) { $sit = 'já estava no alvo' }
        else { $sit = 'igual ao original (sem prova no log)' }
    }
    $Revisao.Add([pscustomobject]@{ modulo = $I.Modulo; tipo = $I.Tipo; item = $I.Id; original = $Original; atual = $Atual; situacao = $sit; nota = $Nota }) }
$mp = Get-MpPreference -ErrorAction SilentlyContinue
foreach ($i in $Itens) {
    $o = $i.Original
    switch ($i.Tipo) {
        'reg' {
            $p = $i.Id.Substring(0, $i.Id.LastIndexOf('|')); $n = $i.Id.Substring($i.Id.LastIndexOf('|') + 1)
            $atual = Get-WOReg -Caminho $p -Nome $n
            $origTxt = '(ausente)'; if ($o.Existe) { $origTxt = [string]$o.Valor }
            $atuTxt = '(ausente)'; if ($atual.Existe) { $atuTxt = [string]$atual.Valor }
            $igual = ($origTxt -eq $atuTxt)
            $rot = "{0}\{1}" -f $p, $n
            Add-Rev $i $origTxt $atuTxt $igual '' (Test-Aplicou $i.Modulo ('^\[OK\] ' + [regex]::Escape($rot) + ':')) (Test-Restaurado $i.Modulo $rot)
        }
        'svc' {
            $s = Get-Service -Name $i.Id -ErrorAction SilentlyContinue
            $atu = '(não existe)'
            if ($s) { $atu = [string]$s.StartType; $del = (Get-ItemProperty -LiteralPath ("HKLM:\SYSTEM\CurrentControlSet\Services\{0}" -f $i.Id) -ErrorAction SilentlyContinue).DelayedAutostart; if ($atu -eq 'Automatic' -and $del -eq 1) { $atu = 'AutomaticDelayed' } }
            $igual = ($atu -eq [string]$o.Inicio)
            Add-Rev $i ([string]$o.Inicio) $atu $igual '' (Test-Aplicou $i.Modulo ('^\[OK\] serviço ' + [regex]::Escape($i.Id) + ':')) (Test-Restaurado $i.Modulo $i.Id)
        }
        'task' {
            $t = Get-ScheduledTask -TaskPath $o.Caminho -TaskName $o.Nome -ErrorAction SilentlyContinue
            $hab = $null; if ($t) { $hab = ($t.State -ne 'Disabled') }
            $igual = ($hab -eq [bool]$o.Habilitada)
            $rot = "{0}{1}" -f $o.Caminho, $o.Nome
            Add-Rev $i ("habilitada={0}" -f $o.Habilitada) ("habilitada={0} ({1})" -f $hab, $(if ($t) { $t.State } else { 'não existe' })) $igual '' (Test-Aplicou $i.Modulo ('^\[OK\] (desabilitar|habilitar) tarefa ' + [regex]::Escape($rot) + '(\s|\||$)')) (Test-Restaurado $i.Modulo $rot)
        }
        'idx' {
            $v = Get-CimInstance Win32_Volume -Filter ("DriveLetter='{0}'" -f $o.Letra) -ErrorAction SilentlyContinue
            $atu = $null; if ($v) { $atu = [bool]$v.IndexingEnabled }
            Add-Rev $i ("indexação={0}" -f $o.IndexingEnabled) ("indexação={0}" -f $atu) ($atu -eq [bool]$o.IndexingEnabled)
        }
        'defrag' {
            $t = Get-ScheduledTask -TaskPath '\Microsoft\Windows\Defrag\' -TaskName 'ScheduledDefrag' -ErrorAction SilentlyContinue
            $hab = $null; $arg = ''; if ($t) { $hab = ($t.State -ne 'Disabled'); $arg = $t.Actions[0].Arguments }
            Add-Rev $i ("habilitada={0}; {1}" -f $o.Habilitada, $o.Arguments) ("habilitada={0}; {1}" -f $hab, $arg) (($hab -eq [bool]$o.Habilitada) -and ($arg -eq $o.Arguments))
        }
        'vss' {
            $sh = Get-CimInstance Win32_ShadowStorage -ErrorAction SilentlyContinue | Where-Object { $_.Volume -match '5b6f393c' } | Select-Object -First 1
            $atu = ''; if ($sh) { $atu = [string]$sh.MaxSpace }
            Add-Rev $i ([string]$o.MaxSpaceBytes) $atu ($atu -eq [string]$o.MaxSpaceBytes)
        }
        'bcd' {
            $atu = (Get-WOBcdValor -Nome $i.Id)
            Add-Rev $i ([string]$o.Valor) ([string]$atu) ([string]$atu -eq [string]$o.Valor) 'o 10 registra o valor original mesmo quando já estava no alvo: conferir o log antes de chamar de revertido'
        }
        'ntfs' {
            $linha = (& fsutil.exe behavior query disablelastaccess 2>&1 | Select-Object -First 1) -join ''
            $atu = ([regex]::Match($linha, '=\s*(\d+)')).Groups[1].Value
            Add-Rev $i ([string]$o.Valor) $atu ($atu -eq [string]$o.Valor)
        }
        'mp_excl_path' { $tem = [bool]($mp -and @($mp.ExclusionPath) -contains $o.Caminho); Add-Rev $i ("existia={0}" -f $o.Existia) ("existe={0}" -f $tem) ($tem -eq [bool]$o.Existia) }
        'mp_excl_proc' { $tem = [bool]($mp -and @($mp.ExclusionProcess) -contains $i.Id); Add-Rev $i ("existia={0}" -f $o.Existia) ("existe={0}" -f $tem) ($tem -eq [bool]$o.Existia) }
        'regkey'       { $tem = [bool](Test-Path -LiteralPath $i.Id); Add-Rev $i 'chave ausente' ("existe={0}" -f $tem) (-not $tem) }
        'tarefa_criada'{ $tem = [bool](Get-ScheduledTask -TaskPath '\WinOptimizador\' -ErrorAction SilentlyContinue); Add-Rev $i 'não existia' ("existe={0}" -f $tem) (-not $tem) }
        'appx_reg'     { $tem = [bool](Get-AppxPackage -Name $i.Id -ErrorAction SilentlyContinue); Add-Rev $i 'não registrado' ("registrado={0}" -f $tem) (-not $tem) }
        'obsperfil'    { $tem = [bool](Test-Path -LiteralPath $o.Destino); Add-Rev $i ("existia={0}" -f $o.Existia) ("existe={0}" -f $tem) ($tem -eq [bool]$o.Existia) }
        'dir'          { $tem = [bool](Test-Path -LiteralPath $o.Caminho); Add-Rev $i ("existia={0}" -f $o.Existia) ("existe={0}" -f $tem) ($tem -eq [bool]$o.Existia) }
        'arq'          { $tem = [bool](Test-Path -LiteralPath $o.Origem); Add-Rev $i ("existia={0}" -f $o.Existia) ("existe={0}" -f $tem) $false 'arquivo gravado/alterado pelo módulo (conteúdo não comparado)' }
        default        { Add-Rev $i (($o | ConvertTo-Json -Compress -Depth 3)) 'não conferido automaticamente' $false 'tipo sem conferência automática' }
    }
}

# ----------------------------------------------------------------------------
# Resumo e gravação
# ----------------------------------------------------------------------------
Write-WOEtapa 'Resumo'
$porClasse = $Divergencias | Group-Object classe | ForEach-Object { "{0}={1}" -f $_.Name, $_.Count }
Write-WOInfo ("divergências: {0}" -f ($porClasse -join '  '))
$porSit = $Revisao | Group-Object situacao | ForEach-Object { "{0}={1}" -f $_.Name, $_.Count }
Write-WOInfo ("itens de módulo conferidos: {0} -> {1}" -f $Revisao.Count, ($porSit -join '  '))
$iguais = @($Revisao | Where-Object { $_.situacao -in 'REVERTIDO', 'restaurado pelo RB_', 'igual ao original (sem prova no log)' })
foreach ($r in $iguais) { Write-WOAviso ("{0} [{1}] {2}: original {3} = atual {4} {5}" -f $r.modulo, $r.situacao, $r.item, $r.original, $r.atual, $r.nota) }
foreach ($o in @($Divergencias | Where-Object { $_.classe -eq 'órfã' })) { Write-WOInfo ("ÓRFÃ  {0}: {1}  [{2} -> {3}]" -f $o.area, $o.item, $o.antes, $o.depois) }

if (Test-WOApply) {
    New-Item -ItemType Directory -Force -Path $Saida | Out-Null
    $utf8 = New-Object Text.UTF8Encoding($true)
    $obj = [ordered]@{ antes = $Antes; depois = $Depois; gerado_em = (Get-Date).ToString('s'); diferencas_volateis_ignoradas = $volateis
                       divergencias = $Divergencias.ToArray(); itens_de_modulo = $Revisao.ToArray() }   # .ToArray(): no 5.1, @(List[T]) dentro de [ordered]@{} lança "Os tipos de argumento não correspondem"
    # Gravar JSON vazio em silêncio já aconteceu: se a conversão falhar, o erro tem de aparecer.
    try {
        $json = ConvertTo-Json -InputObject $obj -Depth 6 -ErrorAction Stop
        if ([string]::IsNullOrWhiteSpace($json)) { throw 'ConvertTo-Json devolveu texto vazio' }
        [IO.File]::WriteAllText((Join-Path $Saida 'comparacao.json'), $json, $utf8)
    } catch {
        Write-WOErro ("comparacao.json não gravado: {0}" -f $_.Exception.Message)
        (Get-WOContexto).Contadores.Erros++
    }
    $md = New-Object System.Text.StringBuilder
    [void]$md.AppendLine('# Comparação: _baseline original × foto nova')
    [void]$md.AppendLine('')
    [void]$md.AppendLine(("Antes: ``{0}`` · Depois: ``{1}`` · Gerado: {2} · Diferenças voláteis ignoradas: {3}" -f $Antes, $Depois, (Get-Date -Format 'dd/MM/yyyy HH:mm'), $volateis))
    [void]$md.AppendLine('')
    [void]$md.AppendLine('## Itens que os módulos mudaram: continuam mudados?')
    [void]$md.AppendLine('')
    [void]$md.AppendLine(("Conferidos: {0} — {1}" -f $Revisao.Count, ($porSit -join ' · ')))
    [void]$md.AppendLine('')
    [void]$md.AppendLine('"Já estava no alvo" = o módulo só registrou o original (não precisou mudar). **REVERTIDO** = o log prova que o módulo aplicou e hoje o valor voltou ao original.')
    [void]$md.AppendLine('')
    [void]$md.AppendLine('| Situação | Módulo | Item | Original | Atual | Nota |'); [void]$md.AppendLine('|---|---|---|---|---|---|')
    foreach ($r in $iguais) { [void]$md.AppendLine(("| **{0}** | {1} | ``{2}`` | {3} | {4} | {5} |" -f $r.situacao, $r.modulo, $r.item, $r.original, $r.atual, $r.nota)) }
    foreach ($cl in 'órfã', 'atualização', 'explicada', 'explicada?') {
        $lista = @($Divergencias | Where-Object { $_.classe -eq $cl })
        [void]$md.AppendLine(''); [void]$md.AppendLine(("## Divergências: {0} ({1})" -f $cl, $lista.Count)); [void]$md.AppendLine('')
        if (-not $lista.Count) { [void]$md.AppendLine('(nenhuma)'); continue }
        [void]$md.AppendLine('| Área | Item | Antes | Depois | Explicação |'); [void]$md.AppendLine('|---|---|---|---|---|')
        foreach ($x in $lista) { [void]$md.AppendLine(("| {0} | ``{1}`` | {2} | {3} | {4} |" -f $x.area, ($x.item -replace '\|', '\|'), ($x.antes -replace '\|', '\|'), ($x.depois -replace '\|', '\|'), $x.explicacao)) }
    }
    [IO.File]::WriteAllText((Join-Path $Saida 'COMPARACAO.md'), $md.ToString(), (New-Object Text.UTF8Encoding($false)))
    Write-WOOk ("comparação gravada em {0}" -f $Saida)
    (Get-WOContexto).Contadores.Aplicadas++
} else {
    Write-WOPlano ("gravaria comparacao.json e COMPARACAO.md em {0}" -f $Saida)
    (Get-WOContexto).Contadores.Planejadas++
}
exit (Complete-WinOpt)
