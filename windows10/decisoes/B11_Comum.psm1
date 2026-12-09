<#
BIBLIOTECA : B11_Comum.psm1 — funções do par decisoes\B11_RestosWRB.ps1 / RB_B11_RestosWRB.ps1
OBJETIVO   : Montagens WIM, manifesto (tamanho + SHA-256), conferência, remoção SÓ do que está no manifesto,
             gravação forçada do cache do disco. As duas direções usam as MESMAS funções.
RISCO      : nenhum por si só (só oferece funções).
ORIGEM     : correções da revisão independente de 05/10/2026 (_auditoria\trabalho\revisao_L01_L02.md):
             B2/RB2 (hash nulo), B3 (código do DISM), B4/RB7 (cache do USB), B6/RB4 (junções), B7 (separador e
             montagem de leitura/gravação), B8 (apagar só o manifesto), RB1 (ConvertFrom-Json no PS 5.1).
#>

$script:Ignorados = @('_manifesto_B11.json', '_B11_em_andamento.json')

function Get-B11Montagens {
    # Imagens WIM montadas, lidas do DISM em inglês. Se o DISM falhar, PARA (sem isso, a imagem montada
    # entraria como "dado real" e não seria desmontada — achado B3).
    $saida = & dism.exe /English /Get-MountedWimInfo 2>&1
    if ($LASTEXITCODE -ne 0) { throw ("DISM /Get-MountedWimInfo falhou ({0}): {1}" -f $LASTEXITCODE, (($saida | Select-Object -Last 3) -join ' ')) }
    $lista = @(); $atual = $null
    foreach ($l in $saida) {
        $t = "$l"
        if ($t -match '^Mount Dir\s*:\s*(.+)$') { if ($atual) { $lista += $atual }; $atual = [ordered]@{ MountDir = $Matches[1].Trim() } }
        elseif ($atual -and $t -match '^Image File\s*:\s*(.+)$') { $atual.ImageFile = $Matches[1].Trim() }
        elseif ($atual -and $t -match '^Image Index\s*:\s*(\d+)') { $atual.Index = [int]$Matches[1] }
        elseif ($atual -and $t -match '^Mounted Read/Write\s*:\s*(\w+)') { $atual.ReadWrite = $Matches[1] }
        elseif ($atual -and $t -match '^Status\s*:\s*(.+)$') { $atual.Status = $Matches[1].Trim() }
    }
    if ($atual) { $lista += $atual }
    return $lista
}

function Test-B11Dentro {
    # "C:\WRB2" NÃO está dentro de "C:\WRB" (achado B7: comparar com separador)
    param([string]$Caminho, [string]$Base)
    $b = $Base.TrimEnd('\')
    return ($Caminho.TrimEnd('\') -ieq $b) -or $Caminho.StartsWith($b + '\', [StringComparison]::OrdinalIgnoreCase)
}

function Get-B11ArquivosReais {
    # Arquivos de verdade. As pastas de montagem (visão virtual da imagem) ficam de fora JÁ no primeiro nível.
    param([string]$Base, [string[]]$Excluir = @())
    foreach ($i in Get-ChildItem -LiteralPath $Base -Force -ErrorAction Stop) {
        if (@($Excluir | Where-Object { $_.TrimEnd('\') -ieq $i.FullName.TrimEnd('\') }).Count) { continue }
        if ($i.PSIsContainer) { Get-ChildItem -LiteralPath $i.FullName -Recurse -File -Force -ErrorAction Stop } else { $i }
    }
}

function Get-B11PontosDeReparse {
    # Junções e links simbólicos: o robocopy e o Remove-Item -Recurse do 5.1 poderiam segui-los (achado B6)
    param([string]$Base, [string[]]$Excluir = @())
    foreach ($i in Get-ChildItem -LiteralPath $Base -Force -ErrorAction Stop) {
        if (@($Excluir | Where-Object { $_.TrimEnd('\') -ieq $i.FullName.TrimEnd('\') }).Count) { continue }
        if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { $i; continue }
        if ($i.PSIsContainer) { Get-ChildItem -LiteralPath $i.FullName -Recurse -Force -ErrorAction Stop | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint } }
    }
}

function Get-B11Manifesto {
    # Caminho relativo, tamanho e SHA-256 de cada arquivo. Hash que falha ou vem vazio PARA tudo (achado B2:
    # no PS 5.1 o Get-FileHash é função e não herda o -ErrorAction Stop do script).
    param([string]$Base, [string[]]$Excluir = @())
    $itens = @(Get-B11ArquivosReais -Base $Base -Excluir $Excluir | Where-Object { $script:Ignorados -notcontains $_.Name } | Sort-Object FullName)
    $saida = foreach ($i in $itens) {
        $h = Get-FileHash -LiteralPath $i.FullName -Algorithm SHA256 -ErrorAction Stop
        if (-not $h -or [string]::IsNullOrEmpty($h.Hash)) { throw ("não consegui o SHA-256 de {0}" -f $i.FullName) }
        [pscustomobject]@{ rel = $i.FullName.Substring($Base.TrimEnd('\').Length).TrimStart('\'); bytes = [int64]$i.Length; sha256 = $h.Hash }
    }
    return @($saida)
}

function Compare-B11Manifesto {
    # '' = confere. Hash vazio nunca "confere" (achado B2).
    param($A, $B)
    if (@($A).Count -ne @($B).Count) { return ("quantidade diferente: {0} × {1}" -f @($A).Count, @($B).Count) }
    $hb = @{}
    foreach ($x in @($B)) { $hb[$x.rel.ToLowerInvariant()] = $x }
    foreach ($x in @($A)) {
        if ([string]::IsNullOrEmpty($x.sha256)) { return ("hash vazio na referência: {0}" -f $x.rel) }
        $y = $hb[$x.rel.ToLowerInvariant()]
        if (-not $y) { return ("falta: {0}" -f $x.rel) }
        if ([string]::IsNullOrEmpty($y.sha256)) { return ("hash vazio na cópia: {0}" -f $x.rel) }
        if ($y.bytes -ne $x.bytes -or $y.sha256 -ne $x.sha256) { return ("diferente: {0}" -f $x.rel) }
    }
    return ''
}

function Read-B11Manifesto {
    # No PS 5.1 o ConvertFrom-Json emite o array JSON como UM objeto: @(...) daria 1 elemento (achado RB1).
    param([string]$Arquivo)
    $m = [IO.File]::ReadAllText($Arquivo) | ConvertFrom-Json
    return @($m | ForEach-Object { $_ })
}

function Write-B11Cache {
    # Força a gravação do cache do volume no disco (achado B4: o E: é SSD por USB; sem isso, uma
    # desconexão logo depois perderia o que ainda estava só na memória).
    param([string]$Caminho)
    Write-VolumeCache -DriveLetter ($Caminho.Substring(0, 1)) -ErrorAction Stop
}

function Remove-B11PorManifesto {
    # Apaga SÓ os arquivos listados no manifesto (e os 2 arquivos de controle do B11), depois as pastas que
    # ficaram vazias, de baixo para cima, sem -Recurse. Se sobrar QUALQUER coisa, para (achados B6/B8).
    param([string]$Base, $Manifesto)
    foreach ($x in @($Manifesto)) {
        $p = Join-Path $Base $x.rel
        if (Test-Path -LiteralPath $p -PathType Leaf) { Remove-Item -LiteralPath $p -Force -ErrorAction Stop }
    }
    foreach ($n in $script:Ignorados) {
        $p = Join-Path $Base $n
        if (Test-Path -LiteralPath $p -PathType Leaf) { Remove-Item -LiteralPath $p -Force -ErrorAction Stop }
    }
    $pastas = @(Get-ChildItem -LiteralPath $Base -Recurse -Directory -Force -ErrorAction Stop | Sort-Object { $_.FullName.Length } -Descending)
    foreach ($d in $pastas) {
        if (-not ($d.Attributes -band [IO.FileAttributes]::ReparsePoint) -and -not @(Get-ChildItem -LiteralPath $d.FullName -Force).Count) {
            Remove-Item -LiteralPath $d.FullName -Force -ErrorAction Stop
        }
    }
    if (@(Get-ChildItem -LiteralPath $Base -Force -ErrorAction Stop).Count) { throw ("sobrou conteúdo fora do manifesto em {0} — nada mais foi apagado" -f $Base) }
    Remove-Item -LiteralPath $Base -Force -ErrorAction Stop
}

Export-ModuleMember -Function *-B11*
