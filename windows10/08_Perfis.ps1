<#
MÓDULO   : 08_Perfis
OBJETIVO : AUDITORIA somente-leitura do perfil de execução (CPU Sets, prioridade, ParkControl, NoDamage.bat).
RISCO    : NENHUM — não altera nada.
REVERSÃO : RB_08_Perfis.ps1 (não há o que reverter; existe para cumprir a regra 5.2)
IMPACTO  : Nenhum. Por quê: o escopo deste módulo (CPU Sets via Process Lasso, emulador High / OBS Above Normal,
           perfil do ParkControl por linha de comando e o lançador NoDamage.bat) é IDÊNTICO às partes B e C do
           módulo 11, que é posterior e roda antes na "Ordem revisada de execução". Se o 08 também escrevesse
           no prolasso.ini, a camada "afinidade e prioridade" teria dois donos e o rollback deixaria de ser
           auditável (seção 12). Então o 11 é o dono e o 08 confere:
             - _baseline\hardware.txt: só a Vega 7? (GPU dedicada muda a estratégia de encoder — avisa)
             - Process Lasso: nenhuma máscara RÍGIDA em obs64/pcsx2/rpcs3; prioridades; CPU Sets presentes
             - NoDamage.bat, perfis A/B do OBS, ISLC, ParkControl e emuladores nos caminhos esperados
TESTE    : Sessão real: log do OBS com "frames missed due to rendering lag" e "skipped frames due to
           encoding lag" em zero; frame time 1% low >= referência.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '08_Perfis' -Apply:$Apply

$alvos = @('obs64.exe', 'pcsx2-qt.exe', 'rpcs3.exe')
function Ok   { param($t) Write-WOOk $t; (Get-WOContexto).Contadores.JaNoAlvo++ }
function Falha { param($t) Write-WOErro $t; (Get-WOContexto).Contadores.Erros++ }

try {
    Write-WOEtapa 'Hardware (_baseline\hardware.txt)'
    $hw = Get-Content (Join-Path (Get-WORaiz) '_baseline\hardware.txt') -Raw
    $gpus = [regex]::Matches($hw, '(?m)^Name\s*:\s*(.+)$') | ForEach-Object { $_.Groups[1].Value.Trim() } | Where-Object { $_ -notmatch 'Ryzen' }
    Write-WOInfo ("CPU: {0}" -f ([regex]::Match($hw, 'AMD Ryzen[^\r\n]+').Value.Trim()))
    Write-WOInfo ("GPU(s): {0}" -f ($gpus -join ' | '))
    $dedicada = $gpus | Where-Object { $_ -notmatch 'AMD Radeon\(TM\) Graphics|Radeon Vega|Microsoft Basic' }
    if ($dedicada) { Write-WOAviso "GPU DEDICADA detectada ($($dedicada -join ', ')): a estratégia de encoder (seção 10.1) muda — REVISAR antes de usar os perfis." }
    else { Ok 'só a iGPU Vega 7 — estratégia da seção 10.1 vale (x264 x AMF decidido por medição)' }
    $dimms = ([regex]::Matches($hw, 'DIMM_\w+')).Count
    if ($dimms -ge 2) { Ok "memória em $dimms slots (dual-channel)" } else { Write-WOAviso 'memória em 1 slot: single-channel — resolver antes de tudo (seção 1.3)' }

    Write-WOEtapa 'Process Lasso (dono da camada; regras gravadas pelo módulo 11)'
    $ini = 'C:\ProgramData\ProcessLasso\config\prolasso.ini'
    $l = ([IO.File]::ReadAllText($ini, [Text.Encoding]::Unicode)) -split "`r`n"
    function Get-Lista { param($k) $x = $l | Where-Object { $_.StartsWith("$k=") } | Select-Object -First 1; if (-not $x) { return @() } $v = $x.Substring($x.IndexOf('=') + 1); if ($v -eq '') { return @() } $v -split ',' }
    $aff = @(Get-Lista 'DefaultAffinitiesEx'); $pri = @(Get-Lista 'DefaultPriorities'); $cpu = @(Get-Lista 'CPUSets')
    $rigidas = for ($i = 0; $i -lt $aff.Count; $i += 3) { if ($alvos -contains $aff[$i].ToLowerInvariant()) { "$($aff[$i])=$($aff[$i+2])" } }
    if ($rigidas) { Falha "máscara RÍGIDA presente (proibida pela seção 10.2): $($rigidas -join ', ') — rode 11_Perfis.ps1 -Apply" } else { Ok 'nenhuma máscara rígida em obs64/pcsx2/rpcs3' }
    $mp = @{}; for ($i = 0; $i -lt $pri.Count; $i += 2) { $mp[$pri[$i].ToLowerInvariant()] = $pri[$i + 1] }
    foreach ($par in @(@('rpcs3.exe', 'high'), @('pcsx2-qt.exe', 'high'), @('obs64.exe', 'above normal'))) {
        if ($mp[$par[0]] -eq $par[1]) { Ok "$($par[0]) = $($par[1])" } else { Falha "$($par[0]) = '$($mp[$par[0]])' (esperado '$($par[1])')" }
    }
    $mc = @{}; for ($i = 0; $i -lt $cpu.Count; $i += 2) { $mc[$cpu[$i].ToLowerInvariant()] = $cpu[$i + 1] }
    foreach ($p in 'obs64.exe', 'pcsx2-qt.exe') { if ($mc[$p]) { Ok "CPU Set (afinidade suave) de $p = $($mc[$p])" } else { Write-WOAviso "$p sem CPU Set" } }
    if ($mc['rpcs3.exe']) { Write-WOAviso "rpcs3.exe tem CPU Set ($($mc['rpcs3.exe'])) — o RPCS3 escala com os 12 threads" } else { Ok 'rpcs3.exe sem CPU Set (usa os 12 threads)' }
    $sm = $l | Where-Object { $_ -like 'SmartTrimIsEnabled=*' }
    if ($sm -eq 'SmartTrimIsEnabled=true') { Write-WOAviso 'SmartTrim do Process Lasso LIGADO — conflita com o ISLC (desligar pela GUI: 12_Ferramentas.md §9)' }

    Write-WOEtapa 'Lançador e perfis'
    $r = Get-WORaiz
    foreach ($c in @("$r\NoDamage.bat", "$env:APPDATA\obs-studio\basic\profiles\WinOpt_A_x264\basic.ini", "$env:APPDATA\obs-studio\basic\profiles\WinOpt_B_AMF\basic.ini",
                     'C:\Program Files\ParkControl\ParkControl.exe', 'C:\Program Files\ISLC v1.0.4.5\Intelligent standby list cleaner ISLC.exe',
                     'C:\Program Files\obs-studio\bin\64bit\obs64.exe', 'C:\Projetos\Criador De Apps Pedagógicos\ARENA\ARENA-unificado\emuladores\RPCS3\RPCS3\rpcs3.exe',
                     'C:\Projetos\Criador De Apps Pedagógicos\ARENA\ARENA-unificado\emuladores\PCSX2\PCSX2\pcsx2-qt.exe', 'D:\Gravacoes OBS')) {
        if (Test-Path -LiteralPath $c) { Ok "existe: $c" } else { Write-WOAviso "não encontrado: $c (emuladores ficam no SSD USB E: — conectado?)" }
    }
    Write-WOInfo 'Nenhuma alteração feita (módulo de auditoria).'
} catch {
    Falha $_.Exception.Message
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
