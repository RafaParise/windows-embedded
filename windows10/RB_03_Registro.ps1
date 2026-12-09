<#
MÓDULO   : RB_03_Registro
OBJETIVO : Reverter 03_Registro usando os .reg exportados pelo baseline + o estado original gravado.
RISCO    : BAIXO
REVERSÃO : rodar 03_Registro.ps1 -Apply de novo
IMPACTO  : 1) reg import _baseline\registro\mm_profile.reg e priority_ctrl.reg (ramos inteiros, como
              estavam antes do projeto);
           2) valores que o módulo CRIOU (não existiam no baseline) são removidos — o reg import sozinho
              não apaga valores novos;
           3) confere cada valor contra o estado original gravado pelo módulo.
TESTE    : LatencyMon idle 10 min de novo.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_03_Registro' -Apply:$Apply
try {
    $dir = Join-Path (Get-WORaiz) '_baseline\registro'
    Write-WOEtapa 'Passo 1 — reg import dos ramos exportados pelo baseline'
    foreach ($f in 'mm_profile.reg', 'priority_ctrl.reg') {
        $p = Join-Path $dir $f
        if (-not (Test-Path -LiteralPath $p)) { Write-WOErro "ausente: $p — rode 00_Baseline.ps1 (sem ele, só o passo 2 roda)"; (Get-WOContexto).Contadores.Erros++; continue }
        [void](Invoke-WOAcao -Descricao "reg import $f" -Acao { [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\reg.exe" -Argumentos @('import', $p)) })
    }
    Write-WOEtapa 'Passo 2 — estado original gravado pelo 03_Registro (remove valores criados, confere os demais)'
    $resto = Restore-WOEstadoCompleto -Modulo '03_Registro' -Arquivar
    foreach ($r in $resto) { Write-WOAviso "item não reconhecido no estado: $($r.Chave)" }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
