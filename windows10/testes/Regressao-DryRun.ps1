<#
MÓDULO   : Regressao-DryRun (teste da auditoria — não é módulo de domínio)
OBJETIVO : Rodar TODOS os módulos NN_ em DryRun (sem -Apply) e provar que o sistema continua no alvo:
           conta o que cada módulo "faria" hoje (deriva), bloqueios e erros, e lista toda chave de
           Registro que o projeto toca, com o valor-alvo, o valor atual e o padrão do Windows.
RISCO    : BAIXO — os módulos rodam SEM -Apply (só imprimem); este script só lê.
REVERSÃO : Não se aplica (não muda nada; por isso não tem par RB_).
IMPACTO  : Nenhum no sistema. Cada módulo grava o próprio transcript em _logs\ (regra 5.4); com -Apply
           este script grava regressao.json e REGISTRO-ATUAL.md em -Saida.
TESTE    : Esperado depois de tudo aplicado: planejadas=0, bloqueadas=0, erros=0 em todos os módulos.
USO      : powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\testes\Regressao-DryRun.ps1 [-Apply] [-Saida <pasta>]
#>
[CmdletBinding()]
param([switch]$Apply, [string]$Saida = '')
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
$Raiz = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $Raiz '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'Regressao-DryRun' -Apply:$Apply
if (-not $Saida) { $Saida = Join-Path $Raiz '_auditoria\fase0\regressao' }
$ErrorActionPreference = 'Continue'
$ps51 = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

# Argumentos que deixam cada módulo no modo "só conferir tudo" (ver o cabeçalho de cada um)
$ArgsExtra = @{ '07_Integridade' = @('-SomenteVerificar'); '09_Disco' = @('-SemPerguntar') }
$modulos = Get-ChildItem -LiteralPath $Raiz -Filter '??_*.ps1' | Where-Object { $_.BaseName -match '^\d\d_' -and $_.BaseName -ne '00_Baseline' } | Sort-Object Name

$Resumo = New-Object System.Collections.Generic.List[object]
$ItensReg = @{}     # "caminho|nome" -> item
$Deriva = New-Object System.Collections.Generic.List[object]
foreach ($m in $modulos) {
    $extra = @(); if ($ArgsExtra.ContainsKey($m.BaseName)) { $extra = $ArgsExtra[$m.BaseName] }
    Write-WOEtapa ("{0} {1}" -f $m.BaseName, ($extra -join ' '))
    $t0 = Get-Date
    $saidaMod = & $ps51 -NoProfile -ExecutionPolicy RemoteSigned -File $m.FullName @extra 2>&1 | ForEach-Object { "$_" }
    $codigo = $LASTEXITCODE
    $dur = ((Get-Date) - $t0).TotalSeconds
    # O caminho do transcript sai no cabeçalho do módulo (" log : ...")
    $log = ($saidaMod | Where-Object { $_ -match '^\s*log\s*:\s*(.+\.log)\s*$' } | Select-Object -First 1) -replace '^\s*log\s*:\s*', ''
    $linhas = @()
    if ($log -and (Test-Path -LiteralPath $log.Trim())) { $linhas = [IO.File]::ReadAllLines($log.Trim()) } else { $linhas = $saidaMod }
    $res = ($linhas | Where-Object { $_ -match 'RESUMO .+: aplicadas=' } | Select-Object -Last 1)
    $n = @{ aplicadas = $null; planejadas = $null; ja_no_alvo = $null; adiadas = $null; bloqueadas = $null; erros = $null }
    if ($res -match 'aplicadas=(\d+) planejadas=(\d+) já_no_alvo=(\d+) adiadas=(\d+) bloqueadas=(\d+) erros=(\d+)') {
        $n.aplicadas = [int]$Matches[1]; $n.planejadas = [int]$Matches[2]; $n.ja_no_alvo = [int]$Matches[3]
        $n.adiadas = [int]$Matches[4]; $n.bloqueadas = [int]$Matches[5]; $n.erros = [int]$Matches[6]
    }
    $planos = @($linhas | Where-Object { $_.StartsWith('[DRYRUN] faria:') } | ForEach-Object { $_.Substring(16).Trim() })
    $bloq = @($linhas | Where-Object { $_.StartsWith('[BLOQUEADO]') })
    $erros = @($linhas | Where-Object { $_.StartsWith('[X]') })
    foreach ($p in $planos) { $Deriva.Add([pscustomobject]@{ modulo = $m.BaseName; faria = $p }) }
    # Itens de Registro: "[=]  já no alvo: HK..:\caminho\nome = valor" e "[DRYRUN] faria: HK..:\caminho\nome: de -> para (Tipo)"
    foreach ($l in $linhas) {
        $c = $null; $nm = $null; $alvo = $null; $sit = $null
        if ($l -match '^\[=\]\s+já no alvo: (HK(?:LM|CU|U|CR):\\.+)\\([^\\]*?) = (.*)$') { $c = $Matches[1]; $nm = $Matches[2]; $alvo = $Matches[3]; $sit = 'no alvo' }
        elseif ($l -match '^\[=\]\s+já no alvo: (HK(?:LM|CU|U|CR):\\.+)\\([^\\]*?) ausente$') { $c = $Matches[1]; $nm = $Matches[2]; $alvo = '(ausente)'; $sit = 'no alvo' }
        elseif ($l -match '^\[DRYRUN\] faria: (HK(?:LM|CU|U|CR):\\.+)\\([^\\:]*): (.*?) -> (.*?) \((DWord|QWord|String|ExpandString|MultiString|Binary)\)') { $c = $Matches[1]; $nm = $Matches[2]; $alvo = $Matches[4]; $sit = 'DERIVA' }
        elseif ($l -match '^\[DRYRUN\] faria: remover (HK(?:LM|CU|U|CR):\\.+)\\([^\\]*) \(era') { $c = $Matches[1]; $nm = $Matches[2]; $alvo = '(ausente)'; $sit = 'DERIVA' }
        if (-not $c) { continue }
        $k = ("{0}|{1}" -f $c, $nm).ToLowerInvariant()
        if (-not $ItensReg.ContainsKey($k)) { $ItensReg[$k] = [pscustomobject]@{ caminho = $c; nome = $nm; alvo = $alvo; modulos = @(); situacao = $sit } }
        if ($ItensReg[$k].modulos -notcontains $m.BaseName) { $ItensReg[$k].modulos += $m.BaseName }
        if ($sit -eq 'DERIVA') { $ItensReg[$k].situacao = 'DERIVA'; $ItensReg[$k].alvo = $alvo }
    }
    $Resumo.Add([pscustomobject]@{ modulo = $m.BaseName; argumentos = ($extra -join ' '); codigo_saida = $codigo; segundos = [math]::Round($dur, 1)
                                   aplicadas = $n.aplicadas; planejadas = $n.planejadas; ja_no_alvo = $n.ja_no_alvo; adiadas = $n.adiadas
                                   bloqueadas = $n.bloqueadas; erros = $n.erros; log = $log; bloqueios = $bloq; linhas_erro = $erros })
    $cor = 'OK'; if ($n.planejadas -or $n.bloqueadas -or $n.erros -or $n.aplicadas) { $cor = 'ATENÇÃO' }
    Write-WOInfo ("{0}: planejadas={1} já_no_alvo={2} bloqueadas={3} erros={4} código={5} ({6:N0} s) [{7}]" -f $m.BaseName, $n.planejadas, $n.ja_no_alvo, $n.bloqueadas, $n.erros, $codigo, $dur, $cor)
    foreach ($p in $planos) { Write-WOAviso ("   faria: {0}" -f $p) }
    foreach ($e in $erros + $bloq) { Write-WOErro ("   {0}" -f $e) }
}

# ----------------------------------------------------------------------------
# Valor atual e padrão do Windows de cada chave
# Padrão: perfil .DEFAULT (HKU\.DEFAULT) para valores de usuário; política ausente = "sem política".
# O resto fica "a confirmar" até a pesquisa (Fase 1) trazer a fonte — não se inventa padrão.
# ----------------------------------------------------------------------------
function Get-Padrao {
    param([string]$Caminho, [string]$Nome)
    if ($Caminho -match '\\Policies\\') { return 'ausente (sem política)' }
    if ($Caminho -like 'HKCU:\*') {
        $sub = $Caminho.Substring(6)
        try {
            $k = [Microsoft.Win32.Registry]::Users.OpenSubKey(".DEFAULT\$sub", $false)
            if ($k) { try { if ($k.GetValueNames() -contains $Nome) { return ('{0} (HKU\.DEFAULT)' -f ((@($k.GetValue($Nome)) -join ','))) } } finally { $k.Close() } }
        } catch { }
    }
    return 'a confirmar'
}
function Get-DonoCamada {
    param([string]$Caminho)
    switch -Regex ($Caminho) {
        'WindowsUpdate|DeliveryOptimization'                       { return 'Windows Update — módulo 05' }
        'Windows Defender'                                         { return 'Defender — módulo 14 (9.3)' }
        'DataCollection|AdvertisingInfo|CloudContent|ContentDeliveryManager|Windows Search|\\Search$|InputPersonalization|Siuf|Privacy|CapabilityAccessManager|LocationAndSensors|AppCompat|Error Reporting|HandwritingErrorReports|TabletPC|WindowsCopilot|WindowsAI|Dsh|FindMyDevice|BackgroundAccessApplications|AppPrivacy|UserProfileEngagement|PushNotifications|SettingSync|SQMClient|\\System$|Speech_OneCore|\\Edge' { return 'Privacidade — O&O ShutUp10 (nativo no módulo 13)' }
        'Control Panel|Themes|\\DWM|WindowMetrics|Explorer\\Advanced|Shell Icons|HideDesktopIcons|\\Classes\\CLSID' { return 'Aparência — módulo 15' }
        'Multimedia\\SystemProfile|PriorityControl'                { return 'Agendamento/MMCSS — módulo 03' }
        'GraphicsDrivers|\\Dwm$|GameConfigStore|GameDVR|DeviceGuard|\\Lsa$' { return 'Gráfico/latência — módulo 10' }
        'Session Manager\\kernel'                                  { return 'Timer — módulo 12 (medir ON×OFF)' }
        'Session Manager\\Power'                                   { return 'Energia — módulo 04' }
        'Policies\\System'                                         { return 'UAC — módulo 06 (9.2)' }
        default                                                    { return 'a confirmar' }
    }
}
$Linhas = foreach ($it in ($ItensReg.Values | Sort-Object caminho, nome)) {
    $atual = Get-WOReg -Caminho $it.caminho -Nome $it.nome
    $txt = '(ausente)'; if ($atual.Existe) { $txt = (@($atual.Valor) -join ',') }
    [pscustomobject]@{ chave = $it.caminho; nome = $it.nome; valor_atual = $txt; alvo = $it.alvo; padrao_windows = (Get-Padrao $it.caminho $it.nome)
                       dono_camada = (Get-DonoCamada $it.caminho); modulos = ($it.modulos -join ', '); situacao = $it.situacao }
}

Write-WOEtapa 'Resumo da regressão'
$tot = [ordered]@{ modulos = $Resumo.Count; planejadas = ($Resumo | Measure-Object planejadas -Sum).Sum; bloqueadas = ($Resumo | Measure-Object bloqueadas -Sum).Sum
                   erros = ($Resumo | Measure-Object erros -Sum).Sum; ja_no_alvo = ($Resumo | Measure-Object ja_no_alvo -Sum).Sum
                   chaves_de_registro = @($Linhas).Count; chaves_em_deriva = @($Linhas | Where-Object { $_.situacao -eq 'DERIVA' }).Count }
foreach ($k in $tot.Keys) { Write-WOInfo ("{0,-22} {1}" -f $k, $tot[$k]) }

if (Test-WOApply) {
    New-Item -ItemType Directory -Force -Path $Saida | Out-Null
    $obj = [ordered]@{ gerado_em = (Get-Date).ToString('s'); totais = $tot; modulos = $Resumo.ToArray(); deriva = $Deriva.ToArray(); registro = @($Linhas) }
    $json = ConvertTo-Json -InputObject $obj -Depth 6
    if ([string]::IsNullOrWhiteSpace($json)) { Write-WOErro 'regressao.json vazio'; (Get-WOContexto).Contadores.Erros++ }
    else { [IO.File]::WriteAllText((Join-Path $Saida 'regressao.json'), $json, (New-Object Text.UTF8Encoding($true))) }
    $md = New-Object System.Text.StringBuilder
    [void]$md.AppendLine('# Registro: toda chave que o projeto toca (valor atual)')
    [void]$md.AppendLine('')
    [void]$md.AppendLine(("Gerado por ``testes\Regressao-DryRun.ps1`` em {0}: lido dos transcripts dos módulos em DryRun + valor atual lido do Registro." -f (Get-Date -Format 'dd/MM/yyyy HH:mm')))
    [void]$md.AppendLine('"Padrão do Windows": política ausente = sem política; valor de usuário = perfil `HKU\.DEFAULT` quando existe; o resto fica "a confirmar" até ter fonte (regra 12).')
    [void]$md.AppendLine('')
    [void]$md.AppendLine('| Chave | Valor | Atual | Alvo do módulo | Padrão do Windows | Dono da camada | Módulo | Situação |')
    [void]$md.AppendLine('|---|---|---|---|---|---|---|---|')
    foreach ($l in $Linhas) { [void]$md.AppendLine(("| ``{0}`` | ``{1}`` | {2} | {3} | {4} | {5} | {6} | {7} |" -f $l.chave, $l.nome, ($l.valor_atual -replace '\|', '\|'), ($l.alvo -replace '\|', '\|'), $l.padrao_windows, $l.dono_camada, $l.modulos, $l.situacao)) }
    [IO.File]::WriteAllText((Join-Path $Saida 'REGISTRO-ATUAL.md'), $md.ToString(), (New-Object Text.UTF8Encoding($false)))
    Write-WOOk ("regressão gravada em {0}" -f $Saida)
    (Get-WOContexto).Contadores.Aplicadas++
} else {
    Write-WOPlano ("gravaria regressao.json e REGISTRO-ATUAL.md em {0}" -f $Saida)
    (Get-WOContexto).Contadores.Planejadas++
}
exit (Complete-WinOpt)
