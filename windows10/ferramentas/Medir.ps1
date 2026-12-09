<#
MÓDULO   : Medir (ferramenta da auditoria — não é módulo de domínio)
OBJETIVO : Medir o Windows em repouso pelo protocolo da auditoria (esperar 5 min, amostrar 10 min, 3 vezes;
           mediana e p95) e gravar JSON em _metricas\: boot, CPU/DPC/interrupções, memória, contagens,
           gravações no SSD, portas, conexões de saída, resolução do timer. Lê também a parte manual
           (log do OBS e CSV de frame time em _metricas\manual\).
RISCO    : BAIXO — somente leitura. Usa contadores BRUTOS do WMI (Win32_PerfRawData_*): os nomes são em
           inglês em qualquer idioma do Windows (os contadores do Get-Counter mudam de nome no pt-BR).
REVERSÃO : Não se aplica (não muda nada no sistema; por isso não tem par RB_).
IMPACTO  : Nenhum. Sem -Apply: mostra o plano e faz uma amostra de 10 s para validar os contadores.
           Com -Apply: roda o protocolo inteiro e grava medicao.json em -Saida.
TESTE    : Duas medições seguidas com a máquina parada: medianas próximas (a diferença é o "ruído").
USO      : powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\ferramentas\Medir.ps1 [-Apply]
               [-Saida <pasta>] [-EsperaMin 5] [-JanelaMin 10] [-Repeticoes 3] [-IntervaloS 5] [-LerManual]
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [string]$Saida = '',
    [double]$EsperaMin = 5,
    [double]$JanelaMin = 10,
    [int]$Repeticoes = 3,
    [int]$IntervaloS = 5,
    [switch]$LerManual
)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
$Raiz = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $Raiz '_lib\WinOpt.psm1') -Force -DisableNameChecking
# Somente leitura: pode rodar SEM elevação (é assim que a tarefa de logon roda — ver Tarefa-Medicao.ps1).
# Sem elevação, a contagem de tarefas mostra só as visíveis ao usuário e os eventos de boot podem faltar:
# esses dois itens são lidos depois, numa sessão elevada.
Initialize-WinOpt -Modulo 'Medir' -Apply:$Apply -PermitirSemAdmin
if (-not $Saida) { $Saida = Join-Path $Raiz ('_metricas\medicao_{0}' -f (Get-Date -Format 'yyyyMMdd_HHmmss')) }
# "{data}" no caminho vira a data/hora desta execução (a tarefa de logon roda várias vezes sem sobrescrever)
$Saida = $Saida.Replace('{data}', (Get-Date -Format 'yyyyMMdd_HHmmss'))
$ErrorActionPreference = 'Continue'

# ----------------------------------------------------------------------------
# Utilitários
# ----------------------------------------------------------------------------
function Get-Mediana { param([double[]]$V) if (-not $V -or $V.Count -eq 0) { return $null } $s = $V | Sort-Object; $n = $s.Count
    if ($n % 2) { return [math]::Round($s[[int][math]::Floor($n / 2)], 3) } return [math]::Round(($s[$n / 2 - 1] + $s[$n / 2]) / 2, 3) }
function Get-P95 { param([double[]]$V) if (-not $V -or $V.Count -eq 0) { return $null } $s = $V | Sort-Object
    return [math]::Round($s[[int][math]::Min($s.Count - 1, [math]::Ceiling(0.95 * $s.Count) - 1)], 3) }
function Get-Media { param([double[]]$V) if (-not $V -or $V.Count -eq 0) { return $null } return [math]::Round(($V | Measure-Object -Average).Average, 3) }

# Resolução do timer do sistema (ntdll). "Minima" do Windows = intervalo MAIS LONGO; "Maxima" = o mais fino.
if (-not ('WinOptTimer' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class WinOptTimer {
    [DllImport("ntdll.dll")] public static extern int NtQueryTimerResolution(out uint MaximumResolution, out uint MinimumResolution, out uint CurrentResolution);
}
'@
}
function Get-Timer {
    $grossa = [uint32]0; $fina = [uint32]0; $atual = [uint32]0
    [void][WinOptTimer]::NtQueryTimerResolution([ref]$grossa, [ref]$fina, [ref]$atual)
    # Valores em unidades de 100 ns
    return [ordered]@{ atual_ms = [math]::Round($atual / 10000.0, 4); mais_fina_ms = [math]::Round($fina / 10000.0, 4); mais_grossa_ms = [math]::Round($grossa / 10000.0, 4) }
}

# Árvore de processos do Claude Code (para separar o que é desta sessão de trabalho do "repouso" do Windows)
function Get-PidsClaude {
    $todos = @(Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId, Name)
    $alvo = New-Object System.Collections.Generic.HashSet[int]
    foreach ($p in $todos) { if ($p.Name -match '^claude(\.exe)?$') { [void]$alvo.Add([int]$p.ProcessId) } }
    $mudou = $true
    while ($mudou) { $mudou = $false; foreach ($p in $todos) { if ($alvo.Contains([int]$p.ParentProcessId) -and -not $alvo.Contains([int]$p.ProcessId)) { [void]$alvo.Add([int]$p.ProcessId); $mudou = $true } } }
    # Este próprio script também é "trabalho da auditoria"
    [void]$alvo.Add($PID)
    return $alvo
}

function Get-Amostra {
    # Uma leitura bruta de tudo que vira taxa (CPU, DPC, interrupção, trocas de contexto, disco)
    $cpu = @(Get-CimInstance Win32_PerfRawData_Counters_ProcessorInformation)
    $sis = Get-CimInstance Win32_PerfRawData_PerfOS_System
    $mem = Get-CimInstance Win32_PerfRawData_PerfOS_Memory
    $dis = @(Get-CimInstance Win32_PerfRawData_PerfDisk_PhysicalDisk)
    return [pscustomobject]@{ cpu = $cpu; sis = $sis; mem = $mem; dis = $dis; quando = Get-Date }
}
function Get-Taxas {
    # ATENÇÃO: o PowerShell não diferencia maiúsculas. Os parâmetros NÃO podem se chamar $A/$B com
    # laços em $a/$b — o laço sobrescrevia a própria amostra (achado ao testar esta ferramenta).
    param($Ini, $Fim)
    # CPU e DPC por processador lógico (instâncias "0,0".."0,11"); _Total para as contagens
    $porCpu = @(); $dpcCpu = @(); $intCpu = @()
    foreach ($cpuFim in $Fim.cpu) {
        if ($cpuFim.Name -match '_Total') { continue }
        $cpuIni = $Ini.cpu | Where-Object { $_.Name -eq $cpuFim.Name } | Select-Object -First 1
        if (-not $cpuIni) { continue }
        $dt = [double]($cpuFim.Timestamp_Sys100NS - $cpuIni.Timestamp_Sys100NS); if ($dt -le 0) { continue }
        $porCpu += [math]::Max(0, [math]::Min(100, 100 * (1 - ([double]($cpuFim.PercentProcessorTime - $cpuIni.PercentProcessorTime) / $dt))))
        $dpcCpu += [math]::Max(0, 100 * ([double]($cpuFim.PercentDPCTime - $cpuIni.PercentDPCTime) / $dt))
        $intCpu += [math]::Max(0, 100 * ([double]($cpuFim.PercentInterruptTime - $cpuIni.PercentInterruptTime) / $dt))
    }
    $ta = $Ini.cpu | Where-Object { $_.Name -eq '_Total' } | Select-Object -First 1
    $tb = $Fim.cpu | Where-Object { $_.Name -eq '_Total' } | Select-Object -First 1
    $seg = [double]($tb.Timestamp_PerfTime - $ta.Timestamp_PerfTime) / [double]$tb.Frequency_PerfTime
    $segSis = [double]($Fim.sis.Timestamp_PerfTime - $Ini.sis.Timestamp_PerfTime) / [double]$Fim.sis.Frequency_PerfTime
    $disco = @()
    foreach ($discoFim in $Fim.dis) {
        if ($discoFim.Name -eq '_Total') { continue }
        $discoIni = $Ini.dis | Where-Object { $_.Name -eq $discoFim.Name } | Select-Object -First 1
        if (-not $discoIni) { continue }
        $disco += [pscustomobject]@{ disco = $discoFim.Name; bytes_gravados = [double]($discoFim.DiskWriteBytesPersec - $discoIni.DiskWriteBytesPersec)
                                     gravacoes = [double]($discoFim.DiskWritesPersec - $discoIni.DiskWritesPersec)
                                     bytes_lidos = [double]($discoFim.DiskReadBytesPersec - $discoIni.DiskReadBytesPersec) }
    }
    return [pscustomobject]@{
        cpu_pct = (Get-Media $porCpu); cpu_max_um_logico = $(if ($porCpu) { [math]::Round(($porCpu | Measure-Object -Maximum).Maximum, 2) } else { $null })
        dpc_pct = (Get-Media $dpcCpu); dpc_max_um_logico = $(if ($dpcCpu) { [math]::Round(($dpcCpu | Measure-Object -Maximum).Maximum, 3) } else { $null })
        int_pct = (Get-Media $intCpu)
        dpcs_s = $(if ($seg -gt 0) { [math]::Round([double]($tb.DPCsQueuedPersec - $ta.DPCsQueuedPersec) / $seg, 1) } else { $null })
        interrupcoes_s = $(if ($seg -gt 0) { [math]::Round([double]($tb.InterruptsPersec - $ta.InterruptsPersec) / $seg, 1) } else { $null })
        trocas_contexto_s = $(if ($segSis -gt 0) { [math]::Round([double]($Fim.sis.ContextSwitchesPersec - $Ini.sis.ContextSwitchesPersec) / $segSis, 1) } else { $null })
        segundos = [math]::Round($seg, 2); disco = $disco }
}
function Get-Memoria {
    param($M)
    $total = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory
    $standby = [double]$M.StandbyCacheCoreBytes + [double]$M.StandbyCacheNormalPriorityBytes + [double]$M.StandbyCacheReserveBytes
    $mod = [double]$M.ModifiedPageListBytes; $livre = [double]$M.FreeAndZeroPageListBytes
    return [ordered]@{
        total_mb = [math]::Round($total / 1MB); disponivel_mb = [math]::Round([double]$M.AvailableBytes / 1MB)
        em_uso_mb = [math]::Round(($total - [double]$M.AvailableBytes - $mod) / 1MB)   # como o Gerenciador de Tarefas: total − disponível − modificada
        em_cache_standby_mb = [math]::Round($standby / 1MB); modificada_mb = [math]::Round($mod / 1MB); livre_mb = [math]::Round($livre / 1MB)
        pool_paginado_mb = [math]::Round([double]$M.PoolPagedBytes / 1MB); pool_nao_paginado_mb = [math]::Round([double]$M.PoolNonpagedBytes / 1MB)
        commit_mb = [math]::Round([double]$M.CommittedBytes / 1MB); commit_limite_mb = [math]::Round([double]$M.CommitLimit / 1MB) }
}
function Get-Processos {
    $p = @(Get-CimInstance Win32_PerfRawData_PerfProc_Process | Where-Object { $_.Name -notin '_Total', 'Idle' })
    $h = @{}
    foreach ($x in $p) { $h[[int]$x.IDProcess] = $x }
    return $h
}
function Get-Contagens {
    $procs = @(Get-CimInstance Win32_Process -Property ProcessId, Name, ThreadCount, HandleCount)
    $tarefas = @(Get-ScheduledTask -ErrorAction SilentlyContinue)
    $logon = @($tarefas | Where-Object { $_.State -ne 'Disabled' -and ($_.Triggers | Where-Object { $_.CimClass.CimClassName -eq 'MSFT_TaskLogonTrigger' }) })
    $run = 0
    foreach ($k in 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKCU:\Software\Microsoft\Windows\CurrentVersion\Run') {
        $v = Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue; if ($v) { $run += @($v.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' }).Count } }
    foreach ($d in (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'), (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\StartUp')) {
        $run += @(Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' }).Count }
    return [ordered]@{
        processos = $procs.Count; threads = ($procs | Measure-Object ThreadCount -Sum).Sum; handles = ($procs | Measure-Object HandleCount -Sum).Sum
        servicos_rodando = @(Get-CimInstance Win32_Service -Filter "State='Running'").Count; svchost = @($procs | Where-Object { $_.Name -eq 'svchost.exe' }).Count
        tarefas_habilitadas = @($tarefas | Where-Object { $_.State -ne 'Disabled' }).Count
        inicializacao_run_e_pastas = $run; tarefas_de_logon = $logon.Count }
}
function Get-Escopo { param([string]$End)
    if ($End -in '127.0.0.1', '::1') { return 'só este computador' }
    if ($End -in '0.0.0.0', '::') { return 'rede toda' }
    return ("interface {0}" -f $End) }
function Get-Portas {
    $nome = @{}; Get-CimInstance Win32_Process -Property ProcessId, Name | ForEach-Object { $nome[[int]$_.ProcessId] = $_.Name }
    $serv = @{}; Get-CimInstance Win32_Service -Filter "State='Running'" | ForEach-Object { $i = [int]$_.ProcessId; if (-not $serv.ContainsKey($i)) { $serv[$i] = @() }; $serv[$i] += $_.Name }
    $tcp = @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Sort-Object LocalPort, LocalAddress | ForEach-Object {
        $i = [int]$_.OwningProcess
        [ordered]@{ protocolo = 'TCP'; endereco = $_.LocalAddress; porta = [int]$_.LocalPort; escuta = (Get-Escopo $_.LocalAddress); pid = $i; processo = $nome[$i]; servicos = $(if ($serv.ContainsKey($i)) { $serv[$i] -join ',' } else { '' }) } })
    $udp = @(Get-NetUDPEndpoint -ErrorAction SilentlyContinue | Sort-Object LocalPort, LocalAddress | ForEach-Object {
        $i = [int]$_.OwningProcess
        [ordered]@{ protocolo = 'UDP'; endereco = $_.LocalAddress; porta = [int]$_.LocalPort; escuta = (Get-Escopo $_.LocalAddress); pid = $i; processo = $nome[$i]; servicos = $(if ($serv.ContainsKey($i)) { $serv[$i] -join ',' } else { '' }) } })
    return @($tcp) + @($udp)
}
function Get-Boot {
    $r = [ordered]@{ ultimo_boot = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('s'); fonte = 'Microsoft-Windows-Diagnostics-Performance/Operational, ID 100'; boots = @() }
    $listaBoots = New-Object System.Collections.Generic.List[object]
    try {
        $ev = @(Get-WinEvent -LogName 'Microsoft-Windows-Diagnostics-Performance/Operational' -FilterXPath '*[System[EventID=100]]' -MaxEvents 10 -ErrorAction Stop)
        foreach ($e in $ev) {
            $x = [xml]$e.ToXml(); $d = @{}
            foreach ($n in $x.Event.EventData.Data) { $d[$n.Name] = $n.'#text' }
            $listaBoots.Add([ordered]@{ quando = $e.TimeCreated.ToString('s'); boot_ms = [int]$d['BootTime']; caminho_principal_ms = [int]$d['MainPathBootTime']; pos_boot_ms = [int]$d['BootPostBootTime'] })
        }
        $r.boots = $listaBoots.ToArray()
        $v = @($r.boots | ForEach-Object { [double]$_.boot_ms })
        $r.mediana_boot_ms = (Get-Mediana $v); $r.mediana_pos_boot_ms = (Get-Mediana @($r.boots | ForEach-Object { [double]$_.pos_boot_ms }))
    } catch { $r.erro = ("log sem evento 100 ou desligado: {0}" -f $_.Exception.Message) }
    return $r
}
function Get-ConexoesSaida {
    param($Nome)
    $c = @(Get-NetTCPConnection -ErrorAction SilentlyContinue | Where-Object { $_.State -in 'Established', 'SynSent', 'CloseWait', 'FinWait1', 'FinWait2' -and $_.RemoteAddress -notin '127.0.0.1', '::1', '0.0.0.0', '::' })
    return @($c | ForEach-Object { [pscustomobject]@{ pid = [int]$_.OwningProcess; processo = $Nome[[int]$_.OwningProcess]; remoto = $_.RemoteAddress; porta = [int]$_.RemotePort } })
}

# ----------------------------------------------------------------------------
# Sem -Apply: plano + amostra curta (valida os contadores sem esperar 35 minutos)
# ----------------------------------------------------------------------------
$total = $EsperaMin + $JanelaMin * $Repeticoes
if (-not (Test-WOApply)) {
    Write-WOPlano ("esperar {0} min parado, amostrar {1} janela(s) de {2} min a cada {3} s (~{4} min no total) e gravar em {5}" -f $EsperaMin, $Repeticoes, $JanelaMin, $IntervaloS, $total, $Saida)
    $a = Get-Amostra; Start-Sleep -Seconds 10; $b = Get-Amostra
    $tx = Get-Taxas $a $b
    Write-WOInfo ("amostra de 10 s: CPU {0}% | DPC {1}% | interrupção {2}% | DPCs/s {3} | trocas de contexto/s {4}" -f $tx.cpu_pct, $tx.dpc_pct, $tx.int_pct, $tx.dpcs_s, $tx.trocas_contexto_s)
    $t = Get-Timer; Write-WOInfo ("timer: atual {0} ms (mais fina {1} ms, mais grossa {2} ms)" -f $t.atual_ms, $t.mais_fina_ms, $t.mais_grossa_ms)
    (Get-WOContexto).Contadores.Planejadas++
    exit (Complete-WinOpt)
}

# ----------------------------------------------------------------------------
# Com -Apply: protocolo completo
# ----------------------------------------------------------------------------
New-Item -ItemType Directory -Force -Path $Saida | Out-Null
$os = Get-CimInstance Win32_OperatingSystem
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$R = [ordered]@{
    medido_em = (Get-Date).ToString('s'); computador = $env:COMPUTERNAME; build = ("{0}.{1}" -f $cv.CurrentBuild, $cv.UBR)
    minutos_desde_o_boot = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalMinutes)
    protocolo = [ordered]@{ espera_min = $EsperaMin; janela_min = $JanelaMin; repeticoes = $Repeticoes; intervalo_s = $IntervaloS }
    observacao = 'Processos do Claude Code (e filhos) ficam separados: entram no total do sistema, não nas listas de "repouso".'
    elevado = [bool](Get-WOContexto).Elevado
}
if (-not $R.elevado) { $R.observacao_sem_elevacao = 'Rodou SEM elevação (tarefa de logon): tarefas_habilitadas conta só as visíveis ao usuário e o boot (evento 100) pode faltar — conferir numa sessão elevada.' }
Write-WOEtapa 'Boot (evento 100) e timer'
$R.boot = Get-Boot
Write-WOInfo ("boots com evento 100: {0}; mediana {1} ms" -f @($R.boot.boots).Count, $R.boot.mediana_boot_ms)
$R.timer_inicio = Get-Timer
Write-WOEtapa ("Esperando {0} min parado (protocolo)..." -f $EsperaMin)
Start-Sleep -Seconds ([int]($EsperaMin * 60))

$listaJanelas = New-Object System.Collections.Generic.List[object]   # .ToArray() no fim: no 5.1, @(List[T]) em [ordered]@{} quebra
for ($j = 1; $j -le $Repeticoes; $j++) {
    Write-WOEtapa ("Janela {0} de {1}: {2} min" -f $j, $Repeticoes, $JanelaMin)
    $claude = Get-PidsClaude
    $nomes = @{}; Get-CimInstance Win32_Process -Property ProcessId, Name | ForEach-Object { $nomes[[int]$_.ProcessId] = $_.Name }
    $dnsAntes = @{}; Get-DnsClientCache -ErrorAction SilentlyContinue | ForEach-Object { $dnsAntes[$_.Entry] = $true }
    $p0 = Get-Processos; $a0 = Get-Amostra; $ant = $a0
    $taxas = New-Object System.Collections.Generic.List[object]
    $memorias = New-Object System.Collections.Generic.List[object]
    $conex = @{}
    $fim = (Get-Date).AddMinutes($JanelaMin)
    while ((Get-Date) -lt $fim) {
        Start-Sleep -Seconds $IntervaloS
        $b = Get-Amostra
        $taxas.Add((Get-Taxas $ant $b)); $memorias.Add((Get-Memoria $b.mem)); $ant = $b
        foreach ($c in Get-ConexoesSaida $nomes) {
            $k = "{0}|{1}|{2}" -f $c.processo, $c.remoto, $c.porta
            if (-not $conex.ContainsKey($k)) { $conex[$k] = [pscustomobject]@{ processo = $c.processo; pid = $c.pid; remoto = $c.remoto; porta = $c.porta; vezes = 0; claude = $claude.Contains($c.pid) } }
            $conex[$k].vezes++
        }
    }
    $p1 = Get-Processos
    $tot = Get-Taxas $a0 $ant
    # Por processo: CPU (% de um núcleo lógico) e E/S de escrita na janela (inclui rede e dispositivos)
    $dt = [double]($ant.cpu[0].Timestamp_Sys100NS - $a0.cpu[0].Timestamp_Sys100NS)
    $porProc = @()
    foreach ($id in $p1.Keys) {
        if (-not $p0.ContainsKey($id)) { continue }
        $x0 = $p0[$id]; $x1 = $p1[$id]
        $porProc += [pscustomobject]@{ processo = $x1.Name; pid = $id; claude = $claude.Contains($id)
            cpu_pct_um_logico = $(if ($dt -gt 0) { [math]::Round(100 * [double]($x1.PercentProcessorTime - $x0.PercentProcessorTime) / $dt, 3) } else { 0 })
            es_escrita_kb = [math]::Round([double]($x1.IOWriteBytesPersec - $x0.IOWriteBytesPersec) / 1KB, 1)
            ram_privada_mb = [math]::Round([double]$x1.WorkingSetPrivate / 1MB, 1); threads = [int]$x1.ThreadCount; handles = [int]$x1.HandleCount }
    }
    $dnsNovos = @(Get-DnsClientCache -ErrorAction SilentlyContinue | Where-Object { -not $dnsAntes.ContainsKey($_.Entry) } | Select-Object -ExpandProperty Entry -Unique | Sort-Object)
    $ssd = @($tot.disco | Where-Object { $_.disco -match 'C:' })
    $horas = $tot.segundos / 3600.0
    $cpuS = @($taxas | ForEach-Object { [double]$_.cpu_pct }); $dpcS = @($taxas | ForEach-Object { [double]$_.dpc_pct })
    $intS = @($taxas | ForEach-Object { [double]$_.int_pct }); $dpcsS = @($taxas | ForEach-Object { [double]$_.dpcs_s }); $ctxS = @($taxas | ForEach-Object { [double]$_.trocas_contexto_s })
    $memMed = [ordered]@{}
    foreach ($campo in $memorias[0].Keys) { $memMed[$campo] = (Get-Mediana @($memorias | ForEach-Object { [double]$_[$campo] })) }
    $semClaude = @($porProc | Where-Object { -not $_.claude })
    $ramClaude = ($porProc | Where-Object { $_.claude } | Measure-Object ram_privada_mb -Sum).Sum
    # CPU por processo somada (DPC/interrupção não entram em processo nenhum): separa o custo desta sessão de trabalho
    $nLog = [int](Get-CimInstance Win32_ComputerSystem).NumberOfLogicalProcessors
    $cpuSemClaude = [math]::Round((($semClaude | Measure-Object cpu_pct_um_logico -Sum).Sum) / $nLog, 3)
    $cpuClaude = [math]::Round((($porProc | Where-Object { $_.claude } | Measure-Object cpu_pct_um_logico -Sum).Sum) / $nLog, 3)
    $jan = [ordered]@{
        numero = $j; inicio = $a0.quando.ToString('s'); fim = $ant.quando.ToString('s'); amostras = $taxas.Count
        cpu_pct = [ordered]@{ media = (Get-Media $cpuS); mediana = (Get-Mediana $cpuS); p95 = (Get-P95 $cpuS) }
        cpu_pct_processos_sem_claude = $cpuSemClaude; cpu_pct_claude_code = $cpuClaude
        dpc_pct = [ordered]@{ media = (Get-Media $dpcS); p95 = (Get-P95 $dpcS); max_um_logico = (($taxas | Measure-Object dpc_max_um_logico -Maximum).Maximum) }
        interrupcao_pct = [ordered]@{ media = (Get-Media $intS); p95 = (Get-P95 $intS) }
        dpcs_por_s = [ordered]@{ media = (Get-Media $dpcsS); p95 = (Get-P95 $dpcsS) }
        trocas_contexto_por_s = [ordered]@{ media = (Get-Media $ctxS); p95 = (Get-P95 $ctxS) }
        memoria_mediana = $memMed
        ram_privada_claude_mb = [math]::Round($ramClaude, 1)
        ssd = [ordered]@{ mb_gravados = [math]::Round((($ssd | Measure-Object bytes_gravados -Sum).Sum) / 1MB, 2); gravacoes = (($ssd | Measure-Object gravacoes -Sum).Sum)
                          mb_por_hora = $(if ($horas -gt 0) { [math]::Round((($ssd | Measure-Object bytes_gravados -Sum).Sum) / 1MB / $horas, 1) } else { $null }) }
        discos = @($tot.disco | ForEach-Object { [ordered]@{ disco = $_.disco; mb_gravados = [math]::Round($_.bytes_gravados / 1MB, 2); gravacoes = $_.gravacoes; mb_lidos = [math]::Round($_.bytes_lidos / 1MB, 2) } })
        top_cpu_sem_claude = @($semClaude | Sort-Object cpu_pct_um_logico -Descending | Select-Object -First 15)
        top_escrita_sem_claude = @($semClaude | Sort-Object es_escrita_kb -Descending | Select-Object -First 15)
        conexoes_saida = @($conex.Values | Sort-Object claude, processo, remoto)
        dns_resolvidos_na_janela = $dnsNovos
    }
    $listaJanelas.Add($jan)
    Write-WOInfo ("janela {0}: CPU média {1}% (p95 {2}) | DPC {3}% | DPCs/s {4} | SSD {5} MB ({6} MB/h) | conexões {7} | nomes DNS novos {8}" -f $j, $jan.cpu_pct.media, $jan.cpu_pct.p95, $jan.dpc_pct.media, $jan.dpcs_por_s.media, $jan.ssd.mb_gravados, $jan.ssd.mb_por_hora, @($jan.conexoes_saida).Count, $dnsNovos.Count)
}

$R.janelas = $listaJanelas.ToArray()
Write-WOEtapa 'Estado no fim: contagens, portas, timer, pagefile, espaço'
$R.contagens = Get-Contagens
$R.portas_em_escuta = Get-Portas
$R.timer_fim = Get-Timer
$R.pagefile_em_uso_mb = (Get-CimInstance Win32_PageFileUsage | Measure-Object CurrentUsage -Sum).Sum
$c = Get-Volume -DriveLetter C -ErrorAction SilentlyContinue
$R.ssd_livre_gb = $(if ($c) { [math]::Round($c.SizeRemaining / 1GB, 2) } else { $null })

# Resumo entre as janelas: mediana das janelas, p95 geral e ruído (maior − menor mediana)
function Get-Resumo { param([string]$Campo, [string]$Sub)
    $v = @($R.janelas | ForEach-Object { [double]($_[$Campo][$Sub]) })
    return [ordered]@{ mediana = (Get-Mediana $v); ruido = $(if ($v) { [math]::Round((($v | Measure-Object -Maximum).Maximum - ($v | Measure-Object -Minimum).Minimum), 3) } else { $null }) } }
$R.resumo = [ordered]@{
    cpu_media_pct = (Get-Resumo 'cpu_pct' 'media'); cpu_p95_pct = (Get-Resumo 'cpu_pct' 'p95')
    cpu_processos_sem_claude_pct = [ordered]@{ mediana = (Get-Mediana @($R.janelas | ForEach-Object { [double]$_.cpu_pct_processos_sem_claude })) }
    cpu_claude_code_pct = [ordered]@{ mediana = (Get-Mediana @($R.janelas | ForEach-Object { [double]$_.cpu_pct_claude_code })) }
    dpc_media_pct = (Get-Resumo 'dpc_pct' 'media'); interrupcao_media_pct = (Get-Resumo 'interrupcao_pct' 'media')
    dpcs_por_s = (Get-Resumo 'dpcs_por_s' 'media'); trocas_contexto_por_s = (Get-Resumo 'trocas_contexto_por_s' 'media')
    ssd_mb_por_hora = (Get-Resumo 'ssd' 'mb_por_hora')
    memoria_em_uso_mb = (Get-Resumo 'memoria_mediana' 'em_uso_mb'); memoria_standby_mb = (Get-Resumo 'memoria_mediana' 'em_cache_standby_mb')
    memoria_em_uso_sem_claude_mb = [ordered]@{ mediana = (Get-Mediana @($R.janelas | ForEach-Object { [double]$_.memoria_mediana.em_uso_mb - [double]$_.ram_privada_claude_mb })) }
}

# ----------------------------------------------------------------------------
# Parte manual: log do OBS e CSV de frame time salvos em _metricas\manual\
# ----------------------------------------------------------------------------
if ($LerManual) {
    Write-WOEtapa 'Parte manual (log do OBS e frame time)'
    $man = [ordered]@{ obs = @(); frame_time = @() }
    $logs = @(Get-ChildItem (Join-Path $Raiz '_metricas\manual') -Filter '*.txt' -Recurse -ErrorAction SilentlyContinue) + @(Get-ChildItem (Join-Path $env:APPDATA 'obs-studio\logs') -Filter '*.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3)
    foreach ($l in $logs) {
        $t = Get-Content -LiteralPath $l.FullName -ErrorAction SilentlyContinue
        $enc = ($t | Select-String -Pattern 'skipped frames due to encoding lag: (\d+)/(\d+)' | Select-Object -Last 1)
        $ren = ($t | Select-String -Pattern 'frames missed due to rendering lag: (\d+)/(\d+)' | Select-Object -Last 1)
        $man.obs += [ordered]@{ arquivo = $l.FullName
            encoding_lag = $(if ($enc) { '{0}/{1}' -f $enc.Matches[0].Groups[1].Value, $enc.Matches[0].Groups[2].Value } else { 'não encontrado' })
            rendering_lag = $(if ($ren) { '{0}/{1}' -f $ren.Matches[0].Groups[1].Value, $ren.Matches[0].Groups[2].Value } else { 'não encontrado' }) }
    }
    foreach ($csv in Get-ChildItem (Join-Path $Raiz '_metricas\manual') -Filter '*.csv' -Recurse -ErrorAction SilentlyContinue) {
        $linhas = Import-Csv -LiteralPath $csv.FullName
        $col = @('MsBetweenPresents', 'msBetweenPresents', 'FrameTime', 'MsBetweenDisplayChange') | Where-Object { $linhas -and $linhas[0].PSObject.Properties.Name -contains $_ } | Select-Object -First 1
        if (-not $col) { $man.frame_time += [ordered]@{ arquivo = $csv.FullName; erro = 'coluna de frame time não reconhecida' }; continue }
        $ft = @($linhas | ForEach-Object { [double]::Parse($_.$col, [Globalization.CultureInfo]::InvariantCulture) } | Where-Object { $_ -gt 0 })
        $ord = $ft | Sort-Object -Descending
        $n1 = [math]::Max(1, [math]::Floor($ord.Count * 0.01))
        $pior1 = ($ord | Select-Object -First $n1 | Measure-Object -Average).Average
        $media = ($ft | Measure-Object -Average).Average
        $man.frame_time += [ordered]@{ arquivo = $csv.FullName; coluna = $col; quadros = $ft.Count; fps_medio = [math]::Round(1000 / $media, 1); um_porcento_low_fps = [math]::Round(1000 / $pior1, 1); frame_time_p99_ms = (Get-P95 $ft) }
    }
    $R.manual = $man
}

$json = ConvertTo-Json -InputObject $R -Depth 8
if ([string]::IsNullOrWhiteSpace($json)) { Write-WOErro 'medicao.json vazio'; (Get-WOContexto).Contadores.Erros++ }
else { [IO.File]::WriteAllText((Join-Path $Saida 'medicao.json'), $json, (New-Object Text.UTF8Encoding($true))); Write-WOOk ("medição gravada em {0}" -f (Join-Path $Saida 'medicao.json')); (Get-WOContexto).Contadores.Aplicadas++ }
Write-WOEtapa 'Resumo (mediana das janelas | ruído)'
foreach ($k in $R.resumo.Keys) { Write-WOInfo ("{0,-32} {1} | ruído {2}" -f $k, $R.resumo[$k].mediana, $R.resumo[$k].ruido) }
exit (Complete-WinOpt)
