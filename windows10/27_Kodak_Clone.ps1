<#
MÓDULO   : 27_Kodak_Clone
OBJETIVO : Manter no SSD Kodak (USB) uma cópia do Windows do NVMe (partição KODAK-WINDOWS) ao lado dos dados únicos do
           Windows portátil antigo (partição KODAK-DADOS). Pedido do Rafael, 28/11/2026 ("cópia exata ... e um script
           para atualizar com o que mudou"); desenho 2 depois da revisão independente de 29/11/2026.
RISCO    : ALTO na Preparar (UMA vez, com frase digitada): apaga o Windows antigo do Kodak e reparticiona. Antes, tudo o
           que é único (vídeos, música, documentos, extras, jogos do PC, arquivos do OneDrive antigo) é MOVIDO para
           _dados-do-portatil (só renomeia, no mesmo volume), e as pastas do ARENA e o "Cartão SD" só saem com a prova
           "faltam 0" do cartão SD (ferramentas\kodak\sd_completar.py) gravada em _logs\kodak_sd_conferido.txt.
           MÉDIO na Atualizar: FORMATA a KODAK-WINDOWS (nada de apagar arquivo por arquivo: o Windows antigo tem junções
           para C:\ e, com o Kodak ligado aqui, C: é o NVMe em uso) e copia o C: inteiro numa passada.
REVERSÃO : RB_27_Kodak_Clone.ps1 desfaz a partição (tira a KODAK-WINDOWS e devolve o espaço à KODAK-DADOS).
           NÃO voltam (declarado): o Windows antigo do Kodak (seus dados únicos foram movidos ou estão no cartão) e a
           cópia anterior da KODAK-WINDOWS (cada Atualizar formata; não há espaço para guardar duas).
IMPACTO  : nada muda no C: (lido de uma cópia de sombra VSS). Na cópia, de propósito: \DosDevices\C: aponta para a
           KODAK-WINDOWS (o boot pelo Kodak vira C:; D:, G:, H: e F: ficam como no PC) e PortableOperatingSystem=1
           (boot por USB). O PIN do Windows Hello fica preso ao TPM deste PC: em outro PC, entrar com a senha.
           Ativação: vai como está; em outro PC o Windows confere a licença de novo (não contornar).
TESTE    : depois da Atualizar: ntoskrnl igual no C: e na KODAK-WINDOWS; boot pelo Kodak (ESC no logo, entrada UEFI
           do Kodak): letra C:, rede, slmgr /xpr, OBS gravando no D:, aplicativos abrindo.
USO      : .\27_Kodak_Clone.ps1 -Etapa Preparar              (DryRun: só mostra)
           .\27_Kodak_Clone.ps1 -Etapa Preparar -Apply       (uma vez; pede a frase de confirmação)
           .\27_Kodak_Clone.ps1 -Etapa Atualizar [-Apply]    (sempre que quiser pôr o Kodak em dia)
#>
[CmdletBinding()]
param(
    # Boot = só refaz o bcdboot na EFI do Kodak e as conferências finais, sem copiar de novo (29/11: o bcdboot saiu com
    # 87 logo depois de 4 h de cópia e passou na 2ª vez; refazer a cópia inteira por isso seria desperdício)
    [ValidateSet('Preparar', 'Atualizar', 'Boot')][string]$Etapa = 'Atualizar',
    [switch]$Apply,
    # tamanho da KODAK-WINDOWS (o C: tem hoje 332 GB usados num NVMe de 476 GB); 430 deixa ~516 GB aos dados
    [ValidateRange(380, 520)][int]$WindowsGB = 430,
    # boot do Kodak com os binários assinados pela CA 2023 (bcdboot /bootex); sem isto vão os da PCA 2011, aceitos
    # pela maioria dos PCs. Use se o Kodak não der boot NESTE PC com Secure Boot (revogação da PCA 2011 aplicada)
    [switch]$BootEx
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '27_Kodak_Clone' -Apply $Apply.IsPresent

$ROTULO_ANTIGO  = 'KODAK SSD X120 PRO 1TB'
$ROTULO_DADOS   = 'KODAK-DADOS'
$ROTULO_WINDOWS = 'KODAK-WINDOWS'
$DADOS          = '_dados-do-portatil'
$MARCA          = '_dados-do-portatil\.kodak-portatil'
$ULTIMA         = '_dados-do-portatil\.ultima-aplicacao'
$PRESERVAR      = @($DADOS, 'System Volume Information', '$RECYCLE.BIN')
$GPT_EFI        = '{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}'
$GPT_DADOS      = '{ebd0a0a2-b9e5-4433-87c0-68b6b72699c7}'
$WIMLIB         = @(
    @{ Arquivo = 'C:\Projetos\ferramentas\wimlib\wimlib-imagex.exe'; Sha = '401bf99d6dec2b749b464183f71d146327ae0856a968c309955f71a0c398a348' },
    @{ Arquivo = 'C:\Projetos\ferramentas\wimlib\libwim-15.dll';     Sha = '6480b53d4ecd4423af9e100fe15e3d2c3d114eff33fba07977e46c1ab124342e' }
)
# O que é ÚNICO do portátil antigo e vai para _dados-do-portatil (medido em 28-29/11/2026; só renomeia)
$MOVER = [ordered]@{
    'Users\SEU_USUARIO\Videos'                                       = 'Videos'
    'Users\SEU_USUARIO\Music'                                        = 'Music'
    'Users\SEU_USUARIO\Documentos'                                   = 'Documentos'
    'Users\SEU_USUARIO\Downloads'                                    = 'Downloads'
    '_arquivo_WinOptimizador'                                  = 'Extras\_arquivo_WinOptimizador'
    '_arquivo_WRB'                                             = 'Extras\_arquivo_WRB'
    '_copias-ordoc-20261123'                                   = 'Extras\_copias-ordoc-20261123'
    "Baldur's Gate Enhanced Edition"                           = "Extras\Baldur's Gate Enhanced Edition"
    'Batman Arkham Asylum GOTY'                                = 'Extras\Batman Arkham Asylum GOTY'
    'Bloatynosy'                                               = 'Extras\Bloatynosy'
    'Projetos\GTA San Andreas'                                 = 'Jogos do PC\GTA San Andreas'
    'Projetos\Need For Speed Underground 2'                    = 'Jogos do PC\Need For Speed Underground 2'
    'Projetos\Need For Speed World'                            = 'Jogos do PC\Need For Speed World'
    "Projetos\Baldur's Gate Enhanced Edition"                  = "Jogos do PC\Baldur's Gate Enhanced Edition"
    'Projetos\Grand Theft Auto Vice City'                      = 'Jogos do PC\Grand Theft Auto Vice City'
    'Projetos\Windows 10 Embeeded\Grand Theft Auto Vice City'  = 'Jogos do PC\(W10E) Grand Theft Auto Vice City'
    'Projetos\Windows 10 Embeeded\GTA San Andreas'             = 'Jogos do PC\(W10E) GTA San Andreas'
    'Projetos\Windows 10 Embeeded\Need for Speed Most Wanted Black Edition' = 'Jogos do PC\(W10E) Need for Speed Most Wanted Black Edition'
    'Projetos\Windows 10 Embeeded\Need For Speed Underground 2' = 'Jogos do PC\(W10E) Need For Speed Underground 2'
}
# Saem do Kodak só com a prova "faltam 0" no cartão SD (sd_completar.py)
$SO_COM_PROVA = @('Projetos\Criador De Apps Pedagógicos', 'Users\SEU_USUARIO\OneDrive\Desktop\ARENA', 'Users\SEU_USUARIO\OneDrive\Documents\ARENA', 'Cartão SD')

# ---------------------------------------------------------------------------------------------------------------
function Invoke-KodakPasso {
    # Invoke-WOAcao engole o erro e devolve $false: aqui um passo que falha PARA tudo (revisão de 29/11)
    param([Parameter(Mandatory)][string]$Descricao, [Parameter(Mandatory)][scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw "parou em '$Descricao': nada depois disso rodou" }
}

function Get-Kodak {
    $discoC = (Get-Partition -DriveLetter ($env:SystemDrive.TrimEnd(':'))).DiskNumber
    $cand = @(Get-Disk | Where-Object { $_.BusType -eq 'USB' -and -not $_.IsBoot -and -not $_.IsSystem -and $_.Number -ne $discoC -and
        $_.Size -gt 900GB -and $_.Size -lt 1100GB })
    $achados = foreach ($d in $cand) {
        $ps = @(Get-Partition -DiskNumber $d.Number)
        $vol = @{}; foreach ($p in $ps) { $v = Get-Volume -Partition $p -ErrorAction SilentlyContinue; if ($v) { $vol[$p.PartitionNumber] = $v } }
        $partDados = @($ps | Where-Object { $vol[$_.PartitionNumber] -and ($vol[$_.PartitionNumber].FileSystemLabel -in $ROTULO_ANTIGO, $ROTULO_DADOS) })
        if ($partDados.Count -eq 1) {
            [pscustomobject]@{
                Disco = $d.Number; Unico = $d.UniqueId; Dados = $partDados[0]
                LetraDados = $(if ($partDados[0].DriveLetter) { "$($partDados[0].DriveLetter):" } else { $null })
                Windows = @($ps | Where-Object { $vol[$_.PartitionNumber] -and $vol[$_.PartitionNumber].FileSystemLabel -eq $ROTULO_WINDOWS }) | Select-Object -First 1
                Efi = @($ps | Where-Object { $_.GptType -eq $GPT_EFI })
            }
        }
    }
    $achados = @($achados)
    if ($achados.Count -ne 1) { throw "não achei UM Kodak (USB, ~954 GB, fora do disco do Windows, com a partição '$ROTULO_ANTIGO' ou '$ROTULO_DADOS'): achei $($achados.Count)" }
    $kodak = $achados[0]
    if (-not $kodak.LetraDados) { throw 'a partição de dados do Kodak está sem letra: dê uma letra a ela no Gerenciamento de Disco' }
    if ($kodak.Efi.Count -ne 1) { throw "o Kodak precisa de UMA partição EFI (tem $($kodak.Efi.Count))" }
    $kodak.Efi = $kodak.Efi[0]
    return $kodak
}

function Assert-MesmoKodak {
    # logo antes de reparticionar ou formatar: o disco ainda é o mesmo (o USB pode ter caído e voltado com outro número)
    $agora = Get-Kodak
    if ($agora.Unico -ne $script:K.Unico -or $agora.Disco -ne $script:K.Disco) { throw 'o Kodak mudou (outro disco ou outro número) desde o começo: nada foi feito' }
    if (-not (Test-Path -LiteralPath (Join-Path $agora.LetraDados $MARCA))) { throw "falta a marca ${MARCA}:nada foi feito" }
    return $agora
}

$script:LetrasTemporarias = @()
function Get-LetraTemporaria {
    param([Parameter(Mandatory)]$Particao)
    $p = Get-Partition -DiskNumber $Particao.DiskNumber -PartitionNumber $Particao.PartitionNumber
    if ($p.DriveLetter) { return "$($p.DriveLetter):" }
    Add-PartitionAccessPath -DiskNumber $p.DiskNumber -PartitionNumber $p.PartitionNumber -AssignDriveLetter | Out-Null
    $p = Get-Partition -DiskNumber $p.DiskNumber -PartitionNumber $p.PartitionNumber
    if (-not $p.DriveLetter) { throw "não consegui dar letra à partição $($p.PartitionNumber) do disco $($p.DiskNumber)" }
    $script:LetrasTemporarias += , @($p.DiskNumber, $p.PartitionNumber, "$($p.DriveLetter):\")
    return "$($p.DriveLetter):"
}
# Caminho longo (> 260) com o prefixo \\?\ direto no kernel32: o .NET do PS 5.1 não aceita nem um nem outro (29/11)
if (-not ('WinOptKodak.Longo' -as [type])) {
    Add-Type -Namespace WinOptKodak -Name Longo -MemberDefinition @'
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool MoveFileExW(string de, string para, int flags);
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool CreateDirectoryW(string caminho, IntPtr seg);
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern uint GetFileAttributesW(string caminho);
'@
}
function Test-Longo([string]$p) { [WinOptKodak.Longo]::GetFileAttributesW($p) -ne [uint32]::MaxValue }
function New-PastaLonga([string]$p) {
    # $p = '\\?\X:\a\b\c': cria cada nível que falta
    $atual = $p.Substring(0, 6)
    foreach ($seg in $p.Substring(7).Split('\')) {
        if (-not $seg) { continue }
        $atual = "$atual\$seg"
        if (-not (Test-Longo $atual)) {
            if (-not [WinOptKodak.Longo]::CreateDirectoryW($atual, [IntPtr]::Zero)) {
                $e = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
                if ($e -ne 183) { throw "não criei a pasta $atual (erro $e)" }
            }
        }
    }
}
function Move-Longo([string]$o, [string]$d) {
    # flags 0: só renomeia no mesmo volume e FALHA se o destino já existir (nunca sobrescreve)
    New-PastaLonga $d.Substring(0, $d.LastIndexOf('\'))
    if (-not [WinOptKodak.Longo]::MoveFileExW($o, $d, 0)) { throw "não movi $o (erro $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))" }
}
function Remove-LetrasTemporarias {
    foreach ($l in $script:LetrasTemporarias) {
        try { Remove-PartitionAccessPath -DiskNumber $l[0] -PartitionNumber $l[1] -AccessPath $l[2] -ErrorAction Stop } catch { Write-WOAviso "não tirei a letra temporária $($l[2]) ($($_.Exception.Message))" }
    }
    $script:LetrasTemporarias = @()
}

# ---------------------------------------------------------------------------------------------------------------
# Apagar o Windows ANTIGO (só na Preparar) sem nunca seguir link. Testado pela revisão: robocopy /MIR segue junção e
# symlink do DESTINO mesmo com /XJ, e "dir /s" segue symlink. Então: 1) um percurso que nunca entra em ponto de nova
# análise tira cada link (só o link); 2) confere que não sobrou nenhum; 3) só então robocopy /B (passa pela ACL do
# TrustedInstaller) e rd /s /q. Pasta que não lista = para tudo (não dá para provar que não há link dentro).
# ---------------------------------------------------------------------------------------------------------------
function Test-DesvioDePasta {
    # $true = ponteiro para OUTRO lugar (junção, symlink, ponto de montagem ou outra marca "name surrogate"): nunca se
    # entra nele. Pasta de nuvem do OneDrive também é ponto de nova análise, mas é pasta de verdade com conteúdo (o ARENA
    # estava numa, revisão de 29/11): essa se percorre e se move como pasta comum.
    param([Parameter(Mandatory)][IO.FileSystemInfo]$Item)
    if (($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) { return $false }
    $tipo = (Get-Item -LiteralPath $Item.FullName -Force).LinkType
    if ($tipo -in 'Junction', 'SymbolicLink') { return $true }
    $q = & fsutil.exe reparsepoint query $Item.FullName 2>$null | Out-String
    if ($q -match '0x([0-9a-fA-F]{8})') { return (([Convert]::ToUInt32($Matches[1], 16) -band 0x20000000) -ne 0) }
    return $true   # sem saber o tipo: trata como link (não entra; se tiver conteúdo, apagar falha e o script PARA)
}

# Tamanho sem seguir link (robocopy /L só lista; /XJ pula junções e symlinks)
function Get-TamanhoSemLinks {
    param([Parameter(Mandatory)][string]$Caminho)
    $it = Get-Item -LiteralPath $Caminho -Force
    if (-not $it.PSIsContainer) { return [int64]$it.Length }
    $saida = & robocopy.exe $Caminho (Join-Path $env:ProgramData 'WinOptimizador\__kodak_medida_inexistente') /L /E /XJ /R:0 /W:0 /BYTES /NJH /NFL /NDL /NP 2>$null
    $linha = @($saida | Where-Object { $_ -match '^\s*Bytes\s*:' })[0]
    if ($linha -match ':\s*(\d+)') { return [int64]$Matches[1] }
    throw "não consegui medir $Caminho"
}

# Arquivos de uma pasta do Kodak que NÃO existem na mesma pasta do PC (sem seguir link; pula as subpastas que o plano
# já move). Devolve caminhos relativos. Pasta que não lista ou caminho que não dá para conferir = PARA (nada some calado).
function Get-ArquivosSoNoKodak {
    param([Parameter(Mandatory)][string]$Origem, [Parameter(Mandatory)][string]$NoPC, [string[]]$Pular = @())
    $achados = New-Object System.Collections.Generic.List[object]
    $pilha = New-Object System.Collections.Stack
    $pilha.Push((New-Object IO.DirectoryInfo $Origem))
    while ($pilha.Count -gt 0) {
        $d = $pilha.Pop()
        try { $itens = @($d.EnumerateFileSystemInfos()) } catch { throw "não consegui listar $($d.FullName) para comparar com o PC: parei" }
        foreach ($e in $itens) {
            if ($Pular -contains $e.FullName) { continue }
            $rel = $e.FullName.Substring($Origem.Length).TrimStart('\')
            if ($e -is [IO.DirectoryInfo]) {
                if (-not (Test-DesvioDePasta -Item $e)) { $pilha.Push($e) }
            } elseif (-not [IO.File]::Exists((Join-Path $NoPC $rel))) {
                $achados.Add([pscustomobject]@{ Rel = $rel; Tamanho = $e.Length })
            }
        }
    }
    return , $achados
}

function Remove-LinksSemSeguir {
    # 29/11 (1ª Preparar -Apply): o percurso em .NET parava em caminho longo (34 mil em Users\All Users\...\Containers
    # e 254 no Windows antigo). Agora o percurso é o _lib\KodakArvore.cs (kernel32 com \\?\, mesma regra de link:
    # nunca entra, tira só o link). Pasta que nega listar: dono = Administradores e leitura (só ela, sem /t); a ACL
    # antiga vai para _baseline\acl (CLAUDE.md 5.8) e a pasta some logo depois; a mesma pasta negando 2 vezes = PARA.
    param([Parameter(Mandatory)][string]$Pasta, [switch]$SoContar)
    if (-not ('WinOptKodak.Arvore' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot '_lib\KodakArvore.cs') }
    $negadas = @{}
    while ($true) {
        try { return [WinOptKodak.Arvore]::Varrer('\\?\' + $Pasta.TrimEnd('\'), $SoContar.IsPresent) }
        catch {
            $neg = $_.Exception.InnerException
            if (-not ($neg -is [WinOptKodak.AcessoNegado])) { throw }
            # caminho curto vai sem o prefixo; longo (>= 248) vai com \\?\ (icacls e takeown aceitam). Revisão de 29/11:
            # sem o backup da ACL (CLAUDE.md 5.8) não se toma posse; cada passo confere o código de saída.
            $alvo = if ($neg.Caminho.Length -lt 252) { $neg.Caminho.Substring(4) } else { $neg.Caminho }
            if ($negadas.ContainsKey($alvo)) { throw "a pasta $alvo não lista nem depois de tomar posse: parei (não dá para provar que não há link dentro)" }
            $negadas[$alvo] = 1
            $bk = Join-Path (Get-WORaiz) ('_baseline\acl\kodak_{0}.txt' -f ([guid]::NewGuid().ToString('N')))
            New-Item -ItemType Directory -Path (Split-Path $bk) -Force | Out-Null
            $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            try {
                $null = & icacls.exe $alvo /save $bk 2>&1
                if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $bk)) { throw "sem backup da ACL de $alvo (icacls /save saiu com $LASTEXITCODE): não tomo posse, parei" }
                $null = & takeown.exe /f $alvo /a 2>&1
                if ($LASTEXITCODE -ne 0) { throw "takeown de $alvo saiu com $($LASTEXITCODE): parei" }
                $null = & icacls.exe $alvo /grant '*S-1-5-32-544:(F)' 2>&1
                if ($LASTEXITCODE -ne 0) { throw "icacls /grant em $alvo saiu com $($LASTEXITCODE): parei" }
            } finally { $ErrorActionPreference = $eap }
        }
    }
}

function Remove-ArvoreSegura {
    param([Parameter(Mandatory)][string]$Caminho)
    if (-not $Caminho.StartsWith($script:K.LetraDados + '\', [StringComparison]::OrdinalIgnoreCase)) { throw "fora da partição de dados do Kodak: $Caminho" }
    $it = Get-Item -LiteralPath $Caminho -Force
    if (-not $it.PSIsContainer) { $it.Attributes = 'Normal'; [IO.File]::Delete($Caminho); return }
    if (Test-DesvioDePasta -Item $it) { [IO.Directory]::Delete($Caminho, $false); return }
    [void](Remove-LinksSemSeguir -Pasta $Caminho)
    $resto = Remove-LinksSemSeguir -Pasta $Caminho -SoContar
    if ($resto -ne 0) { throw "sobraram $resto link(s) em $($Caminho): parei antes de apagar arquivos" }
    # a pasta vazia fica numa pasta que só admin altera (no %TEMP% um processo comum podia plantar uma junção nela)
    [void](Initialize-WOPastaProtegida -Caminho (Join-Path $env:ProgramData 'WinOptimizador'))
    $vazio = Join-Path $env:ProgramData ('WinOptimizador\kodak_vazio_' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $vazio | Out-Null
    try {
        $null = & robocopy.exe $vazio $Caminho /MIR /B /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS /NP
        $null = & cmd.exe /c rd /s /q "`"$Caminho`""
    } finally { Remove-Item -LiteralPath $vazio -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $Caminho) { throw "sobrou parte de $Caminho" }
}

# ---------------------------------------------------------------------------------------------------------------
# Arquivos de nuvem sem conteúdo local (29/11/2026: a 1ª Atualizar parou depois de 1 h no wimlib, código 50, em 2
# marcadores órfãos do OneDrive desinstalado: "status=c000cf0c"). Sem provedor de nuvem ativo, ninguém consegue ler
# esses arquivos (nem o C: normal), então eles saem da cópia e ficam listados no log. COM provedor ativo (OneDrive
# rodando ou raiz de sincronização registrada), excluir seria perigoso (o OneDrive da cópia acharia que foram apagados e
# apagaria na nuvem): o script PARA e pede para baixar antes ("Sempre manter neste dispositivo").
function Get-OrfaosDeNuvem {
    if (-not ('WinOptKodak.Nuvem' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot '_lib\KodakNuvem.cs') }
    $lista = @([WinOptKodak.Nuvem]::SemConteudoLocal('\\?\C:\'))
    if (-not $lista.Count) { Write-WOInfo 'nenhum arquivo de nuvem sem conteúdo local no C:'; return @() }
    $provedor = @(Get-Process -Name OneDrive, GoogleDriveFS, Dropbox, iCloudDrive -ErrorAction SilentlyContinue)
    $raizes = @(Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\SyncRootManager' -ErrorAction SilentlyContinue)
    if ($provedor.Count -or $raizes.Count) {
        throw ("{0} arquivo(s) só na nuvem (ex.: {1}) e há provedor de nuvem ativo ({2}): baixe antes (botão direito > Sempre manter neste dispositivo) e rode de novo" -f $lista.Count, $lista[0], ((@($provedor.Name) + @($raizes.PSChildName)) -join ', '))
    }
    foreach ($a in $lista) { Write-WOAviso "fora da cópia (marcador de nuvem órfão, sem conteúdo em lugar nenhum deste PC): $a" }
    $fora = @($lista | ForEach-Object { if (-not $_.StartsWith('C:\', [StringComparison]::OrdinalIgnoreCase)) { throw "caminho inesperado: $_" }; $_.Substring(2) })
    foreach ($a in $fora) { if ($a -match '[^\x20-\x7E]') { throw "marcador órfão com acento no caminho ($a): o excluir.ini é ASCII; trate à mão" } }
    return $fora
}

function Get-WimlibProtegido {
    param([string[]]$Excluir = @())
    $pastaWim = Join-Path $env:ProgramData 'WinOptimizador\wimlib'
    $script:CopiasWimlib = @(foreach ($arqWim in $WIMLIB) { Copy-WOVerificado -Origem $arqWim.Arquivo -Sha256 $arqWim.Sha -Pasta $pastaWim })
    $cfg = Join-Path $pastaWim 'excluir.ini'
    # os mesmos arquivos que o DISM deixa de fora (paginação, hibernação, cópias de sombra, lixeira); o resto vai inteiro
    @('[ExclusionList]', '\$ntfs.log', '\hiberfil.sys', '\pagefile.sys', '\swapfile.sys', '\DumpStack.log.tmp',
      '\System Volume Information', '\RECYCLER', '\$Recycle.Bin', '\Windows\CSC') + @($Excluir) | Set-Content -LiteralPath $cfg -Encoding Ascii
    return @{ Exe = ($script:CopiasWimlib | Where-Object { $_.Arquivo -like '*.exe' }).Arquivo; Config = $cfg }
}

# \DosDevices\C: da cópia = a partição KODAK-WINDOWS. Formato GPT: 'DMIO:ID:' + GUID da partição (24 bytes); o
# script CONFERE esse formato no registro deste próprio PC antes de gravar; se não bater, só apaga o C: da cópia.
function Set-RegistroDoPortatil {
    param([Parameter(Mandatory)][string]$Raiz, [Parameter(Mandatory)][guid]$GuidParticao)
    $hive = Join-Path $Raiz 'Windows\System32\config\SYSTEM'
    if (-not (Test-Path -LiteralPath $hive)) { throw "não achei o registro da cópia ($hive)" }
    $atualC = (Get-ItemProperty 'HKLM:\SYSTEM\MountedDevices').'\DosDevices\C:'
    $guidC = [guid](Get-Partition -DriveLetter C).Guid
    $prefixo = [Text.Encoding]::ASCII.GetBytes('DMIO:ID:')
    $formatoOk = $atualC -and $atualC.Length -eq 24 -and ([Text.Encoding]::ASCII.GetString($atualC, 0, 8) -eq 'DMIO:ID:') -and
                 ((New-Object guid (, [byte[]]$atualC[8..23])) -eq $guidC)
    $null = & reg.exe load 'HKLM\KODAK_SYS' $hive
    if ($LASTEXITCODE -ne 0) { throw "reg load falhou ($LASTEXITCODE)" }
    try {
        $md = 'HKLM:\KODAK_SYS\MountedDevices'
        $valorKodak = [byte[]]($prefixo + $GuidParticao.ToByteArray())
        Remove-ItemProperty -LiteralPath $md -Name '\DosDevices\C:' -ErrorAction SilentlyContinue
        # a letra temporária que a KODAK-WINDOWS tinha durante a cópia (ex.: X:) entrou no registro copiado: sem tirar,
        # o portátil podia subir com o Windows em X: (revisão de 29/11)
        $props = Get-Item -LiteralPath $md
        foreach ($nome in @($props.GetValueNames() | Where-Object { $_ -match '^\\DosDevices\\[A-Z]:$' })) {
            $v = $props.GetValue($nome)
            if ($v -is [byte[]] -and $v.Length -eq $valorKodak.Length -and -not (Compare-Object $v $valorKodak -SyncWindow 0)) {
                Remove-ItemProperty -LiteralPath $md -Name $nome
                Write-WOInfo "cópia: tirei $nome (era a letra temporária da KODAK-WINDOWS)"
            }
        }
        $props.Close(); $props = $null   # chave aberta segura o hive e o reg unload falharia
        if ($formatoOk) {
            New-ItemProperty -LiteralPath $md -Name '\DosDevices\C:' -PropertyType Binary -Value $valorKodak | Out-Null
            Write-WOInfo 'cópia: \DosDevices\C: -> KODAK-WINDOWS (D:, G:, H: e F: como no PC)'
        } else {
            Write-WOAviso 'o C: deste PC não está no formato DMIO:ID esperado: só tirei o C: da cópia (o Windows escolhe no 1º boot)'
        }
        $sel = (Get-ItemProperty 'HKLM:\KODAK_SYS\Select').Current
        $null = & reg.exe add ("HKLM\KODAK_SYS\ControlSet{0:D3}\Control" -f $sel) /v PortableOperatingSystem /t REG_DWORD /d 1 /f
        if ($LASTEXITCODE -ne 0) { throw "reg add PortableOperatingSystem falhou ($LASTEXITCODE)" }
        # carrega os drivers de USB no boot (sem isto, boot por USB em outro PC costuma dar 0x7B INACCESSIBLE_BOOT_DEVICE)
        # [Provável: blog.zorinaq.com/boot-win10-over-usb; elevenforum t/45522]; só no registro da CÓPIA
        $null = & reg.exe add ("HKLM\KODAK_SYS\ControlSet{0:D3}\Control" -f $sel) /v BootDriverFlags /t REG_DWORD /d 0x14 /f
        if ($LASTEXITCODE -ne 0) { throw "reg add BootDriverFlags falhou ($LASTEXITCODE)" }
    } finally {
        [gc]::Collect(); [gc]::WaitForPendingFinalizers()
        $null = & reg.exe unload 'HKLM\KODAK_SYS'
        if ($LASTEXITCODE -ne 0) { Write-WOAviso "reg unload falhou: feche o Regedit e rode 'reg unload HKLM\KODAK_SYS'" }
    }
}

# O que foi salvo USANDO o portátil desde a última aplicação vai para _dados-do-portatil\salvos-<data> antes de
# formatar (sem /MIR: só copia; /XJ: não entra nas junções do perfil, que apontam para C:\ = o NVMe aqui)
function Save-MudancasDoPortatil {
    param([Parameter(Mandatory)][string]$RaizWindows)
    $arqUltima = Join-Path $script:K.LetraDados $ULTIMA
    if (-not (Test-Path -LiteralPath $arqUltima)) { return }
    $desde = (Get-Item -LiteralPath $arqUltima).LastWriteTime.AddMinutes(10)
    $destino = Join-Path $script:K.LetraDados ("$DADOS\salvos-{0}" -f (Get-Date -Format 'yyyy-MM-dd_HHmm'))
    # revisão de 29/11: não só 6 pastas do perfil; o perfil inteiro (OneDrive incluído) e C:\Projetos (git sem push,
    # bancos). Fica de fora, declarado: AppData\Local (cache), o próprio Windows, Program Files e ProgramData.
    # /MAXAGE é por DIA: pode levar um pouco a mais, nunca a menos.
    $maxage = '/MAXAGE:{0}' -f $desde.ToString('yyyyMMdd')
    foreach ($par in @(@('Users\SEU_USUARIO', 'perfil'), @('Projetos', 'Projetos'))) {
        $o = Join-Path $RaizWindows $par[0]
        if (-not (Test-Path -LiteralPath $o)) { continue }
        Invoke-KodakPasso "guardar o que mudou em $($par[0]) do portátil desde $($desde.ToString('dd/MM HH:mm')) em $destino\$($par[1])" {
            $null = & robocopy.exe $o (Join-Path $destino $par[1]) /E /XJ /B $maxage /XD (Join-Path $o 'AppData\Local') /XF ntuser.dat* UsrClass.dat* /R:1 /W:1 /NFL /NDL /NJH /NJS /NP
            if ($LASTEXITCODE -ge 8) { throw "robocopy saiu com $LASTEXITCODE" }
        }
    }
}

# ===============================================================================================================
try {
    $script:K = Get-Kodak
    Write-WOEtapa ("Kodak: disco {0}; dados em {1}; Windows: {2}" -f $script:K.Disco, $script:K.LetraDados, $(if ($script:K.Windows) { 'partição ' + $script:K.Windows.PartitionNumber } else { 'ainda não existe' }))
    $raizDados = $script:K.LetraDados + '\'

    if ($Etapa -eq 'Preparar') {
        if ($script:K.Windows) { Write-WOJa "a $ROTULO_WINDOWS já existe: Preparar não roda de novo (use -Etapa Atualizar)"; return }
        # a prova de que o cartão tem tudo das pastas que vão sair
        $conferido = Join-Path (Get-WORaiz) '_logs\kodak_sd_conferido.txt'
        $provas = if (Test-Path -LiteralPath $conferido) { @(Get-Content -LiteralPath $conferido -Encoding UTF8 | ForEach-Object { ($_ -split "`t")[0].TrimEnd('\').ToLowerInvariant() }) } else { @() }
        foreach ($rel in $SO_COM_PROVA) {
            $p = Join-Path $raizDados $rel
            if (-not (Test-Path -LiteralPath $p)) { continue }
            if ($provas -notcontains $p.ToLowerInvariant() -and $provas -notcontains ('\\?\' + $p).ToLowerInvariant()) {
                $m = "sem a prova 'faltam 0' no cartão para $p (rode ferramentas\kodak\sd_fila.py)"
                if (Test-WOApply) { throw $m } else { Write-WOAviso "$m; no -Apply isto PARA tudo" }
            }
        }
        # Retomada (29/11 09h: o processo da 2ª Preparar foi encerrado pelo Claude Code por falta de memória enquanto o
        # Windows encolhia a partição; o encolhimento seguiu no serviço de discos): se já existe espaço LIVRE no fim do
        # disco do tamanho da KODAK-WINDOWS e nenhuma partição depois da de dados, o encolhimento já foi feito ->
        # não encolhe de novo (senão faria "516 - 430" e tentaria 86 GB); só cria a partição nesse espaço.
        # o Kodak tem partições DEPOIS da de dados (H: 7 GB e recuperação 0,7 GB): o espaço livre do encolhimento fica
        # entre a de dados e a próxima, não no fim do disco (conferido às 09h55: F: 515,9 GB, partições 4 e 5 depois)
        $depois = @(Get-Partition -DiskNumber $script:K.Disco | Where-Object { $_.Offset -gt $script:K.Dados.Offset } | Sort-Object Offset)
        $limite = if ($depois.Count) { $depois[0].Offset } else { (Get-Disk -Number $script:K.Disco).Size }
        $livreFim = $limite - ($script:K.Dados.Offset + $script:K.Dados.Size)
        # partição crua de uma Preparar interrompida entre o New-Partition e o Format também conta como "já encolhida"
        $cruaAntes = @($depois | Where-Object { $_.GptType -eq $GPT_DADOS -and -not (Get-Volume -Partition $_ -ErrorAction SilentlyContinue).FileSystem })
        $jaEncolhida = ($livreFim -ge ([int64]$WindowsGB - 20) * 1GB) -or ($cruaAntes.Count -eq 1)
        if ($jaEncolhida) {
            $novoDados = $script:K.Dados.Size
            Write-WOInfo ("retomada: a partição de dados JÁ foi encolhida ({0:N0} GB) e há {1:N0} GB livres no fim do disco para a {2}" -f ($novoDados / 1GB), ($livreFim / 1GB), $ROTULO_WINDOWS)
        } else { $novoDados = $script:K.Dados.Size - [int64]$WindowsGB * 1GB }
        Write-WOInfo ("a partição de dados fica com {0:N0} GB; a {1} terá {2} GB" -f ($novoDados / 1GB), $ROTULO_WINDOWS, $WindowsGB)
        if (Test-WOApply) {
            Write-WOAviso "Vai MOVER os dados únicos para $raizDados$DADOS, APAGAR o Windows antigo do Kodak e criar a $ROTULO_WINDOWS ($WindowsGB GB)."
            if ((Read-Host 'Para seguir digite exatamente: APAGAR WINDOWS ANTIGO DO KODAK') -ne 'APAGAR WINDOWS ANTIGO DO KODAK') { throw 'frase diferente: nada foi feito' }
        }
        # 1) a pasta preservada e a marca
        Invoke-KodakPasso "criar $raizDados$DADOS e a marca do Kodak" {
            New-Item -ItemType Directory -Path (Join-Path $raizDados $DADOS) -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $raizDados $MARCA) -Value 'Kodak do Rafael: pasta preservada pelo 27_Kodak_Clone' -Encoding UTF8
        }
        # 2) mover (renomear no mesmo volume) tudo o que é único; o OneDrive antigo: tudo menos as duas pastas ARENA
        # ATENÇÃO: no PowerShell $plano e $MOVER precisam ter nomes DIFERENTES (variável não diferencia maiúscula: um
        # "$mover = @{}" apagava a lista fixa e os vídeos ficavam para trás; achado no DryRun de 29/11)
        $plano = [ordered]@{}
        foreach ($chave in $MOVER.Keys) { $plano[$chave] = $MOVER[$chave] }
        if ($plano.Count -lt $MOVER.Count -or -not $plano.Contains('Users\SEU_USUARIO\Videos')) { throw 'a lista do que mover não se formou: nada foi feito' }
        $od = Join-Path $raizDados 'Users\SEU_USUARIO\OneDrive'
        if (Test-Path -LiteralPath $od) {
            foreach ($i in @(Get-ChildItem -LiteralPath $od -Force)) {
                if ($i.Name -in 'Desktop', 'Documents') {
                    foreach ($j in @(Get-ChildItem -LiteralPath $i.FullName -Force | Where-Object { $_.Name -ne 'ARENA' })) { $plano["Users\SEU_USUARIO\OneDrive\$($i.Name)\$($j.Name)"] = "OneDrive-antigo\$($i.Name)\$($j.Name)" }
                } else { $plano["Users\SEU_USUARIO\OneDrive\$($i.Name)"] = "OneDrive-antigo\$($i.Name)" }
            }
        }
        # revisão de 29/11 (achado 1): o que sobra em Projetos e no perfil e NÃO existe no PC também é guardado; só sai
        # o que o PC tem (decisão do Rafael: "os do PC são mais atualizados e completos") e o que é do Windows antigo
        $provaRel = $SO_COM_PROVA | ForEach-Object { $_.ToLowerInvariant() }
        $pj = Join-Path $raizDados 'Projetos'
        if (Test-Path -LiteralPath $pj) {
            foreach ($i in @(Get-ChildItem -LiteralPath $pj -Force)) {
                $rel = "Projetos\$($i.Name)"
                if ($plano.Contains($rel) -or $provaRel -contains $rel.ToLowerInvariant()) { continue }
                if (Test-Path -LiteralPath (Join-Path 'C:\Projetos' $i.Name)) { continue }   # o PC tem: vale a do PC
                if ($i.PSIsContainer -and (Test-DesvioDePasta -Item $i)) { continue }
                $plano[$rel] = "Extras\Projetos-so-no-kodak\$($i.Name)"
            }
        }
        $perfil = Join-Path $raizDados 'Users\SEU_USUARIO'
        if (Test-Path -LiteralPath $perfil) {
            foreach ($i in @(Get-ChildItem -LiteralPath $perfil -Force)) {
                $rel = "Users\SEU_USUARIO\$($i.Name)"
                if ($plano.Contains($rel) -or $i.Name -eq 'OneDrive') { continue }
                if ($i.PSIsContainer -and (Test-DesvioDePasta -Item $i)) { continue }   # "Meus Documentos", "Cookies"...
                $plano[$rel] = "Extras\Users-passo-restante\$($i.Name)"
            }
        }
        # e, nas pastas que o PC TAMBÉM tem (vale a do PC), os arquivos que só o Kodak tem (revisão de 29/11: 504 no
        # Android Embeeded, 107 no qwen-celular, ~34 mil no Windows 10 Embeeded fora os jogos: Win97, Visual Studio...)
        $pularPlano = @($plano.Keys | ForEach-Object { Join-Path $raizDados $_ })
        $paresPC = New-Object System.Collections.Generic.List[object]
        if (Test-Path -LiteralPath (Join-Path $raizDados 'Android Embeeded')) { $paresPC.Add(@('Android Embeeded', 'C:\Android Embeeded')) }
        if (Test-Path -LiteralPath $pj) {
            foreach ($i in @(Get-ChildItem -LiteralPath $pj -Force -Directory)) {
                $rel = "Projetos\$($i.Name)"
                if ($plano.Contains($rel) -or $provaRel -contains $rel.ToLowerInvariant() -or (Test-DesvioDePasta -Item $i)) { continue }
                $paresPC.Add(@($rel, (Join-Path 'C:\Projetos' $i.Name)))
            }
        }
        $soNoKodak = New-Object System.Collections.Generic.List[object]
        foreach ($par in $paresPC) {
            if (-not (Test-Path -LiteralPath $par[1])) { continue }
            $lista = Get-ArquivosSoNoKodak -Origem (Join-Path $raizDados $par[0]) -NoPC $par[1] -Pular $pularPlano
            foreach ($a in $lista) { $soNoKodak.Add([pscustomobject]@{ Rel = (Join-Path $par[0] $a.Rel); Tamanho = $a.Tamanho }) }
            if ($lista.Count) { Write-WOInfo ("{0}: {1} arquivo(s) só no Kodak ({2:N2} GB) vão para {3}\Extras\Arquivos-so-no-kodak" -f $par[0], $lista.Count, (($lista | Measure-Object Tamanho -Sum).Sum / 1GB), $DADOS) }
        }
        # cabe? (antes de apagar qualquer coisa). DryRun: soma do que vai ser movido; -Apply: mede depois de mover.
        $margem = 5GB
        if (-not (Test-WOApply)) {
            $soma = [int64](($soNoKodak | Measure-Object Tamanho -Sum).Sum)
            foreach ($rel in $plano.Keys) { $o = Join-Path $raizDados $rel; if (Test-Path -LiteralPath $o) { $soma += Get-TamanhoSemLinks -Caminho $o } }
            $ja = Join-Path $raizDados $DADOS
            if (Test-Path -LiteralPath $ja) { $soma += Get-TamanhoSemLinks -Caminho $ja }
            $msg = "fica na KODAK-DADOS: {0:N1} GB de {1:N1} GB" -f ($soma / 1GB), ($novoDados / 1GB)
            if ($soma -gt $novoDados - $margem) { Write-WOAviso "$msg - NÃO CABE: use -WindowsGB menor; no -Apply isto PARA antes de apagar" } else { Write-WOInfo $msg }
        }
        foreach ($rel in $plano.Keys) {
            $o = Join-Path $raizDados $rel
            if (-not (Test-Path -LiteralPath $o)) { continue }
            $itemO = Get-Item -LiteralPath $o -Force
            if ($itemO.PSIsContainer -and (Test-DesvioDePasta -Item $itemO)) { Write-WOInfo "$o é link: não move (sai com o Windows antigo)"; continue }
            $d = Join-Path (Join-Path $raizDados $DADOS) $plano[$rel]
            Invoke-KodakPasso "mover $o para $d" {
                New-Item -ItemType Directory -Path (Split-Path $d) -Force | Out-Null
                Move-Item -LiteralPath $o -Destination $d -ErrorAction Stop
                if ((Test-Path -LiteralPath $o) -or -not (Test-Path -LiteralPath $d)) { throw "a mudança de $o não se confirmou" }
            }
        }
        if ($soNoKodak.Count) {
            $destSo = Join-Path (Join-Path $raizDados $DADOS) 'Extras\Arquivos-so-no-kodak'
            Invoke-KodakPasso ("mover {0} arquivo(s) que só o Kodak tem (dentro de pastas que o PC também tem) para {1}" -f $soNoKodak.Count, $destSo) {
                # 29/11 07h47 (1ª Preparar -Apply): 202 arquivos de um Visual Studio antigo passavam de 260 caracteres no
                # destino e o .NET do PS 5.1 (LongPathsEnabled=0) parava com "Parte do caminho não foi encontrado"; o
                # .NET do PS 5.1 também recusa o prefixo \\?\ (modo antigo de caminhos). Por isso Move-Longo (kernel32,
                # testado com 412 caracteres). Já movido numa rodada anterior = a origem sumiu e o destino existe: pula.
                $longo = '\\?\'
                foreach ($a in $soNoKodak) {
                    $o = $longo + (Join-Path $raizDados $a.Rel)
                    $d = $longo + (Join-Path $destSo $a.Rel)
                    if (-not (Test-Longo $o) -and (Test-Longo $d)) { continue }
                    Move-Longo $o $d
                    if (-not (Test-Longo $d)) { throw "a mudança de $o não se confirmou" }
                }
            }
        }
        # 3) o Windows antigo sai (sem seguir link), item por item da raiz
        # (no DryRun nada foi movido: as pastas da raiz que seriam movidas inteiras não aparecem como "apagar")
        $movidasDaRaiz = @($plano.Keys | Where-Object { $_ -notmatch '\\' })
        if ((Test-WOApply) -and (Test-Path -LiteralPath (Join-Path $raizDados 'Users\SEU_USUARIO\Videos'))) { throw 'os vídeos ainda estão em Users\SEU_USUARIO\Videos: nada foi apagado' }
        if (Test-WOApply) {
            $guardado = Get-TamanhoSemLinks -Caminho (Join-Path $raizDados $DADOS)
            Write-WOInfo ("guardado em {0}: {1:N1} GB; a KODAK-DADOS terá {2:N1} GB" -f $DADOS, ($guardado / 1GB), ($novoDados / 1GB))
            if ($guardado -gt $novoDados - $margem) { throw 'os dados guardados não cabem na KODAK-DADOS: nada foi apagado (rode de novo com -WindowsGB menor)' }
        }
        foreach ($i in @(Get-ChildItem -LiteralPath $raizDados -Force | Where-Object { $PRESERVAR -notcontains $_.Name -and ((Test-WOApply) -or $movidasDaRaiz -notcontains $_.Name) })) {
            Invoke-KodakPasso "apagar do Kodak: $($i.FullName)" { Remove-ArvoreSegura -Caminho $i.FullName }
        }
        # 4) reparticionar: o espaço do fim da partição de dados vira a KODAK-WINDOWS
        if (Test-WOApply) {
            $script:K = Assert-MesmoKodak
            if (-not $jaEncolhida) {
                $sup = Get-PartitionSupportedSize -DiskNumber $script:K.Disco -PartitionNumber $script:K.Dados.PartitionNumber
                if ($novoDados -lt $sup.SizeMin) { throw ("a partição de dados só encolhe até {0:N0} GB: diminua -WindowsGB" -f ($sup.SizeMin / 1GB)) }
            }
        }
        $crua = @(Get-Partition -DiskNumber $script:K.Disco | Where-Object { $_.Offset -gt $script:K.Dados.Offset -and $_.GptType -eq $GPT_DADOS -and -not (Get-Volume -Partition $_ -ErrorAction SilentlyContinue).FileSystem })
        Invoke-KodakPasso ("encolher os dados para {0:N0} GB e criar a {1}" -f ($novoDados / 1GB), $ROTULO_WINDOWS) {
            if ($crua.Count -eq 1) {
                # sobrou de uma Preparar interrompida (entre o New-Partition e o Format): só se o tamanho bater
                if ([math]::Abs($crua[0].Size - [int64]$WindowsGB * 1GB) -gt 20GB) { throw ("há uma partição sem formato de {0:N0} GB no Kodak, diferente dos {1} GB pedidos: confira no Gerenciamento de Disco" -f ($crua[0].Size / 1GB), $WindowsGB) }
                $p = $crua[0]
            }
            else {
                if (-not $jaEncolhida) { Resize-Partition -DiskNumber $script:K.Disco -PartitionNumber $script:K.Dados.PartitionNumber -Size $novoDados }
                $p = New-Partition -DiskNumber $script:K.Disco -UseMaximumSize -GptType $GPT_DADOS
            }
            Format-Volume -Partition $p -FileSystem NTFS -NewFileSystemLabel $ROTULO_WINDOWS -Confirm:$false | Out-Null
            Set-Volume -DriveLetter $script:K.LetraDados.TrimEnd(':') -NewFileSystemLabel $ROTULO_DADOS
        }
        if (Test-WOApply) { Write-WOOk 'Preparar concluída: agora rode -Etapa Atualizar -Apply' }
        return
    }

    # ----------------------------------------------- Atualizar ---------------------------------------------------
    if (-not $script:K.Windows) { throw "a $ROTULO_WINDOWS não existe: rode antes -Etapa Preparar" }
    if (-not (Test-Path -LiteralPath (Join-Path $raizDados $MARCA))) { throw "falta a marca ${MARCA}:não é o Kodak preparado; nada foi feito" }
    if (Test-Path 'Registry::HKEY_LOCAL_MACHINE\KODAK_SYS') { throw 'HKLM\KODAK_SYS ainda carregado (Regedit aberto?): nada foi feito' }
    $W = if (Test-WOApply) { Get-LetraTemporaria -Particao $script:K.Windows } else { '<KODAK-WINDOWS>' }
    if ($Etapa -eq 'Boot' -and (Test-WOApply) -and -not (Test-Path -LiteralPath (Join-Path $W 'Windows\System32\ntoskrnl.exe'))) {
        throw "a $ROTULO_WINDOWS não tem Windows: rode -Etapa Atualizar (a Boot não copia nada)"
    }
    if ($Etapa -eq 'Atualizar') {
    $usadoC = (Get-Volume -DriveLetter C).Size - (Get-Volume -DriveLetter C).SizeRemaining
    if ($usadoC -gt $script:K.Windows.Size - 10GB) { throw ("o C: usa {0:N0} GB e a {1} tem {2:N0} GB: não cabe" -f ($usadoC / 1GB), $ROTULO_WINDOWS, ($script:K.Windows.Size / 1GB)) }
    if (Test-WOApply) { Save-MudancasDoPortatil -RaizWindows ($W + '\') }
    # antes de formatar a KODAK-WINDOWS: um arquivo que a cópia de sombra não lê derrubaria a cópia depois de 1 h
    $orfaos = @(Get-OrfaosDeNuvem)
    $wim = if (Test-WOApply) { Get-WimlibProtegido -Excluir $orfaos } else { @{ Exe = 'wimlib-imagex'; Config = 'excluir.ini' } }
    if (Test-WOApply) { $script:K = Assert-MesmoKodak; $W = Get-LetraTemporaria -Particao $script:K.Windows }
    Invoke-KodakPasso "formatar a $ROTULO_WINDOWS ($W)" {
        # pela PARTIÇÃO (relida agora, do disco conferido), nunca pela letra; e só se ela ainda for a KODAK-WINDOWS
        $pw = Get-Partition -DiskNumber $script:K.Disco -PartitionNumber $script:K.Windows.PartitionNumber
        $rot = (Get-Volume -Partition $pw).FileSystemLabel
        if ($rot -ne $ROTULO_WINDOWS) { throw "a partição $($pw.PartitionNumber) do Kodak tem o rótulo '$rot', não ${ROTULO_WINDOWS}: não formatei" }
        Format-Volume -Partition $pw -FileSystem NTFS -NewFileSystemLabel $ROTULO_WINDOWS -Confirm:$false | Out-Null
    }
    # o C: inteiro numa passada: captura da cópia de sombra direto para a aplicação (fluxo pipable, sem arquivo .wim)
    Invoke-KodakPasso "copiar o C: (cópia de sombra VSS) para $W\ com o wimlib" {
        $cmd = '"{0}" capture C:\ - --snapshot --norpfix --pipable --compress=none "--config={1}" | "{0}" apply - 1 {2}\' -f $wim.Exe, $wim.Config, $W
        $ErrorActionPreference = 'Continue'   # a saída do wimlib vai para o log; erro é decidido pelo código de saída
        & cmd.exe /c $cmd 2>&1 | ForEach-Object { if ("$_" -notmatch '^\s*\d+(\.\d+)? (MiB|GiB) of') { Write-WOInfo "$_" } }
        if ($LASTEXITCODE -ne 0) { throw "a cópia saiu com código $LASTEXITCODE" }
    }
    Invoke-KodakPasso 'registro da cópia: C: = KODAK-WINDOWS e PortableOperatingSystem=1' {
        Set-RegistroDoPortatil -Raiz ($W + '\') -GuidParticao ([guid]$script:K.Windows.Guid)
    }
    }   # fim do que só a Atualizar faz
    $S = if (Test-WOApply) { Get-LetraTemporaria -Particao $script:K.Efi } else { '<EFI do Kodak>' }
    Invoke-KodakPasso "boot do Kodak: bcdboot $W\Windows na EFI do Kodak ($S)" {
        # /offline: binários de boot assinados pela PCA 2011, os que mais PCs aceitam; com /s nunca mexe na NVRAM nem na EFI do NVMe
        $ajuda = & bcdboot.exe /? | Out-String
        $extra = if ($BootEx) { @('/bootex') } elseif ($ajuda -match '/offline') { @('/offline') } else { @() }
        $argsBcd = @(($W + '\Windows'), '/s', $S, '/f', 'UEFI') + $extra
        Write-WOInfo ('bcdboot ' + (($argsBcd | ForEach-Object { "[$_]" }) -join ' '))
        $null = & bcdboot.exe @argsBcd
        if ($LASTEXITCODE -ne 0) {
            # 29/11: saiu 87 logo depois da cópia e passou na 2ª vez; 2ª tentativa com /v, a saída inteira vai ao log
            Write-WOAviso "bcdboot saiu com código $LASTEXITCODE; nova tentativa em 15 s, com /v"
            Start-Sleep -Seconds 15
            & bcdboot.exe @argsBcd /v 2>&1 | ForEach-Object { Write-WOInfo "$_" }
            if ($LASTEXITCODE -ne 0) { throw "bcdboot saiu com código $LASTEXITCODE (2 tentativas; detalhe acima)" }
        }
        $sig = Get-AuthenticodeSignature -FilePath (Join-Path $S 'EFI\Boot\bootx64.efi')
        Write-WOInfo ("bootx64.efi assinado por: {0}" -f $sig.SignerCertificate.Issuer)
    }
    if (Test-WOApply) {
        Set-Content -LiteralPath (Join-Path $raizDados $ULTIMA) -Value (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') -Encoding UTF8
        $vC = (Get-Item 'C:\Windows\System32\ntoskrnl.exe').VersionInfo.ProductVersion
        $vK = (Get-Item (Join-Path $W 'Windows\System32\ntoskrnl.exe')).VersionInfo.ProductVersion
        if ($vC -eq $vK) { Write-WOOk "ntoskrnl igual no C: e no Kodak ($vC)" } else { throw "ntoskrnl diferente: C: $vC, Kodak $vK" }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    Remove-LetrasTemporarias
    if ($script:CopiasWimlib) { foreach ($c in $script:CopiasWimlib) { Remove-WOVerificado -Copia $c } }
}
exit (Complete-WinOpt)
