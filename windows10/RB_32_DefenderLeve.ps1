<#
MÓDULO   : RB_32_DefenderLeve
OBJETIVO : Desfazer o 32_DefenderLeve: tirar as exclusões que ele criou, devolver as que ele removeu, devolver a
           política de notificações e o ícone da bandeja ao estado de antes.
RISCO    : BAIXO
REVERSÃO : 32_DefenderLeve.ps1 -Apply
IMPACTO  : O Defender volta a analisar a Steam e os caches; o ícone do escudo volta à bandeja no próximo logon.
TESTE    : Get-MpPreference | select -exp ExclusionPath igual ao de antes do 32.
NOTA     : com a Proteção contra Adulteração ligada, o Windows recusa mexer em exclusões: desligue-a pela tela antes.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_32_DefenderLeve' -Apply:$Apply
$ErrorActionPreference = 'Stop'
try {
    Write-WOEtapa 'Revertendo o 32_DefenderLeve'
    $errosAntes = (Get-WOContexto).Contadores.Erros
    $resto = Restore-WOEstadoCompleto -Modulo '32_DefenderLeve'
    $naoReconhecidos = 0
    foreach ($r in $resto) {
        $v = ConvertTo-WOHashtable $r.Valor
        if ($r.Chave -like 'mp_excl_path|*') {
            if (@((Get-MpPreference).ExclusionPath) -notcontains $v.Caminho) { Write-WOJa "exclusão $($v.Caminho) ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
            [void](Invoke-WOAcao -Descricao "tirar a exclusão criada pelo 32: $($v.Caminho)" -Acao { Remove-MpPreference -ExclusionPath $v.Caminho })
        } elseif ($r.Chave -like 'mp_excl_proc|*') {
            if (@((Get-MpPreference).ExclusionProcess) -notcontains $v.Caminho) { Write-WOJa "exclusão de processo $($v.Caminho) ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
            [void](Invoke-WOAcao -Descricao "tirar a exclusão de processo criada pelo 32: $($v.Caminho)" -Acao { Remove-MpPreference -ExclusionProcess $v.Caminho })
        } elseif ($r.Chave -like 'mp_excl_rem|*') {
            [void](Invoke-WOAcao -Descricao "devolver a exclusão removida pelo 32: $($v.Caminho) ($($v.Tipo))" -Acao {
                if ($v.Tipo -eq 'Process') { Add-MpPreference -ExclusionProcess $v.Caminho } else { Add-MpPreference -ExclusionPath $v.Caminho }
            })
        } else { Write-WOAviso "item não reconhecido no estado: $($r.Chave)"; $naoReconhecidos++ }
    }
    if ((Test-WOApply) -and $null -ne (Read-WOEstado -Modulo '32_DefenderLeve') -and $naoReconhecidos -eq 0 -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) {
        Move-WOEstadoRevertido -Modulo '32_DefenderLeve'
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
