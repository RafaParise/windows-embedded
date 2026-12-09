<#
MÓDULO   : 20_OpenShell
OBJETIVO : Menu Iniciar clássico do Windows 9x (uma coluna, faixa lateral vertical, submenus em cascata) com o
           Open-Shell 4.4.198 — Fase 5, degrau 1 (CLAUDE.md 13.2; reforço do Rafael de 07/10/2026: "mesmo que precise
           de mods"; pesquisa R5, seção 1).
RISCO    : MÉDIO — o Open-Shell põe uma DLL dentro do explorer.exe (StartMenuDLL.dll) e fica residente (StartMenu.exe).
           Instala SÓ o recurso StartMenu (sem Classic Explorer, Classic IE e sem o atualizador).
REVERSÃO : RB_20_OpenShell.ps1 (fecha o menu, desinstala pelo MSI e apaga as configurações que este módulo criou)
IMPACTO  : A tecla Windows e o botão Iniciar abrem o menu clássico (o do Win11 fica acessível por Shift+Win/Shift+clique).
           Sem animação, sombra ou vidro; texto sem suavização; sem busca; sem "Windows Update" no menu (9.1).
           Faixa lateral com o texto "Windows 97". Custo: 1 processo residente + 1 DLL no Explorer (medido no TESTE).
TESTE    : Tecla Windows abre o menu de uma coluna com a faixa lateral; Programas/Documentos/Configurações/Localizar/
           Executar/Desligar funcionam. Custo: tasklist /m StartMenuDLL.dll (só explorer.exe); RAM/handles/CPU do
           StartMenu.exe em repouso; nenhum evento 1000 do explorer.exe. Prova de reversão: aplicar → RB_20 → conferir
           desinstalado e sem chaves → aplicar de novo.
FONTE    : https://github.com/Open-Shell/Open-Shell-Menu/releases/tag/v4.4.198 (MIT). SHA-256 do instalador conferido
           com o digest do GitHub (docs\INVENTARIO-FERRAMENTAS.md). Nomes das configurações: SettingsUI.cpp da tag.
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [string]$Instalador = 'C:\Ferramentas\WinOptimizador\OpenShellSetup_4_4_198.exe',
    [string]$Sha256 = 'a4d2d4459de55b5e962ba2a14f7bb794170511649138173dfa72949837b48c3f',
    [string]$TextoFaixa = 'Windows 97'
)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
# APOSENTADO em 29/11/2026 (CLAUDE.md 13.2): a imitação do Windows 97 foi revogada pelo Rafael. Sem -Apply o
# script ainda mostra o que faria; com -Apply ele recusa. Para TIRAR o que restou, use o RB_ deste módulo.
if ($Apply) { Write-Host '[X] Módulo visual aposentado (CLAUDE.md 13.2, 29/11/2026): nada foi alterado. Para desfazer o que restou use o RB_.' -ForegroundColor Red; exit 3 }
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '20_OpenShell' -Apply:$Apply
$ErrorActionPreference = 'Stop'

$pastaProg = Join-Path $env:ProgramFiles 'Open-Shell'
$startMenu = Join-Path $pastaProg 'StartMenu.exe'
$chaveCfg = 'HKCU:\Software\OpenShell'
$script:configMudou = $false   # vira $true quando esta execução importou configuração nova (só então -reloadsettings)
$script:instalouAgora = $false # vira $true quando esta execução instalou o Open-Shell

# Configurações do menu 9x (pesquisa R5, seção 1.2). Tipos conferidos na exportação real do próprio Open-Shell
# (-backup) antes de importar: o módulo só troca os valores, o formato vem do programa.
$alvo = [ordered]@{
    MenuStyle         = 'Classic1'          # estilo Clássico de UMA coluna (95/98)
    SkinC1            = 'Classic skin'      # skin embutida que desenha com as cores do sistema e moldura 3D
    MenuCaption       = $TextoFaixa         # texto da faixa lateral vertical
    MainMenuAnimation = 'None'              # sem animação (mais leve)
    SubMenuAnimation  = 'None'
    MenuShadow        = '0'                 # o 98 não tinha sombra de menu
    EnableGlass       = '0'                 # sem vidro/transparência
    FontSmoothing     = 'None'              # texto sem suavização, como no 98
    SearchBox         = 'Hide'              # o 98 tinha "Localizar" como submenu
    HighlightNew      = '0'                 # sem destaque de programa novo
    CheckWinUpdates   = '0'                 # não consulta o Windows Update para o botão Desligar (9.1)
    WinKey            = 'ClassicMenu'       # tecla Windows abre o menu clássico (README do RetroBar)
    AlignToWorkArea   = '1'                 # alinha à área de trabalho (README do RetroBar)
    EnableStartButton = '0'                 # o botão Iniciar é desenhado pela barra do RetroBar (módulo 21)
}
$opcoesSkin = @('CAPTION=1', 'USER_IMAGE=0', 'USER_NAME=0', 'CENTER_NAME=0', 'SMALL_ICONS=0', 'THICK_BORDER=1', 'SOLID_SELECTION=0')

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE o módulo.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}
function Get-OpenShellInstalado {
    foreach ($r in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*') {
        $e = @(Get-ItemProperty $r -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'Open-Shell*' })
        if ($e.Count) { return $e[0] }
    }
    return $null
}
function Export-OpenShell {
    param([string]$Arquivo)
    $p = Start-Process -FilePath $startMenu -ArgumentList '-backup', ('"{0}"' -f $Arquivo) -Wait -PassThru -WindowStyle Hidden
    if (-not (Test-Path -LiteralPath $Arquivo)) { throw ("StartMenu.exe -backup não gerou {0} (código {1})" -f $Arquivo, $p.ExitCode) }
    return [xml](Get-Content -LiteralPath $Arquivo -Raw -Encoding UTF8)
}
function Get-ValorXml {
    param([xml]$Xml, [string]$Nome)
    $n = $Xml.DocumentElement.SelectSingleNode($Nome)
    if (-not $n) { return $null }
    if ($n.HasAttribute('value')) { return $n.GetAttribute('value') }
    return (@($n.SelectNodes('Line') | ForEach-Object { $_.InnerText }) -join '|')
}

# A chave HKCU\Software\OpenShell pode já existir (sobra de instalação antiga, com valores do usuário). Antes de
# instalar ou importar qualquer coisa, exportar o ramo inteiro para .reg (regra 8) e guardar o caminho no estado:
# é esse arquivo que o RB_20 reimporta, para a volta ser exata. Só na 1ª vez (o estado é gravado uma vez).
function Save-OpenShellRegAntes {
    if (-not (Test-WOApply)) { return }
    if (-not (Test-Path -LiteralPath 'HKCU:\Software\OpenShell')) { return }
    if ($null -ne (Get-WOEstadoItem -Chave 'openshell|reg_antes')) { return }
    $dir = Join-Path (Get-WORaiz) '_baseline\registro'
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $arq = Join-Path $dir ('openshell_antes_L09_{0}.reg' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    if (Test-WOTemReparse -Caminho $arq) { throw "$arq passa por junção/link: recusado para processo elevado" }
    $s = & reg.exe export ($chaveCfg -replace ":", "") $arq /y 2>&1
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $arq)) { throw ("reg export de {0} falhou: {1}" -f $chaveCfg, ($s -join ' ')) }
    # SHA-256 anotado na exportação: o RB_20 só reimporta se o arquivo continuar igual (revisão de segurança de 08/10)
    $hReg = (Get-FileHash -LiteralPath $arq -Algorithm SHA256).Hash.ToLowerInvariant()
    Save-WOEstado -Chave 'openshell|reg_antes' -Valor ([ordered]@{ Arquivo = $arq; Sha256 = $hReg })
    Write-WOInfo ("configuração anterior do Open-Shell exportada: {0}" -f $arq)
}

# O módulo roda ELEVADO, mas o menu NÃO pode herdar a elevação: tudo que ele abrisse rodaria como administrador
# (e o Explorer/UWP estranham processo elevado). Inicia pela mesma via do 21: uma tarefa agendada com RunLevel
# Limited na sessão do usuário — temporária aqui, porque nos próximos logons quem inicia é a entrada Run do instalador.
function Start-OpenShellSemElevacao {
    $pasta = '\WinOptimizador\'; $nome = 'OpenShell - iniciar (temporaria)'
    $usuario = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $acao = New-ScheduledTaskAction -Execute $startMenu -Argument '-autorun'
    $quem = New-ScheduledTaskPrincipal -UserId $usuario -LogonType Interactive -RunLevel Limited
    Register-ScheduledTask -TaskPath $pasta -TaskName $nome -Action $acao -Principal $quem -Force -ErrorAction Stop | Out-Null
    try {
        Start-ScheduledTask -TaskPath $pasta -TaskName $nome -ErrorAction Stop
        $limite = (Get-Date).AddSeconds(15)
        while (-not @(Get-Process StartMenu -ErrorAction SilentlyContinue).Count -and (Get-Date) -lt $limite) { Start-Sleep -Milliseconds 500 }
    } finally {
        Unregister-ScheduledTask -TaskPath $pasta -TaskName $nome -Confirm:$false -ErrorAction SilentlyContinue
        if (Get-ScheduledTask -TaskPath $pasta -TaskName $nome -ErrorAction SilentlyContinue) {
            Write-WOAviso "a tarefa temporária $pasta$nome não foi apagada (sem gatilho: nunca roda sozinha) — apagar à mão no Agendador"
        }
    }
    Start-Sleep -Seconds 2
    $proc = @(Get-Process StartMenu -ErrorAction SilentlyContinue)
    if (-not $proc.Count) { throw 'StartMenu.exe não ficou rodando' }
}

try {
    if (-not [Environment]::Is64BitProcess) { throw 'rode no PowerShell 5.1 de 64 bits' }
    Save-OpenShellRegAntes
    Write-WOEtapa 'Open-Shell instalado?'
    $inst = Get-OpenShellInstalado
    if ($inst) { Write-WOJa ("Open-Shell instalado: {0} {1}" -f $inst.DisplayName, $inst.DisplayVersion); (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        if (-not (Test-Path -LiteralPath $Instalador)) { throw "instalador não encontrado: $Instalador" }
        $h = (Get-FileHash -LiteralPath $Instalador -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
        Write-WOInfo ("SHA-256 do instalador: {0} (esperado {1})" -f $h, $Sha256)
        if ($h -ne $Sha256) { throw 'SHA-256 do instalador NÃO confere com o digest oficial do GitHub — nada foi feito' }
        # Estado: não estava instalado (o RB_20 desinstala); a chave de configurações não existia (o RB apaga)
        Save-WOEstado -Chave 'openshell|instalacao' -Valor ([ordered]@{ Instalado = $false; ConfigExistia = [bool](Test-Path -LiteralPath $chaveCfg) })
        Invoke-Etapa "ponto de restauração 'AUDITORIA-L09' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-L09' }
        $logMsi = Join-Path (Get-WOContexto).DirLogs ('20_OpenShell_msi_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        Invoke-Etapa ("instalar SÓ o menu Iniciar (/qn ADDLOCAL=StartMenu — sem Classic Explorer, Classic IE e atualizador); log {0}" -f (Split-Path $logMsi -Leaf)) {
            # Segurança (revisão automática e revisão independente de 08/10/2026):
            #  1) C:\Ferramentas é gravável pelo usuário comum → o processo ELEVADO usa uma CÓPIA do instalador em pasta só
            #     de administradores, com o SHA-256 conferido DEPOIS de copiar ("toctou-elevated-exec").
            #  2) Rodando "normal", o instalador extrai o MSI em %ALLUSERSPROFILE% (C:\ProgramData, onde Usuários criam
            #     arquivos) e o msiexec instala DALI como SISTEMA, deixando essa pasta como fonte de reparo (achado S1).
            #     Por isso: "extract64 /qn" com a pasta de trabalho PROTEGIDA (Setup.cpp da tag 4.4.198 grava o MSI na
            #     pasta atual) e "msiexec /i" desse MSI. O MSI fica lá enquanto o Open-Shell estiver instalado (é a fonte
            #     de reparo); o RB_20 apaga depois de desinstalar.
            $pastaMsi = Join-Path $env:ProgramData 'WinOptimizador\openshell'
            Save-WOEstado -Chave 'openshell|msi' -Valor ([ordered]@{ Pasta = $pastaMsi; PastaExistia = [bool](Test-Path -LiteralPath $pastaMsi) })
            [void](Initialize-WOPastaProtegida -Caminho (Split-Path $pastaMsi -Parent))
            [void](Initialize-WOPastaProtegida -Caminho $pastaMsi)
            $copia = Copy-WOVerificado -Origem $Instalador -Sha256 $Sha256
            try {
                $x = Start-Process -FilePath $copia.Arquivo -ArgumentList 'extract64', '/qn' -WorkingDirectory $pastaMsi -Wait -PassThru
            } finally { Remove-WOVerificado -Copia $copia }
            $msi = Join-Path $pastaMsi 'OpenShellSetup64_4_4_198.msi'
            if ($x.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $msi)) { throw ("extract64 terminou com {0} e o MSI não apareceu em {1}" -f $x.ExitCode, $pastaMsi) }
            $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList '/i', ('"{0}"' -f $msi), '/qn', '/norestart', 'ADDLOCAL=StartMenu', ('/l*v "{0}"' -f $logMsi) -WorkingDirectory $pastaMsi -Wait -PassThru
            if ($p.ExitCode -notin 0, 3010) { throw ("msiexec terminou com {0} (ver {1})" -f $p.ExitCode, $logMsi) }
            if (-not (Test-Path -LiteralPath $startMenu)) { throw "StartMenu.exe não apareceu em $pastaProg" }
        }
        $script:instalouAgora = $true   # o instalador (elevado) pode ter deixado um StartMenu.exe elevado rodando
    }

    Write-WOEtapa 'Configuração do menu 9x (exportar → trocar valores → importar → conferir)'
    if (-not (Test-WOApply) -and -not (Test-Path -LiteralPath $startMenu)) {
        Write-WOPlano ("configurar: {0}; SkinOptionsC1 = {1}" -f (($alvo.Keys | ForEach-Object { "$_=$($alvo[$_])" }) -join ', '), ($opcoesSkin -join ','))
        (Get-WOContexto).Contadores.Planejadas++
    } else {
        # Em DryRun a exportação vai para a pasta temporária e é apagada logo depois (DryRun sem efeito colateral)
        $dirExp = if (Test-WOApply) { (Get-WOContexto).DirLogs } else { $env:TEMP }
        $tmp = Join-Path $dirExp ('20_OpenShell_atual_{0}.xml' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        $xml = Export-OpenShell -Arquivo $tmp
        if (-not (Test-WOApply)) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        $dif = @()
        foreach ($k in $alvo.Keys) { if ((Get-ValorXml -Xml $xml -Nome $k) -ne $alvo[$k]) { $dif += $k } }
        if ((Get-ValorXml -Xml $xml -Nome 'SkinOptionsC1') -ne ($opcoesSkin -join '|')) { $dif += 'SkinOptionsC1' }
        if (-not $dif.Count) { Write-WOJa 'menu já configurado no estilo 9x'; (Get-WOContexto).Contadores.JaNoAlvo++ }
        else {
            Write-WOInfo ("a mudar: {0}" -f ($dif -join ', '))
            $novo = Join-Path (Get-WORaiz) 'Win97\tema\openshell_startmenu.xml'
            Invoke-Etapa ("gerar {0} a partir da exportação do próprio Open-Shell e importar (StartMenu.exe -xml)" -f (Split-Path $novo -Leaf)) {
                Save-WOEstado -Chave 'openshell|config_antes' -Valor ([ordered]@{ Arquivo = $tmp })
                $raizXml = $xml.DocumentElement
                foreach ($k in $alvo.Keys) {
                    $n = $raizXml.SelectSingleNode($k)
                    if (-not $n) { $n = $xml.CreateElement($k); [void]$raizXml.AppendChild($n) }
                    $n.RemoveAll(); $n.SetAttribute('value', $alvo[$k])
                }
                $n = $raizXml.SelectSingleNode('SkinOptionsC1')
                if (-not $n) { $n = $xml.CreateElement('SkinOptionsC1'); [void]$raizXml.AppendChild($n) }
                $n.RemoveAll()
                foreach ($o in $opcoesSkin) { $l = $xml.CreateElement('Line'); $l.InnerText = $o; [void]$n.AppendChild($l) }
                New-Item -ItemType Directory -Force -Path (Split-Path $novo -Parent) | Out-Null
                $xml.Save($novo)
                $p = Start-Process -FilePath $startMenu -ArgumentList '-xml', ('"{0}"' -f $novo) -Wait -PassThru -WindowStyle Hidden
                $conf = Export-OpenShell -Arquivo ($tmp -replace '_atual_', '_depois_')
                $falta = @($alvo.Keys | Where-Object { (Get-ValorXml -Xml $conf -Nome $_) -ne $alvo[$_] })
                if ((Get-ValorXml -Xml $conf -Nome 'SkinOptionsC1') -ne ($opcoesSkin -join '|')) { $falta += 'SkinOptionsC1' }
                if ($falta.Count) { throw ("depois de importar, ainda diferem: {0} (código do -xml: {1})" -f ($falta -join ', '), $p.ExitCode) }
                $script:configMudou = $true
            }
        }
    }

    Write-WOEtapa 'Menu em execução'
    if (Test-WOApply) {
        # Revisão O2: se o instalador acabou de rodar e deixou o menu ativo, esse processo herdou a elevação dele.
        # Fecha (-exit) para subir de novo SEM elevação pela tarefa Limited logo abaixo.
        if ($script:instalouAgora -and @(Get-Process StartMenu -ErrorAction SilentlyContinue).Count) {
            Invoke-Etapa 'fechar o menu que o instalador deixou rodando (elevado) para reabrir sem elevação' {
                Start-Process -FilePath $startMenu -ArgumentList '-exit' -Wait -WindowStyle Hidden
                $limite = (Get-Date).AddSeconds(10)
                while (@(Get-Process StartMenu -ErrorAction SilentlyContinue).Count -and (Get-Date) -lt $limite) { Start-Sleep -Milliseconds 500 }
                # Visto em 08/10/2026 18:57: logo depois do msiexec, o -exit às vezes não fecha (o menu ainda está
                # iniciando). É o processo que o instalador ACABOU de abrir, elevado: encerrar à força é seguro.
                if (@(Get-Process StartMenu -ErrorAction SilentlyContinue).Count) {
                    Get-Process StartMenu -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction Stop
                    Start-Sleep -Seconds 2
                }
                if (@(Get-Process StartMenu -ErrorAction SilentlyContinue).Count) { throw 'o StartMenu.exe não fechou (nem com -exit nem à força)' }
            }
        }
        if (-not @(Get-Process StartMenu -ErrorAction SilentlyContinue).Count) {
            Invoke-Etapa 'iniciar o menu nesta sessão SEM elevação (tarefa temporária Limited; nas próximas, a entrada Run do instalador)' {
                Start-OpenShellSemElevacao
            }
        } elseif ($script:configMudou) {
            [void](Invoke-WOAcao -Descricao 'reler as configurações no menu em execução (StartMenu.exe -reloadsettings)' -Acao { Start-Process -FilePath $startMenu -ArgumentList '-reloadsettings' -Wait -WindowStyle Hidden })
        } else { Write-WOJa 'menu rodando com a configuração 9x'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    } elseif (@(Get-Process StartMenu -ErrorAction SilentlyContinue).Count) { Write-WOJa 'menu rodando'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else { Write-WOPlano 'iniciar StartMenu.exe -autorun sem elevação (ou -reloadsettings, se a configuração mudar com ele rodando)'; (Get-WOContexto).Contadores.Planejadas++ }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
