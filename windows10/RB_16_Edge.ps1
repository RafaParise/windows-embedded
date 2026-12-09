<#
MÓDULO   : RB_16_Edge
OBJETIVO : Reverter 16_Edge — devolve cada política do Edge (máquina e usuário) ao valor ORIGINAL lido antes da 1ª alteração.
RISCO    : BAIXO
REVERSÃO : rodar 16_Edge.ps1 -Apply de novo
IMPACTO  : BrowserSignin volta a 0 onde era 0 (HKLM e HKCU): sem login no navegador e sem SSO no Edge.
TESTE    : edge://policy mostra BrowserSignin = 0 de novo (depois de reabrir o Edge).
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking

Initialize-WinOpt -Modulo 'RB_16_Edge' -Apply:$Apply
$carimbo = Get-Date -Format 'yyyyMMdd_HHmmss'
try {
    Write-WOEtapa 'Restaurando o estado original gravado pelo 16_Edge'
    if (Read-WOEstado -Modulo '16_Edge') {
        # Regra 8: ponto de restauração VERIFICADO e exportação .reg dos ramos antes de mexer; se falhar, nada muda
        if (-not (Invoke-WOAcao -Descricao "ponto de restauração 'AUDITORIA-RB-L01' (regra 8, verificado)" -Acao { New-WOPontoRestauracao -Descricao 'AUDITORIA-RB-L01' })) { throw 'sem ponto de restauração: nada foi alterado' }
        foreach ($nomeRamo in 'HKLM\SOFTWARE\Policies\Microsoft\Edge', 'HKCU\SOFTWARE\Policies\Microsoft\Edge') {
            $arq = Join-Path $PSScriptRoot ('_baseline\registro\edge_politicas_{0}_antes_RB_L01_{1}.reg' -f $nomeRamo.Substring(0, 4).ToLowerInvariant(), $carimbo)
            if (-not (Test-Path -LiteralPath ('Registry::' + $nomeRamo.Replace('HKLM', 'HKEY_LOCAL_MACHINE').Replace('HKCU', 'HKEY_CURRENT_USER')))) { continue }
            if (-not (Invoke-WOAcao -Descricao ("exportar {0} para {1}" -f $nomeRamo, (Split-Path $arq -Leaf)) -Acao {
                $r = & reg.exe export $nomeRamo $arq /y 2>&1
                if ($LASTEXITCODE -ne 0) { throw "reg export falhou: $r" } })) { throw 'sem exportação .reg: nada foi alterado' }
        }
    }
    $resto = Restore-WOEstadoCompleto -Modulo '16_Edge' -Arquivar
    foreach ($r in $resto) { Write-WOAviso "item não reconhecido no estado: $($r.Chave)" }
    if (Test-WOApply) { Write-WOAviso 'Feche e abra o Edge para ele reler as políticas.' }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
