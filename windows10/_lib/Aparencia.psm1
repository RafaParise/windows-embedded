<#
BIBLIOTECA : Aparencia.psm1 — aplica AO VIVO, de forma nativa (user32), o que o Registro de aparência diz.
USO        : 15_Classico e RB_15_Classico chamam Update-WOAparenciaAoVivo DEPOIS de gravar o Registro.
NOTA       : não grava nada no Registro por conta própria (quem grava é o módulo, com estado para rollback).
             SetSysColors aplica as cores na sessão; SystemParametersInfo aplica o papel de parede; o aviso
             WM_SETTINGCHANGE faz o shell reler tema claro/escuro, cor de destaque e barra de tarefas.
             Fontes/tamanhos de janela (WindowMetrics) só valem por completo depois de sair e entrar de novo.
#>

if (-not ('WinOpt.User32' -as [type])) {
    Add-Type -Namespace WinOpt -Name User32 -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true)]
public static extern bool SetSysColors(int cElements, int[] lpaElements, int[] lpaRgbValues);
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, string pvParam, uint fWinIni);
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
}

# Índice COLOR_* do user32 para cada nome de HKCU\Control Panel\Colors
$script:IndiceCor = [ordered]@{
    Scrollbar = 0; Background = 1; ActiveTitle = 2; InactiveTitle = 3; Menu = 4; Window = 5; WindowFrame = 6; MenuText = 7
    WindowText = 8; TitleText = 9; ActiveBorder = 10; InactiveBorder = 11; AppWorkspace = 12; Hilight = 13; HilightText = 14
    ButtonFace = 15; ButtonShadow = 16; GrayText = 17; ButtonText = 18; InactiveTitleText = 19; ButtonHilight = 20
    ButtonDkShadow = 21; ButtonLight = 22; InfoText = 23; InfoWindow = 24; HotTrackingColor = 26; GradientActiveTitle = 27
    GradientInactiveTitle = 28; MenuHilight = 29; MenuBar = 30
}

function Update-WOAparenciaAoVivo {
    [CmdletBinding()]
    param()
    $res = [ordered]@{}
    # 1) cores do sistema (lidas do Registro — a fonte de verdade é o que o módulo gravou)
    $cores = Get-ItemProperty -Path 'HKCU:\Control Panel\Colors'
    $idx = New-Object System.Collections.Generic.List[int]; $rgb = New-Object System.Collections.Generic.List[int]
    foreach ($n in $script:IndiceCor.Keys) {
        $v = $cores.$n
        if ($v -match '^\s*(\d+)\s+(\d+)\s+(\d+)\s*$') {
            $idx.Add($script:IndiceCor[$n]); $rgb.Add([int]$Matches[1] -bor ([int]$Matches[2] -shl 8) -bor ([int]$Matches[3] -shl 16))
        }
    }
    $res.Cores = [WinOpt.User32]::SetSysColors($idx.Count, $idx.ToArray(), $rgb.ToArray())
    # 2) papel de parede (vazio = só a cor de fundo); SPIF_UPDATEINIFILE | SPIF_SENDCHANGE = 3
    $wp = (Get-ItemProperty -Path 'HKCU:\Control Panel\Desktop').Wallpaper
    $res.PapelDeParede = [WinOpt.User32]::SystemParametersInfo(0x0014, 0, [string]$wp, 3)
    # 3) avisa o shell: tema claro/escuro, destaque e barra de tarefas (SMTO_ABORTIFHUNG = 2, 5 s)
    $r = [UIntPtr]::Zero
    foreach ($area in 'ImmersiveColorSet', 'WindowsThemeElement', 'TraySettings', 'Environment') {
        [void][WinOpt.User32]::SendMessageTimeout([IntPtr]0xffff, 0x001A, [UIntPtr]::Zero, $area, 2, 5000, [ref]$r)
    }
    # 4) cache de ícones (Shell Icons / DefaultIcon) relido sem reiniciar o Explorer
    $ie = Join-Path $env:SystemRoot 'System32\ie4uinit.exe'
    if (Test-Path -LiteralPath $ie) { & $ie -show 2>&1 | Out-Null; $res.CacheIcones = $true }
    return [pscustomobject]$res
}

# ----------------------------------------------------------------------------
# Efeitos de interface BOOLEANOS por SystemParametersInfo (Fase 5, 07/10/2026). A pesquisa R5 recomenda usar a API
# documentada (SPIF_UPDATEINIFILE | SPIF_SENDCHANGE = 3) e NÃO editar o binário UserPreferencesMask à mão.
# Ex.: SPI_GETFLATMENU 0x1022 / SPI_SETFLATMENU 0x1023; SPI_GETKEYBOARDCUES 0x100A / SPI_SETKEYBOARDCUES 0x100B.
# GET: pvParam = ponteiro para BOOL. SET: o BOOL vai NO PRÓPRIO pvParam (não é ponteiro), uiParam = 0.
# ----------------------------------------------------------------------------
if (-not ('WinOpt.Spi' -as [type])) {
    Add-Type -Namespace WinOpt -Name Spi -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true)]
public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, ref int pvParam, uint fWinIni);
[DllImport("user32.dll", SetLastError = true)]
public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
'@
}

function Get-WOSpiBool {
    param([Parameter(Mandatory)][uint32]$Get)
    $v = 0
    if (-not [WinOpt.Spi]::SystemParametersInfo($Get, 0, [ref]$v, 0)) { throw ("SystemParametersInfo(0x{0:X4}) falhou: erro {1}" -f $Get, [Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
    return [bool]$v
}

function Set-WOSpiBool {
    param([Parameter(Mandatory)][uint32]$Set, [Parameter(Mandatory)][bool]$Valor)
    $p = if ($Valor) { [IntPtr]1 } else { [IntPtr]::Zero }
    if (-not [WinOpt.Spi]::SystemParametersInfo($Set, 0, $p, 3)) { throw ("SystemParametersInfo(0x{0:X4}) falhou: erro {1}" -f $Set, [Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
}

Export-ModuleMember -Function Update-WOAparenciaAoVivo, Get-WOSpiBool, Set-WOSpiBool
