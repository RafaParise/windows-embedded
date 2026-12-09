<#
MÓDULO   : 23_Logon
OBJETIVO : Tela de entrada (logon) do Windows em cor sólida verde-azulada (#008080, a área de trabalho do 98), sem
           tela de bloqueio e sem desfoque — só por POLÍTICAS OFICIAIS (Fase 5, camada 1 do plano da auditoria).
RISCO    : BAIXO — 2 valores de política novos + 1 imagem gerada pelo projeto; nada em C:\Windows; zero processo.
REVERSÃO : RB_23_Logon.ps1 (apaga os valores que este módulo criou e a imagem/pasta que ele gerou)
IMPACTO  : No logon e no Win+L aparece o fundo verde-azulado sólido em vez de foto. A Personalização → Tela de bloqueio
           passa a dizer "gerenciado pela organização" (é a política). Nada muda em jogo, gravação ou rede.
           Já estavam no alvo antes deste módulo (ficam registrados como dele, sem mudança): NoLockScreen=1 (sem tela de
           bloqueio, direto na senha) e DisableAcrylicBackgroundOnLogon=1 (sem desfoque — menos trabalho de GPU).
TESTE    : Win+L → fundo verde-azulado liso, caixa de senha normal; entrar com a senha/PIN funciona.
FONTE    : ADMX desta máquina (C:\Windows\PolicyDefinitions): ControlPanelDisplay.admx — CPL_Personalization_NoLockScreen
           (valor NoLockScreen) e CPL_Personalization_ForceDefaultLockScreen (LockScreenImage +
           LockScreenOverlaysDisabled), em Software\Policies\Microsoft\Windows\Personalization; Logon.admx —
           DisableAcrylicBackgroundOnLogon (Software\Policies\Microsoft\Windows\System). A Microsoft documenta que
           ForceDefaultLockScreen só vale em Enterprise/Education/Server (esta é Enterprise; IoT Enterprise também).
           Pesquisa R5, seção 4.5. A cor vem da paleta única Win97\tema\paleta.json ("Background").
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    # Fora de C:\Windows (nada de ACL de sistema) e fora da pasta do projeto (que é gravável pelo usuário e tem
    # exclusão do Defender): criada pelo administrador em ProgramData, o usuário comum só LÊ o arquivo.
    [string]$Imagem = (Join-Path $env:ProgramData 'WinOptimizador\logon_9x.png')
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
Initialize-WinOpt -Modulo '23_Logon' -Apply:$Apply
$ErrorActionPreference = 'Stop'

$PERS = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization'
$SIS  = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'
$pastaImg = Split-Path $Imagem -Parent

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE o módulo.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}

# Gera o PNG de cor sólida no tamanho da tela principal (mínimo 1024x768). Ativo ORIGINAL do projeto (só uma cor).
function New-ImagemSolida {
    param([string]$Destino, [int]$R, [int]$G, [int]$B)
    Add-Type -AssemblyName System.Drawing, System.Windows.Forms
    $tela = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $l = [Math]::Max(1024, $tela.Width); $a = [Math]::Max(768, $tela.Height)
    $bmp = New-Object System.Drawing.Bitmap $l, $a
    try {
        $g2 = [System.Drawing.Graphics]::FromImage($bmp)
        try { $g2.Clear([System.Drawing.Color]::FromArgb(255, $R, $G, $B)) } finally { $g2.Dispose() }
        $bmp.Save($Destino, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally { $bmp.Dispose() }
}

# A imagem atual "serve" se existir, for PNG legível e tiver a cor certa nos cantos e no centro (comparar hash não
# serve: o tamanho acompanha a tela).
function Test-ImagemOk {
    param([string]$Caminho, [int]$R, [int]$G, [int]$B)
    if (-not (Test-Path -LiteralPath $Caminho)) { return $false }
    Add-Type -AssemblyName System.Drawing
    try {
        $img = New-Object System.Drawing.Bitmap $Caminho
        try {
            foreach ($p in @(@(0, 0), @(($img.Width - 1), 0), @(0, ($img.Height - 1)), @(($img.Width - 1), ($img.Height - 1)), @([int]($img.Width / 2), [int]($img.Height / 2)))) {
                $c = $img.GetPixel($p[0], $p[1])
                if ($c.R -ne $R -or $c.G -ne $G -or $c.B -ne $B) { return $false }
            }
            return $true
        } finally { $img.Dispose() }
    } catch { return $false }
}

try {
    Write-WOEtapa 'Cor do fundo (paleta única do tema)'
    $arqPaleta = Join-Path $PSScriptRoot 'Win97\tema\paleta.json'
    if (-not (Test-Path -LiteralPath $arqPaleta)) { throw "paleta não encontrada: $arqPaleta" }
    $fundo = [string]([IO.File]::ReadAllText($arqPaleta) | ConvertFrom-Json).sistema.Background
    if ($fundo -notmatch '^(\d{1,3}) (\d{1,3}) (\d{1,3})$') { throw "cor 'Background' inválida na paleta: '$fundo'" }
    $R = [int]$Matches[1]; $G = [int]$Matches[2]; $B = [int]$Matches[3]
    if ($R -gt 255 -or $G -gt 255 -or $B -gt 255) { throw "cor 'Background' fora de 0–255: '$fundo'" }
    Write-WOInfo ("fundo do logon = {0} (#{1:X2}{2:X2}{3:X2})" -f $fundo, $R, $G, $B)

    # O que vai mudar? (para só criar ponto de restauração e exportar .reg quando houver mudança)
    $imgOk = Test-ImagemOk -Caminho $Imagem -R $R -G $G -B $B
    $pol = @(
        @($PERS, 'NoLockScreen', 'DWord', 1, 'sem tela de bloqueio: direto na senha, como no 98 (ADMX CPL_Personalization_NoLockScreen)'),
        @($PERS, 'LockScreenImage', 'String', $Imagem, 'fundo do logon/bloqueio = imagem sólida do projeto (ADMX CPL_Personalization_ForceDefaultLockScreen)'),
        @($PERS, 'LockScreenOverlaysDisabled', 'DWord', 1, 'sem dicas/curiosidades por cima do fundo (mesma política)'),
        @($SIS, 'DisableAcrylicBackgroundOnLogon', 'DWord', 1, 'logon sem desfoque acrílico — menos GPU (ADMX DisableAcrylicBackgroundOnLogon)')
    )
    $mudaPol = @($pol | Where-Object { $a = Get-WOReg -Caminho $_[0] -Nome $_[1]; -not ($a.Existe -and $a.Tipo -eq $_[2] -and (Test-WORegIgual $a.Valor $_[3] $_[2])) })

    if ((-not $imgOk) -or $mudaPol.Count) {
        Write-WOEtapa 'Proteção antes de mudar (regra 8): ponto de restauração e .reg dos ramos'
        Invoke-Etapa "ponto de restauração 'AUDITORIA-L11' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-L11' }
        $carimbo = Get-Date -Format 'yyyyMMdd_HHmmss'
        foreach ($ramo in 'HKLM\SOFTWARE\Policies\Microsoft\Windows\Personalization', 'HKLM\SOFTWARE\Policies\Microsoft\Windows\System') {
            $arq = Join-Path $PSScriptRoot ('_baseline\registro\{0}_antes_L11_{1}.reg' -f ($ramo -replace '^.*\\', '').ToLowerInvariant(), $carimbo)
            Invoke-Etapa ("exportar {0} para {1}" -f $ramo, (Split-Path $arq -Leaf)) {
                New-Item -ItemType Directory -Force -Path (Split-Path $arq -Parent) | Out-Null
                $s = & reg.exe export $ramo $arq /y 2>&1
                if ($LASTEXITCODE -ne 0) { throw ("reg export falhou: {0}" -f ($s -join ' ')) }
            }
        }
    }

    # Revisão de segurança automática (08/10/2026, "elevated-write-user-controlled-dir"): o ProgramData herdado deixa
    # Usuários CRIAR coisas dentro das pastas novas; um processo comum poderia plantar uma junção e desviar a gravação
    # elevada. A pasta da imagem passa a ser só de administradores (Usuários: leitura) e nada passa por junção/link.
    Write-WOEtapa 'Pasta da imagem só de administradores'
    $estPasta = Get-WOEstadoItem -Chave 'logon|pasta'
    $criadaPeloModulo = ($null -ne $estPasta) -and -not [bool](ConvertTo-WOHashtable $estPasta).PastaExistia
    if (Test-Path -LiteralPath $pastaImg) {
        if (-not (Test-WOTemReparse -Caminho $pastaImg) -and (Test-WOPastaProtegida -Caminho $pastaImg)) { Write-WOJa "$pastaImg protegida (só administradores gravam)"; (Get-WOContexto).Contadores.JaNoAlvo++ }
        else {
            Invoke-Etapa ("proteger a ACL de {0} (cópia da ACL atual com icacls /save antes — CLAUDE.md 5.8)" -f $pastaImg) {
                [void](Initialize-WOPastaProtegida -Caminho $pastaImg -PodeCorrigir:$criadaPeloModulo)
            }
        }
    }

    Write-WOEtapa 'Imagem sólida do logon'
    if ($imgOk) { Write-WOJa ("{0} com a cor certa" -f $Imagem); (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        Invoke-Etapa ("gerar {0} ({1}, tamanho da tela principal)" -f $Imagem, $fundo) {
            Save-WOEstado -Chave 'logon|pasta' -Valor ([ordered]@{ Pasta = $pastaImg; PastaExistia = [bool](Test-Path -LiteralPath $pastaImg) })
            $criada = -not [bool](ConvertTo-WOHashtable (Get-WOEstadoItem -Chave 'logon|pasta')).PastaExistia
            [void](Initialize-WOPastaProtegida -Caminho $pastaImg -PodeCorrigir:$criada)   # cria já protegida, ou confere
            if (Test-WOTemReparse -Caminho $Imagem) { throw "$Imagem passa por junção/link: recusado" }
            [void](Backup-WOArquivo -Origem $Imagem)   # se já existia outra imagem com esse nome, o RB devolve
            New-ImagemSolida -Destino $Imagem -R $R -G $G -B $B
            if (-not (Test-ImagemOk -Caminho $Imagem -R $R -G $G -B $B)) { throw 'a imagem gerada não confere' }
        }
    }

    Write-WOEtapa 'Políticas oficiais de logon e bloqueio'
    foreach ($p in $pol) { [void](Set-WOReg -Caminho $p[0] -Nome $p[1] -Tipo $p[2] -Valor $p[3] -Motivo $p[4]) }
    if (Test-WOApply) { Write-WOAviso 'Efeito no próximo Win+L ou logon (a política é lida pelo LogonUI).' }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
