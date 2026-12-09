<#
MÓDULO   : 00_Baseline
OBJETIVO : Fotografar o estado atual do Windows antes de qualquer alteração.
RISCO    : NENHUM — script 100% somente-leitura. Não altera nada.
REVERSÃO : Não aplicável.
IMPACTO  : Nenhum. Apenas grava arquivos em .\_baseline e .\_logs.
TESTE    : Conferir se _baseline\ ficou com todos os arquivos listados no resumo final.

USO      : Windows PowerShell 5.1 COMO ADMINISTRADOR, na pasta do projeto
           powershell -ExecutionPolicy Bypass -File .\00_Baseline.ps1
           (a raiz padrão é a pasta onde este script está; use -Raiz para mudar)

IMPORTANTE: os CSVs gerados aqui são a ÚNICA fonte de verdade para reverter
            os módulos seguintes. Não apague a pasta _baseline.
#>

[CmdletBinding()]
param(
    # Vazio = pasta do próprio script (o projeto não está mais em C:\Projetos\WinOptimizador).
    # Não usar $PSScriptRoot aqui: no PS 5.1 com [CmdletBinding()] ele chega vazio no param().
    [string]$Raiz = ''
)
if ([string]::IsNullOrWhiteSpace($Raiz)) { $Raiz = $PSScriptRoot }

# --- Seção 12.4: só Windows PowerShell 5.1. No 7+ os cmdlets de Appx/DISM não carregam nativamente ---
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}

$ErrorActionPreference = 'Continue'

# --- Verificação de elevação: sem admin, várias consultas voltam vazias ---
$ehAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
    ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $ehAdmin) {
    Write-Host "ERRO: execute este script em um PowerShell ELEVADO (Administrador)." -ForegroundColor Red
    exit 1
}

$base  = Join-Path $Raiz "_baseline"
$logs  = Join-Path $Raiz "_logs"
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"

New-Item -ItemType Directory -Path $base -Force | Out-Null
New-Item -ItemType Directory -Path $logs -Force | Out-Null

Start-Transcript -Path (Join-Path $logs "00_Baseline_$stamp.log") -Force | Out-Null

function Etapa($texto) { Write-Host "[*] $texto" -ForegroundColor Cyan }

# =====================================================================
# 1. IDENTIFICAÇÃO DO SISTEMA
#    Edição (Home/Pro) decide se as políticas de Windows Update pegam.
# =====================================================================
Etapa "Sistema operacional e edição"
$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem
$uefi = try { (Get-CimInstance Win32_ComputerSystem).BootupState } catch { "n/d" }
# try/catch não é aceito como valor dentro de literal de hashtable no PS 5.1 — calcula antes
$secureBoot = try { Confirm-SecureBootUEFI } catch { "n/d (BIOS legado ou sem suporte)" }

$sistema = [PSCustomObject]@{
    Edicao        = $os.Caption
    Versao        = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").DisplayVersion
    Build         = "$($os.BuildNumber).$((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').UBR)"
    Arquitetura   = $os.OSArchitecture
    RAM_GB        = [math]::Round($cs.TotalPhysicalMemory / 1GB, 2)
    Fabricante    = $cs.Manufacturer
    Modelo        = $cs.Model
    BootupState   = $uefi
    SecureBoot    = $secureBoot
    UltimoBoot    = $os.LastBootUpTime
}
$sistema | Format-List | Out-String | Tee-Object -FilePath (Join-Path $base "sistema.txt")

# =====================================================================
# 2. HARDWARE — CPU, GPU e memória
#    Em APU (Vega 7), banda de RAM é o gargalo dominante. Dual-channel
#    e frequência importam mais que qualquer debloat.
# =====================================================================
Etapa "CPU / GPU / memória"
$hw = @()
$hw += "=== CPU ==="
$hw += Get-CimInstance Win32_Processor |
    Select-Object Name, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed, L3CacheSize |
    Format-List | Out-String

$hw += "=== GPU (todas as adaptadoras detectadas) ==="
$hw += Get-CimInstance Win32_VideoController |
    Select-Object Name, DriverVersion, DriverDate, AdapterRAM, VideoModeDescription, Status |
    Format-List | Out-String

$hw += "=== MEMORIA (slot a slot) ==="
$hw += Get-CimInstance Win32_PhysicalMemory |
    Select-Object DeviceLocator, BankLabel, Manufacturer, PartNumber,
                  @{n='Capacidade_GB';e={[math]::Round($_.Capacity/1GB,2)}},
                  @{n='Speed_MTs';e={$_.Speed}},
                  @{n='ConfiguredSpeed_MTs';e={$_.ConfiguredClockSpeed}} |
    Format-Table -AutoSize | Out-String

$hw += "NOTA: se aparecer apenas 1 modulo, o sistema esta em SINGLE-CHANNEL."
$hw += "      Em iGPU Vega 7 isso custa 30-50% de desempenho grafico. Prioridade maxima."

$hw -join "`r`n" | Set-Content (Join-Path $base "hardware.txt") -Encoding UTF8

# =====================================================================
# 3. ARMAZENAMENTO — decide se SysMain/Superfetch pode ser desligado
# =====================================================================
Etapa "Discos e tipo de mídia"
try {
    Get-PhysicalDisk |
        Select-Object DeviceId, FriendlyName, MediaType, BusType,
                      @{n='Tamanho_GB';e={[math]::Round($_.Size/1GB,0)}}, HealthStatus |
        Format-Table -AutoSize | Out-String |
        Set-Content (Join-Path $base "discos.txt") -Encoding UTF8
} catch {
    "Get-PhysicalDisk indisponivel: $_" | Set-Content (Join-Path $base "discos.txt")
}

# =====================================================================
# 4. SERVIÇOS — fonte de verdade para reverter o módulo 02
# =====================================================================
Etapa "Inventário de serviços (StartType atual)"
Get-CimInstance Win32_Service |
    Select-Object Name, DisplayName, StartMode, State, StartName, PathName |
    Sort-Object Name |
    Export-Csv (Join-Path $base "servicos.csv") -NoTypeInformation -Encoding UTF8

# =====================================================================
# 5. APPX — fonte de verdade para reverter o módulo 01
# =====================================================================
Etapa "Pacotes Appx do usuário atual"
Get-AppxPackage |
    Select-Object Name, PackageFullName, Publisher, Version, InstallLocation, NonRemovable |
    Sort-Object Name |
    Export-Csv (Join-Path $base "appx_usuario.csv") -NoTypeInformation -Encoding UTF8

Etapa "Pacotes Appx provisionados (novos usuários)"
Get-AppxProvisionedPackage -Online |
    Select-Object DisplayName, PackageName, Version |
    Sort-Object DisplayName |
    Export-Csv (Join-Path $base "appx_provisionado.csv") -NoTypeInformation -Encoding UTF8

# =====================================================================
# 6. INICIALIZAÇÃO E TAREFAS AGENDADAS
# =====================================================================
Etapa "Itens de inicialização"
Get-CimInstance Win32_StartupCommand |
    Select-Object Name, Command, Location, User |
    Export-Csv (Join-Path $base "startup.csv") -NoTypeInformation -Encoding UTF8

Etapa "Tarefas agendadas habilitadas"
Get-ScheduledTask |
    Where-Object { $_.State -ne 'Disabled' } |
    Select-Object TaskPath, TaskName, State,
                  @{n='Autor';e={$_.Author}},
                  @{n='Acao';e={($_.Actions | ForEach-Object { $_.Execute }) -join '; '}} |
    Sort-Object TaskPath, TaskName |
    Export-Csv (Join-Path $base "tarefas.csv") -NoTypeInformation -Encoding UTF8

# =====================================================================
# 7. ENERGIA E BOOT — estado antes de mexer em latência
# =====================================================================
Etapa "Planos de energia e configuração de boot"
powercfg /list      | Out-File (Join-Path $base "powercfg_planos.txt") -Encoding UTF8
powercfg /getactivescheme | Out-File (Join-Path $base "powercfg_planos.txt") -Append -Encoding UTF8
powercfg /query     | Out-File (Join-Path $base "powercfg_ativo_completo.txt") -Encoding UTF8
bcdedit /enum       | Out-File (Join-Path $base "bcdedit.txt") -Encoding UTF8

# =====================================================================
# 8. DEFENDER — exclusões atuais (ganho real de I/O vem daqui)
# =====================================================================
Etapa "Estado do Windows Defender"
try {
    Get-MpPreference |
        Select-Object DisableRealtimeMonitoring, ExclusionPath, ExclusionProcess,
                      ExclusionExtension, DisableScanningNetworkFiles |
        Format-List | Out-String |
        Set-Content (Join-Path $base "defender.txt") -Encoding UTF8
    Get-MpComputerStatus |
        Select-Object AMRunningMode, IsTamperProtected, RealTimeProtectionEnabled |
        Format-List | Out-String |
        Add-Content (Join-Path $base "defender.txt") -Encoding UTF8
} catch {
    "Get-MpPreference indisponivel: $_" | Set-Content (Join-Path $base "defender.txt")
}

# =====================================================================
# 9. BACKUP DAS CHAVES DE REGISTRO QUE OS MÓDULOS VÃO TOCAR
#    .reg exportado = reversão por duplo clique se algo quebrar.
# =====================================================================
Etapa "Exportando ramos do Registro (backup .reg)"
$regDir = Join-Path $base "registro"
New-Item -ItemType Directory -Path $regDir -Force | Out-Null

$ramos = @{
    "servicos"        = "HKLM\SYSTEM\CurrentControlSet\Services"
    "politicas_hklm"  = "HKLM\SOFTWARE\Policies\Microsoft\Windows"
    "explorer_hkcu"   = "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer"
    "datacollection"  = "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection"
    "tcpip_params"    = "HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters"
    "priority_ctrl"   = "HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl"
    "mm_profile"      = "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
}

foreach ($k in $ramos.Keys) {
    $destino = Join-Path $regDir "$k.reg"
    reg export $ramos[$k] $destino /y 2>&1 | Out-Null
    if (Test-Path $destino) { Write-Host "    OK  $k.reg" } else { Write-Host "    FALHOU  $k" -ForegroundColor Yellow }
}

# =====================================================================
# 10. INTEGRIDADE ATUAL — só verifica, não repara
#     Otimizar sistema já corrompido gera diagnóstico falso.
# =====================================================================
Etapa "Verificação de integridade da imagem (somente leitura, ~2-5 min)"
DISM /Online /Cleanup-Image /ScanHealth /NoRestart | Out-File (Join-Path $base "dism_scanhealth.txt") -Encoding UTF8

# =====================================================================
# RESUMO
# =====================================================================
Write-Host ""
Write-Host "=============================================" -ForegroundColor Green
Write-Host " BASELINE CONCLUIDO" -ForegroundColor Green
Write-Host "=============================================" -ForegroundColor Green
Get-ChildItem $base -Recurse -File |
    Select-Object @{n='Arquivo';e={$_.FullName.Replace($base,'')}},
                  @{n='KB';e={[math]::Round($_.Length/1KB,1)}} |
    Format-Table -AutoSize

Write-Host "Confira _baseline\dism_scanhealth.txt ANTES de rodar qualquer modulo." -ForegroundColor Yellow
Write-Host "Se acusar corrupcao, repare primeiro (modulo 07) e refaca o baseline." -ForegroundColor Yellow

Stop-Transcript | Out-Null
