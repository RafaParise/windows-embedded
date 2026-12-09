<#
MÓDULO   : 26_ExplorerClassico
OBJETIVO : Explorer no layout do Windows 98 com o recurso "Classic Explorer" do Open-Shell 4.4.198 (já instalado pelo
           módulo 20): barra de botões grandes com texto (Acima | Recortar, Copiar, Colar | Desfazer | Excluir,
           Propriedades | Modos de exibição), endereço sem "migalhas" (caminho como no 98), sem caixa de pesquisa,
           barra de status do 98 (objetos, espaço livre, zona "Meu Computador") em MS Sans Serif 8.
RISCO    : MÉDIO — o Classic Explorer põe uma DLL (extensão do Explorer) em cada janela do Explorer. Instalação pelo
           próprio MSI do Open-Shell, a partir da cópia protegida (fonte de reparo do módulo 20).
REVERSÃO : RB_26_ExplorerClassico.ps1 (tira o recurso pelo MSI e devolve cada configuração ao valor de antes)
IMPACTO  : Janelas NOVAS do Explorer abrem com a barra clássica e a barra de status do 98 (as já abertas não mudam).
           Limites do Windows 8+ (código do Open-Shell, SettingsUI.cpp da tag 4.4.198): sem a janela de cópia clássica,
           sem caminho/ícone no título e a árvore "XP clássica" não existe — fica "XP simples".
TESTE    : Abrir o Explorer: barra com Acima/Recortar/Copiar/Colar/Desfazer/Excluir/Propriedades/Modos de exibição;
           endereço com o caminho completo; barra de status com espaço livre; sem caixa de pesquisa; nenhum evento de
           falha do explorer.exe.
FONTE    : Open-Shell-Menu v4.4.198, Src/ClassicExplorer/SettingsUI.cpp (nomes e padrões das configurações;
           g_StdCommands para comandos, rótulos "$Toolbar.*" e ícones). Recursos do MSI: OpenShell, StartMenu, Update,
           ClassicExplorer, ClassicIE (lidos do produto instalado). Os ícones do 98 para a barra não estão em
           C:\Windows\Win98Icons — ficam os do Open-Shell até o Rafael fornecer os do 98.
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
Initialize-WinOpt -Modulo '26_ExplorerClassico' -Apply:$Apply -RegistroProibido @('HKLM:\', 'HKCU:\Software\Policies')
$ErrorActionPreference = 'Stop'

$codigoProduto = '{E7FAF594-3859-4121-9030-EDB2880E562F}'                # Open-Shell 4.4.198 (módulo 20)
$pastaMsi = Join-Path $env:ProgramData 'WinOptimizador\openshell'          # fonte de reparo protegida (módulo 20)
$CE = 'HKCU:\Software\OpenShell\ClassicExplorer'
$CES = "$CE\Settings"
# Barra de botões do 98 (formato ToolbarItems do Open-Shell: 1ª linha "Items=..."; depois <Item>.<Chave>=valor).
# Rótulos "$Toolbar.*" vêm traduzidos do próprio Open-Shell (idioma pt-BR); ícones = padrão de g_StdCommands.
$barra98 = @(
    'Items=UpItem, SEPARATOR, CutItem, CopyItem, PasteItem, SEPARATOR, UndoItem, SEPARATOR, DeleteItem, PropertiesItem, SEPARATOR, ViewsItem',
    'UpItem.Command=up', 'UpItem.Tip=$Toolbar.GoUp', 'UpItem.Label=$Toolbar.GoUp', 'UpItem.Icon=,2', 'UpItem.IconDisabled=,3',
    'CutItem.Command=cut', 'CutItem.Tip=$Toolbar.Cut', 'CutItem.Label=$Toolbar.Cut', 'CutItem.Icon=shell32.dll,16762',
    'CopyItem.Command=copy', 'CopyItem.Tip=$Toolbar.Copy', 'CopyItem.Label=$Toolbar.Copy', 'CopyItem.Icon=shell32.dll,243',
    'PasteItem.Command=paste', 'PasteItem.Tip=$Toolbar.Paste', 'PasteItem.Label=$Toolbar.Paste', 'PasteItem.Icon=shell32.dll,16763',
    'UndoItem.Command=undo', 'UndoItem.Tip=$Toolbar.Undo', 'UndoItem.Label=$Toolbar.Undo', 'UndoItem.Icon=imageres.dll,5315',
    'DeleteItem.Command=delete', 'DeleteItem.Tip=$Toolbar.Delete', 'DeleteItem.Label=$Toolbar.Delete', 'DeleteItem.Icon=shell32.dll,240',
    'PropertiesItem.Command=properties', 'PropertiesItem.Tip=$Toolbar.Properties', 'PropertiesItem.Label=$Toolbar.Properties', 'PropertiesItem.Icon=shell32.dll,253',
    'ViewsItem.Command=viewdetails', 'ViewsItem.Tip=Modos de exibição', 'ViewsItem.Label=Modos de exibição', 'ViewsItem.Icon=shell32.dll,62998',
    'ViewsItem.Items=Icons3Item, Icons1Item, ListItem, DetailsItem',
    'Icons3Item.Command=viewicons_large', 'Icons3Item.Label=$Toolbar.Large', 'Icons3Item.Icon=shell32.dll,63008',
    'Icons1Item.Command=viewicons_small', 'Icons1Item.Label=$Toolbar.Small', 'Icons1Item.Icon=shell32.dll,63010',
    'ListItem.Command=viewlist', 'ListItem.Label=$Toolbar.List', 'ListItem.Icon=shell32.dll,63000',
    'DetailsItem.Command=viewdetails', 'DetailsItem.Label=$Toolbar.Details', 'DetailsItem.Icon=shell32.dll,62998'
)
$alvo = @(
    @('DisableBreadcrumbs', 'DWord', 1, 'endereço com o caminho completo, como no 98 (sem "migalhas")'),
    @('HideSearch', 'DWord', 1, 'o Explorer do 98 não tinha caixa de pesquisa'),
    @('TreeStyle', 'String', 'XPSimple', 'árvore de pastas clássica possível no Windows 10+ (a "XP clássica" o Open-Shell esconde)'),
    @('UseBigButtons', 'DWord', 1, 'botões grandes, como os "Botões padrão" do 98'),
    @('ToolbarListMode', 'DWord', 0, 'texto EMBAIXO do ícone, como no 98'),
    @('ShowStatusBar', 'DWord', 1, 'barra de status do 98'),
    @('ShowFreeSpace2', 'DWord', 1, 'espaço livre na barra de status'),
    @('ShowZone', 'DWord', 1, 'zona ("Meu Computador") à direita, como no 98'),
    @('ShowInfoTip2', 'DWord', 1, 'descrição do item selecionado na barra de status'),
    @('StatusBarFont', 'String', 'MS Sans Serif, normal, 8', 'fonte do 98 (o padrão do Open-Shell é Segoe UI 9)'),
    @('ToolbarItems', 'MultiString', $barra98, 'barra de botões do Explorer do 98')
)

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE o módulo.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}
function Get-EstadoRecurso([string]$f) { try { $i = New-Object -ComObject WindowsInstaller.Installer; return [int]$i.FeatureState($codigoProduto, $f) } catch { return -99 } }

try {
    Write-WOEtapa 'Pré-requisito: Open-Shell do módulo 20 (com a fonte de reparo protegida)'
    if ((Get-EstadoRecurso 'StartMenu') -ne 3) { throw 'o Open-Shell (módulo 20) não está instalado: rode o 20_OpenShell antes' }
    if (-not (Test-Path -LiteralPath (Join-Path $pastaMsi 'OpenShellSetup64_4_4_198.msi'))) { throw "fonte de reparo protegida ausente em $pastaMsi (reinstale pelo módulo 20)" }

    $mudaRecurso = (Get-EstadoRecurso 'ClassicExplorer') -ne 3
    $mudaCfg = @($alvo | Where-Object { $a = Get-WOReg -Caminho $CES -Nome $_[0]; -not ($a.Existe -and $a.Tipo -eq $_[1] -and (Test-WORegIgual $a.Valor $_[2] $_[1])) }).Count
    if ($mudaRecurso -or $mudaCfg) {
        Write-WOEtapa 'Proteção antes de mudar (regra 8)'
        Invoke-Etapa "ponto de restauração 'AUDITORIA-L14' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-L14' }
        $arq = Join-Path $PSScriptRoot ('_baseline\registro\classicexplorer_antes_L14_{0}.reg' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        Invoke-Etapa ("exportar HKCU\Software\OpenShell\ClassicExplorer para {0}" -f (Split-Path $arq -Leaf)) {
            if (Test-WOTemReparse -Caminho $arq) { throw "$arq passa por junção/link" }
            $s = & reg.exe export 'HKCU\Software\OpenShell\ClassicExplorer' $arq /y 2>&1
            if ($LASTEXITCODE -ne 0) { throw ("reg export falhou: {0}" -f ($s -join ' ')) }
        }
    }

    Write-WOEtapa 'Recurso Classic Explorer (pelo MSI do Open-Shell)'
    if (-not $mudaRecurso) { Write-WOJa 'Classic Explorer instalado'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        $logMsi = Join-Path (Get-WOContexto).DirLogs ('26_ExplorerClassico_msi_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        Invoke-Etapa ("adicionar o recurso ClassicExplorer (msiexec /i {0} ADDLOCAL=ClassicExplorer /qn); log {1}" -f $codigoProduto, (Split-Path $logMsi -Leaf)) {
            Save-WOEstado -Chave 'openshell|classicexplorer' -Valor ([ordered]@{ Instalado = $false })
            $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList '/i', $codigoProduto, 'ADDLOCAL=ClassicExplorer', '/qn', '/norestart', ('/l*v "{0}"' -f $logMsi) -WorkingDirectory $pastaMsi -Wait -PassThru
            if ($p.ExitCode -notin 0, 3010) { throw ("msiexec terminou com {0} (ver {1})" -f $p.ExitCode, $logMsi) }
            if ((Get-EstadoRecurso 'ClassicExplorer') -ne 3) { throw 'o recurso ClassicExplorer não ficou instalado' }
        }
    }

    Write-WOEtapa 'Configurações do Explorer do 98 (HKCU\Software\OpenShell\ClassicExplorer\Settings)'
    foreach ($a in $alvo) { [void](Set-WOReg -Caminho $CES -Nome $a[0] -Tipo $a[1] -Valor $a[2] -Motivo $a[3]) }
    # A barra só aparece sozinha na 1ª janela se "ShowedToolbar" não estiver marcado (sobra de instalação antiga = 1)
    [void](Set-WOReg -Caminho $CE -Nome 'ShowedToolbar' -Tipo DWord -Valor 0 -Motivo 'a barra clássica aparece sozinha na próxima janela do Explorer')
    if (Test-WOApply) { Write-WOAviso 'Feche e abra o Explorer: as janelas NOVAS vêm com a barra e a barra de status do 98.' }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
