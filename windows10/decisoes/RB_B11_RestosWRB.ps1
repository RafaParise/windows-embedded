<#
MÓDULO   : RB_B11_RestosWRB
OBJETIVO : Reverter a decisão B-11: trazer a pasta de volta do destino para a origem (conferindo SHA-256) e remontar a
           imagem WIM só leitura no mesmo lugar, como estava antes.
RISCO    : MÉDIO — copia de volta, confere arquivo por arquivo, grava o cache e só então tira do destino os arquivos do
           manifesto; qualquer etapa que falhar INTERROMPE o script (o destino fica intacto).
REVERSÃO : decisoes\B11_RestosWRB.ps1 -Apply
IMPACTO  : ~19,2 GB voltam a ocupar o SSD do sistema; a imagem volta a ficar montada em C:\WRB\mount_ro.
TESTE    : a origem existe e confere com o manifesto; dism /Get-MountedWimInfo mostra a imagem montada (sem -SemRemontar).
RETOMADA : se a origem já voltou e confere, pula a cópia e segue para remontar e limpar. Se a ida foi interrompida antes
           do manifesto (há a marca _B11_em_andamento.json e a origem nunca foi apagada), só remonta e tira a cópia parcial.
USO      : powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\decisoes\RB_B11_RestosWRB.ps1 [-Apply] [-SemRemontar]
#>
[CmdletBinding()]
param([switch]$Apply, [switch]$SemRemontar)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
$Raiz = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $Raiz '_lib\WinOpt.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'B11_Comum.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_B11_RestosWRB' -Apply:$Apply
$ErrorActionPreference = 'Stop'

function Invoke-Etapa {
    # Qualquer etapa que falhe interrompe tudo: nunca tirar a cópia do destino sem a volta conferida.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}
function Invoke-Remontar {
    param($Item)
    if ($SemRemontar) { Write-WOInfo 'remontagem pulada (-SemRemontar)'; return }
    foreach ($mt in @($Item.Montagens)) {
        if (-not $mt -or -not $mt.ImageFile) { continue }
        $img = $mt.ImageFile; $idx = $mt.Index; $dir = $mt.MountDir
        if (@(Get-B11Montagens | Where-Object { $_.MountDir -ieq $dir }).Count) { Write-WOJa ("{0} já está montada em {1}" -f $img, $dir); continue }
        Invoke-Etapa ("remontar {0} (índice {1}) só leitura em {2}, como estava" -f $img, $idx, $dir) {
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            $r = & dism.exe /Mount-Image ("/ImageFile:{0}" -f $img) ("/Index:{0}" -f $idx) ("/MountDir:{0}" -f $dir) /ReadOnly 2>&1
            if ($LASTEXITCODE -ne 0) { throw ("DISM /Mount-Image falhou ({0}): {1}" -f $LASTEXITCODE, ($r -join ' ')) } }
    }
}

try {
    Write-WOEtapa 'Revertendo a decisão B-11'
    $estado = Read-WOEstado -Modulo 'B11_RestosWRB'
    $chaves = @(); if ($estado) { $chaves = @($estado.Keys | Where-Object { $_ -like 'pasta_movida|*' }) }
    if (-not $chaves.Count) { Write-WOAviso 'Nenhum estado gravado por B11_RestosWRB — nada a reverter.' }
    $pontoFeito = $false
    foreach ($k in $chaves) {
        $item = $estado[$k]
        $origem = $item.Origem.TrimEnd('\'); $destino = $item.Destino.TrimEnd('\')
        $manDestino = Join-Path $destino '_manifesto_B11.json'
        $marca = Join-Path $destino '_B11_em_andamento.json'
        Write-WOInfo ("pasta: {0} ← {1}" -f $origem, $destino)
        if (-not $pontoFeito) {
            Invoke-Etapa "ponto de restauração 'AUDITORIA-RB-L02' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-RB-L02' }
            $pontoFeito = $true
        }
        if (Test-Path -LiteralPath $manDestino) {
            $manifesto = Read-B11Manifesto -Arquivo $manDestino
            Write-WOInfo ("manifesto: {0} arquivos" -f $manifesto.Count)
            $reparse = @(Get-B11PontosDeReparse -Base $destino)
            if ($reparse.Count) { throw ("há junções/links em {0} (ex.: {1}) — não sigo" -f $destino, $reparse[0].FullName) }
            $copiar = $true
            if (Test-Path -LiteralPath $origem) {
                $dif = Compare-B11Manifesto -A $manifesto -B (Get-B11Manifesto -Base $origem)
                if ($dif) { throw ("{0} existe e NÃO confere com o manifesto ({1}) — resolver à mão" -f $origem, $dif) }
                $copiar = $false
                Write-WOAviso ("{0} já voltou e confere: retomando (remontar e limpar o destino)" -f $origem)
            }
            if ($copiar) {
                $logRobo = Join-Path (Get-WOContexto).DirLogs ('RB_B11_robocopy_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
                Invoke-Etapa ("copiar {0} → {1} (sem buffer, sem seguir junções, sem os arquivos de controle)" -f $destino, $origem) {
                    & robocopy.exe $destino $origem /E /COPY:DAT /DCOPY:DAT /J /XJ /R:2 /W:2 /NP /NFL /NDL /XF '_manifesto_B11.json' '_B11_em_andamento.json' ("/LOG:{0}" -f $logRobo) | Out-Null
                    if ($LASTEXITCODE -ge 8) { throw ("robocopy falhou (código {0}): ver {1}" -f $LASTEXITCODE, $logRobo) } }
                Invoke-Etapa ("gravar o cache do disco de origem ({0})" -f $origem.Substring(0, 2)) { Write-B11Cache -Caminho $origem }
                Invoke-Etapa 'conferir a volta arquivo por arquivo (tamanho e SHA-256) contra o manifesto' {
                    $dif = Compare-B11Manifesto -A $manifesto -B (Get-B11Manifesto -Base $origem)
                    if ($dif) { throw ("a volta NÃO confere ({0}) — o destino foi mantido" -f $dif) } }
            }
            Invoke-Remontar -Item $item
            Invoke-Etapa ("tirar de {0} só os arquivos do manifesto (o original conferido está em {1})" -f $destino, $origem) {
                Remove-B11PorManifesto -Base $destino -Manifesto $manifesto
                if (Test-Path -LiteralPath $destino) { throw ("{0} ainda existe" -f $destino) } }
        } elseif ((Test-Path -LiteralPath $origem) -and (Test-Path -LiteralPath $marca)) {
            # Ida interrompida ANTES do manifesto: a origem nunca foi apagada. Só remontar e tirar a cópia parcial.
            Write-WOAviso 'ida interrompida antes do manifesto: a origem está intacta; só remontar e tirar a cópia parcial'
            $reparse = @(Get-B11PontosDeReparse -Base $destino)
            if ($reparse.Count) { throw ("há junções/links em {0} — não apago a cópia parcial" -f $destino) }
            Invoke-Remontar -Item $item
            Invoke-Etapa ("tirar a cópia parcial {0} (a origem {1} está intacta)" -f $destino, $origem) { Remove-Item -LiteralPath $destino -Recurse -Force -ErrorAction Stop }
        } else {
            throw ("não achei o manifesto nem a marca em {0} — reverter à mão (o estado está em _baseline\estado\B11_RestosWRB.json)" -f $destino)
        }
    }
    if ($chaves.Count -and (Test-WOApply) -and ((Get-WOContexto).Contadores.Erros -eq 0)) { Move-WOEstadoRevertido -Modulo 'B11_RestosWRB' }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
