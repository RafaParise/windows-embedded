<#
MÓDULO   : RB_18_DriverStore
OBJETIVO : Reverter 18_DriverStore — devolver ao repositório de drivers cada pacote que o 18 tirou, a partir da cópia
           exportada (lida de _baseline\estado\18_DriverStore.json).
RISCO    : BAIXO — só ACRESCENTA pacotes ao repositório (pnputil /add-driver, sem /install: nenhum dispositivo muda
           de driver).
REVERSÃO : rodar 18_DriverStore.ps1 -Apply de novo
IMPACTO  : ~327 MB voltam a ocupar o C:. Precisa do SSD USB conectado (a cópia fica nele).
TESTE    : cada pacote gravado volta a aparecer no repositório na MESMA pasta "<inf>_amd64_<hash>" e com o MESMO
           SHA-256 do INF (o número oemNN pode mudar — o Windows numera de novo ao importar).
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_18_DriverStore' -Apply:$Apply
$ErrorActionPreference = 'Stop'

function Invoke-Etapa {
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}
function Test-Presente {
    # Revisão RB18-1: identidade = SHA-256 do INF no repositório (conteúdo), conferida também pela pasta.
    # Nome do INF + versão NÃO bastam: oem7 (2015) e oem20 (2016) são ambos nvstusb.inf 6.14.13.4050.
    param($Item)
    foreach ($d in @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object { (Split-Path $_.OriginalFileName -Leaf) -ieq $Item.Original })) {
        $h = (Get-FileHash -LiteralPath $d.OriginalFileName -Algorithm SHA256 -ErrorAction Stop).Hash
        if ($h -and $h -eq $Item.HashInf) { return $true }
    }
    return $false
}

try {
    if (-not [Environment]::Is64BitProcess) { throw 'rode no PowerShell 5.1 de 64 bits' }
    Write-WOEtapa 'Devolvendo os pacotes gravados pelo 18_DriverStore'
    $estado = Read-WOEstado -Modulo '18_DriverStore'
    $chaves = @(); if ($estado) { $chaves = @($estado.Keys | Where-Object { $_ -like 'drv|*' }) }
    if (-not $chaves.Count) { Write-WOAviso 'Nenhum estado gravado por 18_DriverStore — nada a reverter (o módulo nunca rodou com -Apply?).' }
    else {
        $semHash = @($chaves | Where-Object { -not $estado[$_].HashInf })
        if ($semHash.Count) { throw ("estado sem SHA-256 do INF (gravado por versão antiga do 18): {0} — resolver à mão" -f ($semHash -join ', ')) }
        $faltam = @($chaves | Where-Object { -not (Test-Presente -Item $estado[$_]) })
        if ($faltam.Count) {
            Invoke-Etapa "ponto de restauração 'AUDITORIA-RB-L04' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-RB-L04' }
        }
        # Revisão RB-G: tentar TODOS os pacotes; erro conta e impede arquivar, mas não pula os outros
        foreach ($k in $chaves) {
            $it = $estado[$k]
            if (Test-Presente -Item $it) { Write-WOJa ("{0} ({1}) já está no repositório" -f $it.Original, $it.Repositorio); (Get-WOContexto).Contadores.JaNoAlvo++; continue }
            $inf = Join-Path $it.Backup $it.Original
            if (-not (Test-Path -LiteralPath $inf)) { Write-WOErro ("cópia ausente: {0} (o SSD USB está conectado com a mesma letra?)" -f $inf); (Get-WOContexto).Contadores.Erros++; continue }
            [void](Invoke-WOAcao -Descricao ("devolver {0} ({1}, versão {2}, {3}) ao repositório a partir de {4}" -f $it.Original, $it.Classe, $it.Versao, $it.Data, $it.Backup) -Acao {
                $r = & pnputil.exe /add-driver $inf 2>&1
                $codigoPnp = $LASTEXITCODE
                if (-not (Test-Presente -Item $it)) { throw ("o pacote não voltou (pnputil terminou com {0}): {1}" -f $codigoPnp, ($r -join ' ')) }
                $pasta = @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object { (Split-Path $_.OriginalFileName -Leaf) -ieq $it.Original } |
                           ForEach-Object { Split-Path (Split-Path $_.OriginalFileName -Parent) -Leaf }) -contains $it.Repositorio
                if (-not $pasta) { Write-WOAviso ("voltou com o mesmo conteúdo, mas em outra pasta do repositório (esperada: {0})" -f $it.Repositorio) }
            })
        }
        if ((Test-WOApply) -and ((Get-WOContexto).Contadores.Erros -eq 0)) { Move-WOEstadoRevertido -Modulo '18_DriverStore' }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
