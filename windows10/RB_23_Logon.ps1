<#
MÓDULO   : RB_23_Logon
OBJETIVO : Reverter 23_Logon — cada política volta ao valor lido antes (as que o módulo criou são apagadas), a imagem
           gerada sai (ou a anterior volta) e a pasta sai se foi o módulo que a criou e ficou vazia.
RISCO    : BAIXO
REVERSÃO : rodar 23_Logon.ps1 -Apply de novo
IMPACTO  : O logon volta a mostrar a imagem de fundo de antes. NoLockScreen e DisableAcrylicBackgroundOnLogon, que já
           existiam com 1 antes do módulo, continuam 1 (é o original deles).
TESTE    : _baseline\estado\23_Logon.json arquivado; Personalization sem LockScreenImage/LockScreenOverlaysDisabled
           (se não existiam); Win+L com o fundo de antes.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_23_Logon' -Apply:$Apply

try {
    Write-WOEtapa 'Revertendo o 23_Logon'
    $errosAntes = (Get-WOContexto).Contadores.Erros
    # Políticas (reg|), imagem (arq|) e chaves criadas (regkey|) voltam pela rotina genérica; a pasta fica para cá
    $resto = Restore-WOEstadoCompleto -Modulo '23_Logon'
    $naoReconhecidos = 0
    foreach ($r in $resto) {
        $v = ConvertTo-WOHashtable $r.Valor
        if ($r.Chave -eq 'logon|pasta') {
            if (-not $v.PastaExistia -and (Test-Path -LiteralPath $v.Pasta)) {
                if (@(Get-ChildItem -LiteralPath $v.Pasta -Force).Count -eq 0) {
                    [void](Invoke-WOAcao -Descricao "tirar a pasta $($v.Pasta) (criada pelo módulo, vazia)" -Acao { Remove-Item -LiteralPath $v.Pasta -Force -ErrorAction Stop })
                } else { Write-WOAviso "a pasta $($v.Pasta) tem outros arquivos — mantida (não apago o que não é do módulo)" }
            } else { Write-WOJa 'pasta da imagem ausente ou já existia antes'; (Get-WOContexto).Contadores.JaNoAlvo++ }
        } else { Write-WOAviso "item não reconhecido no estado: $($r.Chave)"; $naoReconhecidos++ }
    }
    # Restore-WOEstadoCompleto só arquiva sozinho quando não sobra item próprio do módulo: com 'logon|pasta', arquiva aqui
    if ((Test-WOApply) -and @($resto).Count -gt 0 -and $naoReconhecidos -eq 0 -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) {
        Move-WOEstadoRevertido -Modulo '23_Logon'
    } elseif ((Test-WOApply) -and @($resto).Count -eq 0 -and $null -ne (Read-WOEstado -Modulo '23_Logon') -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) {
        Move-WOEstadoRevertido -Modulo '23_Logon'
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
