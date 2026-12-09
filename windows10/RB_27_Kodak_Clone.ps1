<#
MÓDULO   : RB_27_Kodak_Clone
OBJETIVO : Desfazer a partição criada pelo 27: tirar a KODAK-WINDOWS e devolver o espaço à KODAK-DADOS.
RISCO    : MÉDIO (apaga a cópia do Windows que está na KODAK-WINDOWS; os dados da KODAK-DADOS não são tocados)
REVERSÃO : 27_Kodak_Clone.ps1 -Etapa Preparar -Apply (cria de novo) e -Etapa Atualizar -Apply (copia de novo)
IMPACTO  : o Kodak deixa de ter o Windows portátil; a KODAK-DADOS volta a ocupar o disco quase todo.
           NÃO volta (declarado no 27): o Windows antigo que o Kodak tinha antes da Preparar.
TESTE    : Get-Partition do Kodak sem a KODAK-WINDOWS; a KODAK-DADOS com o tamanho máximo e os dados lá.
USO      : .\RB_27_Kodak_Clone.ps1            (DryRun)
           .\RB_27_Kodak_Clone.ps1 -Apply     (pede a frase de confirmação)
#>
[CmdletBinding()]
param([switch]$Apply)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_27_Kodak_Clone' -Apply $Apply.IsPresent
try {
    $discoC = (Get-Partition -DriveLetter ($env:SystemDrive.TrimEnd(':'))).DiskNumber
    $vD = @(Get-Volume | Where-Object { $_.FileSystemLabel -eq 'KODAK-DADOS' -and $_.DriveLetter })
    if ($vD.Count -eq 0) { Write-WOJa 'não há KODAK-DADOS (a Preparar ainda não rodou): nada a desfazer'; return }
    if ($vD.Count -gt 1) { throw 'há mais de uma KODAK-DADOS com letra: confira no Gerenciamento de Disco' }
    $pD = Get-Partition -DriveLetter $vD[0].DriveLetter
    $disco = Get-Disk -Number $pD.DiskNumber
    if ($disco.BusType -ne 'USB' -or $disco.IsBoot -or $disco.IsSystem -or $disco.Number -eq $discoC) { throw 'a KODAK-DADOS não está no Kodak USB: recusado' }
    if (-not (Test-Path -LiteralPath ("{0}:\_dados-do-portatil\.kodak-portatil" -f $vD[0].DriveLetter))) { throw 'falta a marca do Kodak: recusado' }
    $pW = @(Get-Partition -DiskNumber $disco.Number | Where-Object { (Get-Volume -Partition $_ -ErrorAction SilentlyContinue).FileSystemLabel -eq 'KODAK-WINDOWS' })
    if ($pW.Count -eq 0) { Write-WOJa 'não há KODAK-WINDOWS no Kodak'; return }
    if ($pW.Count -gt 1) { throw 'há mais de uma KODAK-WINDOWS: confira no Gerenciamento de Disco' }
    if (Test-WOApply) {
        if ((Read-Host 'Para apagar a KODAK-WINDOWS digite exatamente: APAGAR KODAK-WINDOWS') -ne 'APAGAR KODAK-WINDOWS') { throw 'frase diferente: nada foi feito' }
    }
    $p = $pW[0]
    if (-not (Invoke-WOAcao -Descricao "apagar a partição KODAK-WINDOWS (disco $($disco.Number), partição $($p.PartitionNumber))" -Acao { Remove-Partition -DiskNumber $p.DiskNumber -PartitionNumber $p.PartitionNumber -Confirm:$false })) { throw 'parou: a partição não saiu' }
    $max = (Get-PartitionSupportedSize -DiskNumber $pD.DiskNumber -PartitionNumber $pD.PartitionNumber).SizeMax
    if (-not (Invoke-WOAcao -Descricao ("devolver o espaço: KODAK-DADOS para {0:N0} GB" -f ($max / 1GB)) -Acao { Resize-Partition -DiskNumber $pD.DiskNumber -PartitionNumber $pD.PartitionNumber -Size $max })) { throw 'parou: o espaço não voltou' }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
}
exit (Complete-WinOpt)
