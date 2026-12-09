<#
MÓDULO   : 01_Appx
OBJETIVO : Bloatware Appx — remove só pacotes da WHITELIST EXPLÍCITA abaixo e devolve ao usuário os
           pacotes da lista de preservação que estiverem disponíveis localmente.
RISCO    : BAIXO (nesta máquina quase nada da whitelist está presente — o debloat anterior já removeu)
REVERSÃO : RB_01_Appx.ps1
IMPACTO  : (a) remove do usuário atual os pacotes da whitelist que existirem;
           (b) remove a provisão (novos usuários) dos mesmos pacotes;
           (c) REGISTRA para o usuário a Microsoft Store e o StorePurchaseApp a partir dos arquivos que já
               estão no disco (seção 4.1 / portão do módulo: "Store abre").
TESTE    : Reiniciar → OBS captura vídeo e áudio → Store abre → emulador roda com Vulkan.
           (Win+G só depois de reinstalar o Xbox Game Bar pela Store — ver decisões adiadas.)

WHITELIST EXPLÍCITA DE REMOÇÃO (só sai o que estiver aqui E presente E não for NonRemovable):
  Microsoft.BingNews  Microsoft.BingWeather  Microsoft.BingSearch  Microsoft.GetHelp  Microsoft.Getstarted
  Microsoft.MicrosoftOfficeHub  Microsoft.MicrosoftSolitaireCollection  Microsoft.People  Microsoft.SkypeApp
  Microsoft.Todos  Microsoft.WindowsFeedbackHub  Microsoft.WindowsMaps  Microsoft.ZuneMusic  Microsoft.ZuneVideo
  Microsoft.YourPhone  MicrosoftWindows.CrossDevice  Clipchamp.Clipchamp  MSTeams  MicrosoftTeams
  Microsoft.OutlookForWindows  Microsoft.Copilot  Microsoft.Windows.DevHome  Microsoft.549981C3F5F10 (Cortana)
  Microsoft.MicrosoftStickyNotes  Microsoft.WindowsAlarms  Microsoft.WindowsCamera  Microsoft.WindowsSoundRecorder
  Microsoft.PowerAutomateDesktop  Microsoft.Windows.Photos (o app novo; o Visualizador clássico é Win32 e fica)
  Microsoft.MixedReality.Portal  Microsoft.Microsoft3DViewer  Microsoft.Print3D  Microsoft.MSPaint (Paint 3D)
  Microsoft.Office.OneNote  Microsoft.OneConnect  Microsoft.Wallet  Microsoft.Messaging
  MicrosoftCorporationII.QuickAssist  MicrosoftCorporationII.MicrosoftFamily  Microsoft.Edge.GameAssist
  Microsoft.StartExperiencesApp  MicrosoftWindows.Client.WebExperience (Widgets)

PRESERVADOS por código (seção 4.1 + prompt do módulo 01 + seção 12.8), além da lista da biblioteca:
  XboxGamingOverlay, XboxGameCallableUI, GamingApp, GameInput, WindowsStore, StorePurchaseApp, VCLibs,
  NET.Native, UI.Xaml, WindowsCalculator, WindowsTerminal, DesktopAppInstaller, SecHealthUI, WindowsNotepad,
  PowerShell, GameSir Nexus (GuangzhouChickenRunNetwor.*), extensões de mídia (Media Foundation), idioma pt-BR.

CANDIDATO NÃO REMOVIDO: Microsoft.Paint — não está na lista de manter (12.8), mas não roda em 2º plano
(ganho de desempenho zero) e, sem a Store, não volta offline. Registrado como decisão adiada.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1 (Get/Remove-AppxPackage nativos)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '01_Appx' -Apply:$Apply

$whitelist = @(
    'Microsoft.BingNews','Microsoft.BingWeather','Microsoft.BingSearch','Microsoft.GetHelp','Microsoft.Getstarted',
    'Microsoft.MicrosoftOfficeHub','Microsoft.MicrosoftSolitaireCollection','Microsoft.People','Microsoft.SkypeApp',
    'Microsoft.Todos','Microsoft.WindowsFeedbackHub','Microsoft.WindowsMaps','Microsoft.ZuneMusic','Microsoft.ZuneVideo',
    'Microsoft.YourPhone','MicrosoftWindows.CrossDevice','Clipchamp.Clipchamp','MSTeams','MicrosoftTeams',
    'Microsoft.OutlookForWindows','Microsoft.Copilot','Microsoft.Windows.DevHome','Microsoft.549981C3F5F10',
    'Microsoft.MicrosoftStickyNotes','Microsoft.WindowsAlarms','Microsoft.WindowsCamera','Microsoft.WindowsSoundRecorder',
    'Microsoft.PowerAutomateDesktop','Microsoft.Windows.Photos','Microsoft.MixedReality.Portal','Microsoft.Microsoft3DViewer',
    'Microsoft.Print3D','Microsoft.MSPaint','Microsoft.Office.OneNote','Microsoft.OneConnect','Microsoft.Wallet',
    'Microsoft.Messaging','MicrosoftCorporationII.QuickAssist','MicrosoftCorporationII.MicrosoftFamily',
    'Microsoft.Edge.GameAssist','Microsoft.StartExperiencesApp','MicrosoftWindows.Client.WebExperience'
)
# Extras de preservação desta máquina (seção 12.8): GameSir Nexus é publicado como "GuangzhouChickenRunNetwor"
$preservaExtra = @('GuangzhouChickenRunNetwor.*')
# Pacotes da lista de preservação que devem existir para o usuário (restaurados se houver arquivo local)
$restaurar = @('Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp', 'Microsoft.XboxGamingOverlay')

function Test-Preservado { param([string]$Nome)
    if (Test-WOAppxProtegido -Nome $Nome) { return $true }
    foreach ($p in $preservaExtra) { if ($Nome -like $p) { return $true } }
    return $false
}

try {
    $base = Join-Path (Get-WORaiz) '_baseline'
    $csvU = Join-Path $base 'appx_usuario.csv'; $csvP = Join-Path $base 'appx_provisionado.csv'
    if (-not (Test-Path $csvU) -or -not (Test-Path $csvP)) {
        throw 'Baseline de Appx ausente (_baseline\appx_usuario.csv / appx_provisionado.csv). Rode 00_Baseline.ps1 antes.'
    }
    $baseU = Import-Csv $csvU; $baseP = Import-Csv $csvP
    Write-WOInfo ("Baseline: {0} pacotes do usuário, {1} provisionados" -f $baseU.Count, $baseP.Count)

    # ========================================================================
    Write-WOEtapa '(a) Pacotes do USUÁRIO ATUAL na whitelist'
    $instalados = @(Get-AppxPackage)
    $achou = $false
    foreach ($pk in $instalados) {
        if ($whitelist -notcontains $pk.Name) { continue }
        $achou = $true
        if (Test-Preservado $pk.Name) { Write-WOBloqueio "$($pk.Name) está na lista de preservação"; continue }
        if ($pk.NonRemovable) { Write-WOBloqueio "$($pk.Name) é NonRemovable (seção 11.2)"; continue }
        [void](Invoke-WOAcao -Descricao "remover do usuário: $($pk.PackageFullName)" -Acao {
            Save-WOEstado -Chave "appx_user|$($pk.Name)" -Valor ([ordered]@{ Nome = $pk.Name; PackageFullName = $pk.PackageFullName; InstallLocation = $pk.InstallLocation })
            Remove-AppxPackage -Package $pk.PackageFullName -ErrorAction Stop
        })
    }
    if (-not $achou) { Write-WOInfo 'nenhum pacote da whitelist instalado para o usuário (debloat anterior já removeu)' }

    # ========================================================================
    Write-WOEtapa '(b) Pacotes PROVISIONADOS (novos usuários) na whitelist'
    $prov = @(Get-AppxProvisionedPackage -Online)
    $achou = $false
    foreach ($pp in $prov) {
        if ($whitelist -notcontains $pp.DisplayName) { continue }
        $achou = $true
        if (Test-Preservado $pp.DisplayName) { Write-WOBloqueio "$($pp.DisplayName) (provisionado) está na lista de preservação"; continue }
        # Sem -AllUsers e sem -Force: só a provisão deste pacote da whitelist (regra 5.9)
        [void](Invoke-WOAcao -Descricao "remover provisão: $($pp.PackageName)" -Acao {
            Save-WOEstado -Chave "appx_prov|$($pp.DisplayName)" -Valor ([ordered]@{ Nome = $pp.DisplayName; PackageName = $pp.PackageName; InstallLocation = $pp.InstallLocation })
            Remove-AppxProvisionedPackage -Online -PackageName $pp.PackageName -ErrorAction Stop | Out-Null
        })
    }
    if (-not $achou) { Write-WOInfo 'nenhum pacote da whitelist provisionado' }

    # ========================================================================
    Write-WOEtapa '(c) Lista de preservação: devolver ao usuário o que estiver disponível no disco'
    foreach ($nome in $restaurar) {
        $doUsuario = Get-AppxPackage -Name $nome -ErrorAction SilentlyContinue
        if ($doUsuario) { Write-WOJa "$nome instalado para o usuário"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        $local = Get-AppxPackage -AllUsers -Name $nome -ErrorAction SilentlyContinue | Where-Object { $_.InstallLocation -and (Test-Path -LiteralPath (Join-Path $_.InstallLocation 'AppxManifest.xml')) } | Sort-Object Version -Descending | Select-Object -First 1
        if (-not $local) {
            if ($nome -eq 'Microsoft.XboxGamingOverlay') {
                Write-WOAdiado -Oque 'Reinstalar o Xbox Game Bar (Microsoft.XboxGamingOverlay)' `
                    -PorQue 'Está na lista de preservação (4.1), mas foi removido por um debloat anterior e NÃO existe nenhuma cópia local (nem provisionada). Reinstalar exige baixar da Microsoft Store e aceitar termos — não feito sem você.' `
                    -ComoManual 'Abra a Microsoft Store (restaurada por este módulo) > pesquise "Xbox Game Bar" > Obter. Ou: winget install 9NZKPSTSNW4P --source msstore. Depois: Win+G deve abrir. O Game DVR continua desligado pelo módulo 10.'
            } else { Write-WOAviso "$nome não tem cópia local — reinstalar pela Store" }
            continue
        }
        $manifesto = Join-Path $local.InstallLocation 'AppxManifest.xml'
        [void](Invoke-WOAcao -Descricao "registrar para o usuário (arquivo local, sem download): $($local.PackageFullName)" -Acao {
            Save-WOEstado -Chave "appx_reg|$nome" -Valor ([ordered]@{ Nome = $nome; PackageFullName = $local.PackageFullName; Manifesto = $manifesto })
            Add-AppxPackage -DisableDevelopmentMode -Register $manifesto -ErrorAction Stop
        })
    }

    # ========================================================================
    Write-WOEtapa 'Candidatos que NÃO foram removidos'
    if (Get-AppxPackage -Name 'Microsoft.Paint' -ErrorAction SilentlyContinue) {
        Write-WOAdiado -Oque 'Remover Microsoft.Paint (fora da lista de manter da seção 12.8)' `
            -PorQue 'Remoção é praticamente irreversível sem a Store (o pacote não é provisionado: os arquivos somem) e o ganho é zero — o Paint não roda em segundo plano nem consome CPU. Na dúvida sobre irreversível: caminho conservador (seção 14.5).' `
            -ComoManual 'Configurações > Aplicativos > Aplicativos instalados > Paint > Desinstalar. Para voltar: Microsoft Store > Paint > Obter.'
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
