<#
MÓDULO   : 15_Classico
OBJETIVO : Aparência clássica Windows 9x de forma NATIVA (seção 13.2) — só Registro e APIs do próprio Windows,
           sem programa residente, sem mod/skin por cima.
RISCO    : BAIXO (cosmético; tudo reversível)
REVERSÃO : RB_15_Classico.ps1 (cada valor volta ao lido antes; papel de parede original volta)
IMPACTO  : - Paleta "Windows Padrão" do Win98 (cinza 192, azul-marinho, seleção azul-marinho) em
             HKCU\Control Panel\Colors, aplicada ao vivo com SetSysColors.
           - Área de trabalho verde-azulada sólida (0 128 128), sem papel de parede (o caminho atual fica no estado).
           - Modo CLARO; barras de título na cor de destaque azul-marinho (0,0,128); Iniciar/barra sem destaque.
           - Fontes de janela MS Sans Serif 8 pt (bitmap) sem antisserrilhado (legenda em negrito), barra de título
             de 18 px, menus de 18 px, barras de rolagem de 16 px (WindowMetrics) — valem após SAIR e ENTRAR.
           - Barra de tarefas com botões ROTULADOS (nunca agrupar), como no Win98; Explorador compacto.
           - Ícones Meu Computador, Lixeira, Rede e Meus Documentos visíveis na área de trabalho.
           - Shell Icons: corrige índices trocados por ferramenta anterior (5 e 9) e completa 6, 8 e 10 com os ícones
             Win98 que já estão em %SystemRoot%\Win98Icons (nada é gravado dentro de C:\Windows).
           - Gera o tema nativo "WinOpt Classico 98" (Personalização → Temas) com tudo isso + os SEUS ícones e
             cursores atuais, para reaplicar/alternar com um clique.
           Mantido de propósito: cursores "Need For Speed" (escolha pessoal), animações/transparência/ClearType já
           desligados, barra à esquerda, menu de contexto clássico, sem tela de bloqueio.
           Fase 5 da auditoria (07/10/2026, pesquisa R5 — degrau 0, ainda nativo): ButtonLight 223 e
           GradientInactiveTitle 181; fonte bitmap "MS Sans Serif"; menus 3D e atalhos sublinhados (SPI); Explorer no
           quadro "Windows 10" com barra de status e fita recolhida.
           Esta é a camada NATIVA. Iniciar, barra de tarefas e quadros chanfrados do 98 exigem mods (reforço do Rafael
           de 07/10/2026: "mesmo que precise de mods"): módulos 20_OpenShell, 21_RetroBar e 22_TemaClassico.
TESTE    : Sair e entrar de novo → títulos azul-marinho, fonte 8 pt nítida, botões da barra com texto, ícones Win98
           em Este Computador; OBS, Steam e jogos abrem normalmente; Edge mostra sites com cores normais.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
# APOSENTADO em 29/11/2026 (CLAUDE.md 13.2): a imitação do Windows 97 foi revogada pelo Rafael. Sem -Apply o
# script ainda mostra o que faria; com -Apply ele recusa. Para TIRAR o que restou, use o RB_ deste módulo.
if ($Apply) { Write-Host '[X] Módulo visual aposentado (CLAUDE.md 13.2, 29/11/2026): nada foi alterado. Para desfazer o que restou use o RB_.' -ForegroundColor Red; exit 3 }
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '_lib\Aparencia.psm1') -Force -DisableNameChecking
# Aparência não escreve política (privacidade/update são de outros donos)
Initialize-WinOpt -Modulo '15_Classico' -Apply:$Apply -RegistroProibido @('HKLM:\SOFTWARE\Policies', 'HKCU:\Software\Policies')

$ICO = '%SystemRoot%\Win98Icons\ico'          # biblioteca Win98 que você já tem em C:\Windows\Win98Icons
$icoReal = Join-Path $env:SystemRoot 'Win98Icons\ico'

# Paleta "Windows Padrão" (Windows 98). FONTE ÚNICA: Win97\tema\paleta.json, seção "sistema" (plano da auditoria,
# Fase 5: "todo o resto é GERADO dessa paleta"). ButtonLight 223 e GradientInactiveTitle 181 desde 07/10/2026 — três
# fontes independentes concordam (Wine DefSysColors95, 98.css e o tema "Windows 95-98" do RetroBar); pesquisa R5, 4.2.
$arqPaleta = Join-Path $PSScriptRoot 'Win97\tema\paleta.json'
$paleta = [ordered]@{}
if (Test-Path -LiteralPath $arqPaleta) {
    $pj = [IO.File]::ReadAllText($arqPaleta) | ConvertFrom-Json
    foreach ($p in $pj.sistema.PSObject.Properties) { $paleta[$p.Name] = [string]$p.Value }
}

# LOGFONTW de 92 bytes: altura, largura, escape, orientação, peso (5 x Int32) + 8 bytes + nome (32 WCHAR)
function New-LogFont {
    param([string]$Face, [int]$AlturaPx, [int]$Peso)
    $b = New-Object byte[] 92
    [BitConverter]::GetBytes([int32](-$AlturaPx)).CopyTo($b, 0)
    [BitConverter]::GetBytes([int32]$Peso).CopyTo($b, 16)
    $b[23] = 1    # DEFAULT_CHARSET
    $b[26] = 3    # NONANTIALIASED_QUALITY: pixel nítido, como no Win98 (sem ClearType)
    $b[27] = 0
    $nome = [Text.Encoding]::Unicode.GetBytes($Face)
    [Array]::Copy($nome, 0, $b, 28, [Math]::Min($nome.Length, 62))
    return ,$b
}

try {
    if (-not (Test-Path -LiteralPath $icoReal)) { throw "biblioteca de ícones Win98 não encontrada em $icoReal" }
    # A paleta tem de vir inteira e bem formada: as 31 cores do esquema, cada uma "R G B" de 0 a 255
    if ($paleta.Count -ne 31) { throw ("paleta incompleta em {0}: {1} cores (esperadas 31)" -f $arqPaleta, $paleta.Count) }
    foreach ($k in $paleta.Keys) {
        if ($paleta[$k] -notmatch '^(\d{1,3}) (\d{1,3}) (\d{1,3})$' -or [int]$Matches[1] -gt 255 -or [int]$Matches[2] -gt 255 -or [int]$Matches[3] -gt 255) {
            throw ("cor inválida na paleta: {0} = '{1}'" -f $k, $paleta[$k])
        }
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Paleta Windows 98 (Control Panel\Colors)'
    foreach ($k in $paleta.Keys) { [void](Set-WOReg -Caminho 'HKCU:\Control Panel\Colors' -Nome $k -Tipo String -Valor $paleta[$k] -Motivo 'Windows Padrão (98)') }

    Write-WOEtapa 'Área de trabalho: cor sólida verde-azulada, sem papel de parede'
    [void](Set-WOReg -Caminho 'HKCU:\Control Panel\Desktop' -Nome 'Wallpaper' -Tipo String -Valor '' -Motivo 'fundo sólido 0 128 128 do Win98 (o caminho da foto atual fica no estado para o RB)')

    Write-WOEtapa 'Modo claro + barras de título azul-marinho (destaque nativo do DWM)'
    $PERS = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    [void](Set-WOReg -Caminho $PERS -Nome 'AppsUseLightTheme' -Tipo DWord -Valor 1 -Motivo 'apps em modo claro (Win98 era claro)')
    [void](Set-WOReg -Caminho $PERS -Nome 'SystemUsesLightTheme' -Tipo DWord -Valor 1 -Motivo 'barra/Iniciar em modo claro (cinza)')
    [void](Set-WOReg -Caminho $PERS -Nome 'ColorPrevalence' -Tipo DWord -Valor 0 -Motivo 'Iniciar/barra SEM cor de destaque (no Win98 a barra era cinza)')
    # Valores DWORD em DECIMAL: hexadecimal com sufixo (0x...L) passado como argumento de comando vira TEXTO.
    # 4286578688 = 0xFF800000 | 3288334464 = 0xC4000080 | 4285202432 = 0xFF6B0000
    $DWM = 'HKCU:\Software\Microsoft\Windows\DWM'
    [void](Set-WOReg -Caminho $DWM -Nome 'ColorPrevalence' -Tipo DWord -Valor 1 -Motivo 'cor de destaque nas barras de título e bordas')
    [void](Set-WOReg -Caminho $DWM -Nome 'EnableWindowColorization' -Tipo DWord -Valor 1 -Motivo 'colorização de janelas ligada')
    [void](Set-WOReg -Caminho $DWM -Nome 'AccentColor' -Tipo DWord -Valor 4286578688 -Motivo 'azul-marinho 0,0,128 (formato ABGR)')
    [void](Set-WOReg -Caminho $DWM -Nome 'ColorizationColor' -Tipo DWord -Valor 3288334464 -Motivo 'azul-marinho (formato ARGB)')
    [void](Set-WOReg -Caminho $DWM -Nome 'ColorizationAfterglow' -Tipo DWord -Valor 3288334464 -Motivo 'azul-marinho (brilho)')
    [void](Set-WOReg -Caminho 'HKCU:\Control Panel\Desktop' -Nome 'AutoColorization' -Tipo DWord -Valor 0 -Motivo 'destaque não muda com o fundo')
    $ACC = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
    # 8 tons (R,G,B,0): [3] = destaque (azul-marinho), [4] = tom do Iniciar, [7] = complementar padrão do Windows
    $pal = [int[]]@(0xA6,0xA6,0xE3,0, 0x66,0x66,0xC2,0, 0x33,0x33,0xA3,0, 0x00,0x00,0x80,0, 0x00,0x00,0x6B,0, 0x00,0x00,0x52,0, 0x00,0x00,0x38,0, 0xF7,0x63,0x0C,0)
    [void](Set-WOReg -Caminho $ACC -Nome 'AccentPalette' -Tipo Binary -Valor $pal -Motivo 'paleta de destaque coerente com o azul-marinho (Configurações mostra a cor certa)')
    [void](Set-WOReg -Caminho $ACC -Nome 'AccentColorMenu' -Tipo DWord -Valor 4286578688 -Motivo 'destaque = paleta[3]')
    [void](Set-WOReg -Caminho $ACC -Nome 'StartColorMenu' -Tipo DWord -Valor 4285202432 -Motivo 'tom do Iniciar = paleta[4]')

    Write-WOEtapa 'Fontes e medidas de janela do Win98 (WindowMetrics — valem após sair e entrar)'
    $WM = 'HKCU:\Control Panel\Desktop\WindowMetrics'
    # Fase 5 (07/10/2026): a fonte BITMAP "MS Sans Serif" (SSERIFE.FON, já vem no Windows) dá o pixel exato do 98 com
    # DPI 100% (o desta máquina). Se o DPI subir um dia, voltar à TrueType "Microsoft Sans Serif" (pesquisa R5, 4.3).
    $fn = 'MS Sans Serif'
    [void](Set-WOReg -Caminho $WM -Nome 'CaptionFont'   -Tipo Binary -Valor ([int[]](New-LogFont $fn 11 700)) -Motivo "$fn 8 pt negrito (título)")
    [void](Set-WOReg -Caminho $WM -Nome 'SmCaptionFont' -Tipo Binary -Valor ([int[]](New-LogFont $fn 11 700)) -Motivo "$fn 8 pt negrito (título pequeno)")
    foreach ($f in 'MenuFont', 'StatusFont', 'MessageFont', 'IconFont') {
        [void](Set-WOReg -Caminho $WM -Nome $f -Tipo Binary -Valor ([int[]](New-LogFont $fn 11 400)) -Motivo "$fn 8 pt")
    }
    # Medidas em twips negativos (-15 por pixel): título 18, título pequeno 15, menu 18, rolagem 16
    foreach ($par in @(@('CaptionHeight', '-270'), @('CaptionWidth', '-270'), @('SmCaptionHeight', '-225'), @('SmCaptionWidth', '-225'),
                       @('MenuHeight', '-270'), @('MenuWidth', '-270'), @('ScrollHeight', '-240'), @('ScrollWidth', '-240'))) {
        [void](Set-WOReg -Caminho $WM -Nome $par[0] -Tipo String -Valor $par[1] -Motivo 'medida do Win98')
    }

    Write-WOEtapa 'Barra de tarefas e Explorador'
    $ADV = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    [void](Set-WOReg -Caminho $ADV -Nome 'TaskbarGlomLevel' -Tipo DWord -Valor 2 -Motivo 'nunca agrupar: botões com texto, como no Win98')
    [void](Set-WOReg -Caminho $ADV -Nome 'UseCompactMode' -Tipo DWord -Valor 1 -Motivo 'Explorador compacto (densidade clássica)')

    # Fase 5 (07/10/2026), pesquisa R5 seção 4.4: Explorer no quadro "Windows 10" (fita), sem a barra de comandos do
    # Win11 — nativo, só HKCU, zero processo (método do SwitchExplorer, MIT, usado como referência). As duas chaves com
    # valor padrão VAZIO fazem o Explorer não achar os componentes do quadro novo e usar o antigo. Desfaz: o RB_15
    # apaga o valor e as chaves que o módulo criou. Pode deixar de funcionar numa build futura (por isso a medição).
    Write-WOEtapa 'Explorer no layout clássico: quadro "Windows 10", barra de status, fita recolhida'
    foreach ($clsid in '{2aa9162e-c906-4dd9-ad0b-3d24a8eef5a0}', '{6480100b-5a83-4d1e-9f69-8ae5a88e9a33}') {
        [void](Set-WOReg -Caminho "HKCU:\Software\Classes\CLSID\$clsid\InProcServer32" -Nome '' -Tipo String -Valor '' -Motivo 'Explorer volta ao quadro "Windows 10" (sem a barra de comandos do Win11)')
    }
    [void](Set-WOReg -Caminho $ADV -Nome 'ShowStatusBar' -Tipo DWord -Valor 1 -Motivo 'barra de status no rodapé, como no 98')
    [void](Set-WOReg -Caminho $ADV -Nome 'LaunchTo' -Tipo DWord -Valor 1 -Motivo 'o Explorer abre em "Este Computador" (Meu Computador)')
    [void](Set-WOReg -Caminho 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Ribbon' -Nome 'MinimizedStateTabletModeOff' -Tipo DWord -Valor 1 -Motivo 'fita recolhida (o 98 não tinha fita)')

    # Fase 5 (07/10/2026), pesquisa R5 seção 4.3: efeitos do 98 pela API documentada (SystemParametersInfo), não pelo
    # binário UserPreferencesMask. Menus 3D (FlatMenu desligado — menus planos são do XP) e letras de atalho sempre
    # sublinhadas. O valor lido antes fica no estado ('spi|...') para o RB_15 devolver.
    Write-WOEtapa 'Menus 3D e letras de atalho sublinhadas (efeitos do 98)'
    foreach ($par in @(@('FlatMenu', 0x1022, 0x1023, $false, 'menus 3D do 98 (planos são do XP)'),
                       @('KeyboardCues', 0x100A, 0x100B, $true, 'letras de atalho sempre sublinhadas, como no 98'))) {
        $atualSpi = Get-WOSpiBool -Get $par[1]
        if ($atualSpi -eq $par[3]) { Write-WOJa ("{0} = {1}" -f $par[0], $par[3]); (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        [void](Invoke-WOAcao -Descricao ("{0}: {1} -> {2} | {3}" -f $par[0], $atualSpi, $par[3], $par[4]) -Acao {
            Save-WOEstado -Chave ("spi|{0}" -f $par[0]) -Valor ([ordered]@{ Nome = $par[0]; Get = $par[1]; Set = $par[2]; Valor = $atualSpi })
            Set-WOSpiBool -Set $par[2] -Valor $par[3]
            if ((Get-WOSpiBool -Get $par[1]) -ne $par[3]) { throw 'o valor não mudou' }
        })
    }

    Write-WOEtapa 'Ícones da área de trabalho (Meu Computador, Lixeira, Rede, Meus Documentos)'
    $NSP = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel'
    foreach ($par in @(@('{20D04FE0-3AEA-1069-A2D8-08002B30309D}', 'Meu Computador'), @('{645FF040-5081-101B-9F08-00AA002F954E}', 'Lixeira'),
                       @('{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}', 'Ambiente de Rede'), @('{59031a47-3f72-44a7-89c5-5595fe6b30ee}', 'Meus Documentos'))) {
        [void](Set-WOReg -Caminho $NSP -Nome $par[0] -Tipo DWord -Valor 0 -Motivo "$($par[1]) visível")
    }

    Write-WOEtapa 'Shell Icons (ícones Win98 de pastas/unidades) — corrige índices trocados'
    $SI = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons'
    foreach ($par in @(@('5', 'floppy_drive_5-25', 'disquete 5¼" (estava com o ícone de HD: índice trocado)'), @('6', 'floppy_drive_3-5', 'disquete 3½"'),
                       @('8', 'hard_disk_drive', 'disco rígido (faltava — o HD estava no índice 5)'), @('9', 'network_drive', 'unidade de rede (estava com ícone de disquete)'),
                       @('10', 'network_drive_unavailable', 'unidade de rede desconectada'))) {
        if (-not (Test-Path -LiteralPath (Join-Path $icoReal "$($par[1]).ico"))) { Write-WOAviso "ícone ausente: $($par[1]).ico — índice $($par[0]) não alterado"; continue }
        [void](Set-WOReg -Caminho $SI -Nome $par[0] -Tipo String -Valor "$env:SystemRoot\Win98Icons\ico\$($par[1]).ico,0" -Motivo $par[2])
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Tema nativo "WinOpt Classico 98" (Personalização → Temas)'
    $temaDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Themes'
    $tema = Join-Path $temaDir 'WinOpt Classico 98.theme'
    $origem = Join-Path $temaDir 'Custom.theme'
    $ansi = [Text.Encoding]::GetEncoding(1252)
    # Reaproveita do seu tema atual as seções de ícones (CLSID\...) e de cursores — escolhas suas
    $extras = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $origem) {
        $copiar = $false
        foreach ($l in [IO.File]::ReadAllLines($origem, $ansi)) {
            if ($l -match '^\[(.+)\]$') { $copiar = ($Matches[1] -like 'CLSID\*' -or $Matches[1] -eq 'Control Panel\Cursors') }
            if ($copiar) { $extras.Add($l) }
        }
    }
    $linhas = New-Object System.Collections.Generic.List[string]
    $linhas.Add('; Gerado por WinOptimizador 15_Classico — aparência Windows 98 nativa')
    $linhas.Add('[Theme]'); $linhas.Add('DisplayName=WinOpt Classico 98'); $linhas.Add('ThemeId={6B3A0F5E-98C1-4E2B-9A61-0D57C0A51998}'); $linhas.Add('')
    foreach ($l in $extras) { $linhas.Add($l) }
    $linhas.Add(''); $linhas.Add('[Control Panel\Desktop]'); $linhas.Add('Wallpaper='); $linhas.Add('Pattern='); $linhas.Add('MultimonBackgrounds=0'); $linhas.Add('PicturePosition=0'); $linhas.Add('')
    $linhas.Add('[VisualStyles]'); $linhas.Add('Path=%SystemRoot%\resources\themes\Aero\Aero.msstyles'); $linhas.Add('ColorStyle=NormalColor'); $linhas.Add('Size=NormalSize')
    $linhas.Add('AutoColorization=0'); $linhas.Add('ColorizationColor=0XC4000080'); $linhas.Add('SystemMode=Light'); $linhas.Add('AppMode=Light'); $linhas.Add('VisualStyleVersion=10'); $linhas.Add('')
    $linhas.Add('[boot]'); $linhas.Add('SCRNSAVE.EXE='); $linhas.Add(''); $linhas.Add('[MasterThemeSelector]'); $linhas.Add('MTSM=RJSPBS'); $linhas.Add('')
    $linhas.Add('[Sounds]'); $linhas.Add('SchemeName=@mmres.dll,-800'); $linhas.Add(''); $linhas.Add('[Control Panel\Colors]')
    foreach ($k in $paleta.Keys) { $linhas.Add("$k=$($paleta[$k])") }
    $conteudo = ($linhas -join "`r`n") + "`r`n"
    $igual = (Test-Path -LiteralPath $tema) -and ([IO.File]::ReadAllText($tema, $ansi) -ceq $conteudo)
    if ($igual) { Write-WOJa "tema '$tema' atualizado"; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        [void](Invoke-WOAcao -Descricao "gravar tema nativo $tema (seus ícones e cursores incluídos)" -Acao {
            [void](Backup-WOArquivo -Origem $tema)
            [IO.File]::WriteAllText($tema, $conteudo, $ansi)
        })
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Aplicar ao vivo (cores, fundo, modo claro, ícones) — fontes/medidas após sair e entrar'
    if ((Test-WOApply) -and (Get-WOContexto).Contadores.Aplicadas -gt 0) {
        $r = Update-WOAparenciaAoVivo
        Write-WOInfo ("SetSysColors={0} | papel de parede={1} | cache de ícones={2}" -f $r.Cores, $r.PapelDeParede, $r.CacheIcones)
    } elseif (-not (Test-WOApply) -and (Get-WOContexto).Contadores.Planejadas -gt 0) { Write-WOPlano 'SetSysColors + SystemParametersInfo(papel de parede) + WM_SETTINGCHANGE + ie4uinit -show' }
    else { Write-WOInfo 'nada mudou — aplicação ao vivo desnecessária' }
    Write-WOAviso 'Para o visual completo (fontes 8 pt, títulos de 18 px, botões rotulados): SAIR e ENTRAR de novo na conta.'
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
