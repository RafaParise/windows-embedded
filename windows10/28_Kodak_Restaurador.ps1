<#
MÓDULO   : 28_Kodak_Restaurador
OBJETIVO : Acrescentar ao instalador H: (W10ASUS) do Kodak uma 2ª opção de boot, "Restaurar a copia deste PC", que
           copia o Windows da KODAK-WINDOWS (a cópia do PC feita pelo 27) para o disco interno escolhido.
           Pedido do Rafael, 28/11/2026 ("os dois no menu").
RISCO    : BAIXO (só ACRESCENTA no H:: a pasta \restaurar e uma entrada no menu de boot; o W10ASUS continua igual)
REVERSÃO : RB_28_Kodak_Restaurador.ps1 — tira a entrada do menu e a pasta \restaurar do H:.
IMPACTO  : no boot pelo H:, o menu passa a ter "Windows Setup" e "Restaurar a copia deste PC". Nada muda no PC.
TESTE    : bcdedit /store H:\EFI\Microsoft\Boot\BCD /enum mostra as duas entradas; no notebook ou neste PC, boot
           pelo H: e escolher "Restaurar": o menu do restaurar.cmd aparece (sair com 2 sem gravar nada).
USO      : .\28_Kodak_Restaurador.ps1            (DryRun)
           .\28_Kodak_Restaurador.ps1 -Apply
#>
[CmdletBinding()]
param([switch]$Apply)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '28_Kodak_Restaurador' -Apply $Apply.IsPresent

$DESCRICAO = 'Restaurar a copia deste PC'
$RAMDISK   = '{7619dcc8-fafe-11d9-b411-000476eba25f}'   # {ramdiskoptions} que o próprio instalador já usa (boot.sdi)

function Get-Instalador {
    $v = @(Get-Volume | Where-Object { $_.FileSystemLabel -eq 'W10ASUS' -and $_.DriveLetter })
    if ($v.Count -ne 1) { throw "não achei UM volume W10ASUS com letra (achei $($v.Count))" }
    $l = "$($v[0].DriveLetter):"
    $d = Get-Disk -Number (Get-Partition -DriveLetter $v[0].DriveLetter).DiskNumber
    if ($d.BusType -ne 'USB' -or $d.IsBoot -or $d.IsSystem) { throw "o W10ASUS não está no Kodak USB: recusado" }
    foreach ($f in '\sources\boot.wim', '\EFI\Microsoft\Boot\BCD', '\boot\boot.sdi') {
        if (-not (Test-Path -LiteralPath ($l + $f))) { throw "falta $l$f no instalador" }
    }
    return $l
}

function Get-EntradaRestaurar {
    param([string]$Bcd)
    $txt = & bcdedit.exe /store $Bcd /enum osloader /v | Out-String
    foreach ($bloco in ($txt -split "(\r?\n){2,}")) {
        if ($bloco -match [regex]::Escape($DESCRICAO) -and $bloco -match '\{[0-9a-fA-F-]{36}\}') { return $Matches[0] }
    }
    return $null
}

try {
    $H = Get-Instalador
    Write-WOEtapa "Instalador W10ASUS em $H"
    $trabalho = Join-Path $env:ProgramData 'WinOptimizador\kodak-pe'
    $wimNovo  = Join-Path $trabalho 'restaurar.wim'
    $montagem = Join-Path $trabalho 'montagem'
    $cmdFonte = Join-Path $PSScriptRoot 'ferramentas\kodak\restaurar.cmd'

    # 1) WinPE do próprio instalador (índice 1 do boot.wim) + o restaurar.cmd, numa pasta que só admin altera
    if (Test-Path -LiteralPath (Join-Path $H 'restaurar\boot.wim')) {
        Write-WOJa "$H\restaurar\boot.wim já existe (para refazer: RB_28 e depois este de novo)"
    } else {
        Invoke-WOAcao -Descricao "montar o WinPE de restauração (índice 1 de $H\sources\boot.wim + restaurar.cmd)" -Acao {
            [void](Initialize-WOPastaProtegida -Caminho (Split-Path $trabalho -Parent))
            [void](Initialize-WOPastaProtegida -Caminho $trabalho)
            if (Test-Path -LiteralPath $montagem) { $null = & dism.exe /English /Unmount-Image /MountDir:$montagem /Discard }
            Remove-Item -LiteralPath $wimNovo -Force -ErrorAction SilentlyContinue
            New-Item -ItemType Directory -Path $montagem -Force | Out-Null
            $null = & dism.exe /English /Export-Image /SourceImageFile:"$H\sources\boot.wim" /SourceIndex:1 /DestinationImageFile:$wimNovo /Compress:max
            if ($LASTEXITCODE -ne 0) { throw "dism /Export-Image saiu com $LASTEXITCODE" }
            $null = & dism.exe /English /Mount-Image /ImageFile:$wimNovo /Index:1 /MountDir:$montagem
            if ($LASTEXITCODE -ne 0) { throw "dism /Mount-Image saiu com $LASTEXITCODE" }
            try {
                # o .cmd é lido da pasta do projeto e gravado DENTRO da imagem; nada é executado aqui
                Copy-Item -LiteralPath $cmdFonte -Destination (Join-Path $montagem 'Windows\System32\restaurar.cmd') -Force
                # wimlib dentro do WinPE (a restauração copia a KODAK-WINDOWS para o disco interno): entra a cópia com
                # o SHA-256 conferido, nunca o arquivo da pasta que o usuário comum altera
                foreach ($w in @(@{ A = 'C:\Projetos\ferramentas\wimlib\wimlib-imagex.exe'; S = '401bf99d6dec2b749b464183f71d146327ae0856a968c309955f71a0c398a348' },
                                 @{ A = 'C:\Projetos\ferramentas\wimlib\libwim-15.dll';     S = '6480b53d4ecd4423af9e100fe15e3d2c3d114eff33fba07977e46c1ab124342e' })) {
                    $c = Copy-WOVerificado -Origem $w.A -Sha256 $w.S -Pasta (Join-Path $env:ProgramData 'WinOptimizador\wimlib')
                    try { Copy-Item -LiteralPath $c.Arquivo -Destination (Join-Path $montagem 'Windows\System32') -Force } finally { Remove-WOVerificado -Copia $c }
                }
                Set-Content -LiteralPath (Join-Path $montagem 'Windows\System32\startnet.cmd') -Encoding Ascii -Value @('wpeinit', 'X:\Windows\System32\restaurar.cmd')
                # as mesmas exclusões da cópia do 27 (paginação, hibernação, sombras, lixeira): o portátil cria as dele
                @('[ExclusionList]', '\$ntfs.log', '\hiberfil.sys', '\pagefile.sys', '\swapfile.sys', '\DumpStack.log.tmp',
                  '\System Volume Information', '\RECYCLER', '\$Recycle.Bin', '\Windows\CSC') |
                    Set-Content -LiteralPath (Join-Path $montagem 'Windows\System32\excluir.ini') -Encoding Ascii
                $null = & dism.exe /English /Unmount-Image /MountDir:$montagem /Commit
                if ($LASTEXITCODE -ne 0) { throw "dism /Unmount-Image /Commit saiu com $LASTEXITCODE" }
            } catch {
                $null = & dism.exe /English /Unmount-Image /MountDir:$montagem /Discard
                throw
            }
            $livre = (Get-Volume -DriveLetter $H.TrimEnd(':')).SizeRemaining
            if ((Get-Item -LiteralPath $wimNovo).Length -gt $livre - 50MB) { throw "o WinPE não cabe no $H (livre: $([math]::Round($livre/1MB)) MB)" }
            New-Item -ItemType Directory -Path (Join-Path $H 'restaurar') -Force | Out-Null
            Copy-Item -LiteralPath $wimNovo -Destination (Join-Path $H 'restaurar\boot.wim') -Force
        } | Out-Null
    }

    # 2) a entrada no menu de boot (UEFI; e no BCD do modo BIOS, se existir), copiando a do Windows Setup
    foreach ($arqBcd in @("$H\EFI\Microsoft\Boot\BCD", "$H\boot\BCD")) {
        if (-not (Test-Path -LiteralPath $arqBcd)) { continue }
        if (Get-EntradaRestaurar -Bcd $arqBcd) { Write-WOJa "entrada '$DESCRICAO' em $arqBcd"; continue }
        Invoke-WOAcao -Descricao "acrescentar '$DESCRICAO' ao menu de boot ($arqBcd)" -Acao {
            $saida = & bcdedit.exe /store $arqBcd /copy '{default}' /d $DESCRICAO | Out-String
            if ($saida -notmatch '\{[0-9a-fA-F-]{36}\}') { throw "bcdedit /copy não devolveu o identificador: $saida" }
            $id = $Matches[0]
            foreach ($campo in 'device', 'osdevice') {
                $null = & bcdedit.exe /store $arqBcd /set $id $campo "ramdisk=[boot]\restaurar\boot.wim,$RAMDISK"
                if ($LASTEXITCODE -ne 0) { throw "bcdedit /set $campo saiu com $LASTEXITCODE" }
            }
            $null = & bcdedit.exe /store $arqBcd /displayorder $id /addlast
            $null = & bcdedit.exe /store $arqBcd /set '{bootmgr}' displaybootmenu yes
        } | Out-Null
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
}
exit (Complete-WinOpt)
