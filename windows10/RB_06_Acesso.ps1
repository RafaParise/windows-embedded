<#
MÓDULO   : RB_06_Acesso
OBJETIVO : Reverter 06_Acesso — valores de UAC originais, conta de resgate desabilitada de novo (se o módulo a
           habilitou) e posses devolvidas (Restore-PosseTrustedInstaller).
RISCO    : BAIXO
REVERSÃO : rodar 06_Acesso.ps1 -Apply de novo
IMPACTO  : - EnableLUA / ConsentPromptBehaviorAdmin voltam ao estado original (hoje: ausentes → apagados).
           - Conta RID 500 volta a ficar desabilitada se estava assim antes.
           - Cada posse registrada em _baseline\posse_concedida.csv: ACL restaurada do arquivo salvo e posse
             devolvida ao dono ORIGINAL (em caminhos de sistema: NT SERVICE\TrustedInstaller).
           -PosseCaminho '<alvo>' restaura SÓ essa posse e não mexe em UAC/conta (uso no portão de teste).
TESTE    : Get-Acl '<alvo>' mostra o dono original; UAC volta a pedir consentimento.
#>
[CmdletBinding()]
param([switch]$Apply, [string]$PosseCaminho = '')

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '_lib\Posse.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_06_Acesso' -Apply:$Apply
try {
    Write-WOEtapa 'Posses concedidas (Restore-PosseTrustedInstaller)'
    $e = Restore-PosseTrustedInstaller -Caminho $PosseCaminho -Apply:(Test-WOApply)
    if ($e -gt 0) { (Get-WOContexto).Contadores.Erros += $e }

    if (-not $PosseCaminho) {
        Write-WOEtapa 'UAC e conta de resgate'
        $errosAntes = (Get-WOContexto).Contadores.Erros
        $estado = Read-WOEstado -Modulo '06_Acesso'
        $resto = Restore-WOEstadoCompleto -Modulo '06_Acesso'
        foreach ($r in $resto) {
            $v = ConvertTo-WOHashtable $r.Valor
            if ($r.Chave -eq 'admin|resgate') {
                $u = Get-LocalUser | Where-Object { $_.SID.Value -eq $v.Sid }
                if (-not $v.HabilitadaAntes -and $u.Enabled) {
                    [void](Invoke-WOAcao -Descricao "desabilitar de novo a conta '$($u.Name)' (estava desabilitada antes)" -Acao { Disable-LocalUser -SID $u.SID -ErrorAction Stop })
                } else { Write-WOJa "conta '$($u.Name)' no estado original" }
            } else { Write-WOAviso "item não reconhecido no estado: $($r.Chave)" }
        }
        if ((Test-WOApply) -and $null -ne $estado -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) { Move-WOEstadoRevertido -Modulo '06_Acesso' }
    }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
