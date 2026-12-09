<#
MÓDULO   : RB_14_Defender
OBJETIVO : Reverter 14_Defender — volta ao estado lido antes da 1ª alteração, MENOS o tempo real desligado.
RISCO    : BAIXO
REVERSÃO : rodar 14_Defender.ps1 -Apply de novo
IMPACTO  : - SignatureFallbackOrder, Acesso Controlado a Pastas e prioridade de CPU da varredura voltam ao original;
             a tarefa agendada de assinaturas é apagada;
           - remove SÓ as exclusões que o módulo criou (as que já existiam ficam).
           NÃO volta (de propósito): a política DisableRealtimeMonitoring=1 e a preferência local de tempo real
           desligado, que existiam antes do projeto. A seção 9.3 do CLAUDE.md trava o Defender ATIVO; devolver esse
           "original" seria criar um estado proibido (Classe C) — foi o alerta da revisão de segurança automática de
           04/10/2026 ("security-control-weakening"). Se um dia o dono quiser o tempo real desligado, é passo manual
           dele, fora deste projeto (9.3).
TESTE    : Get-MpPreference / Get-MpComputerStatus iguais ao _baseline\defender.txt, exceto o tempo real (LIGADO).
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_14_Defender' -Apply:$Apply
try {
    $errosAntes = (Get-WOContexto).Contadores.Erros
    $estado = Read-WOEstado -Modulo '14_Defender'
    # Seção 9.3 (Defender ativo, decisão travada): a política que DESLIGAVA o tempo real antes do projeto não volta.
    $itens = Restore-WOEstadoCompleto -Modulo '14_Defender' -Ignorar 'reg|*\Real-Time Protection|DisableRealtimeMonitoring'
    foreach ($i in $itens) {
        $v = ConvertTo-WOHashtable $i.Valor
        switch -Wildcard ($i.Chave) {
            'mp_rtp_local' {
                # O original era "tempo real desligado" (desvio da seção 9.3 achado na Fase 0). Não é devolvido.
                if ([bool]$v.DisableRealtimeMonitoring) {
                    Write-WOAviso 'tempo real: o original era DESLIGADO — não devolvido de propósito (CLAUDE.md 9.3: Defender ativo)'
                } else { Write-WOJa 'tempo real LIGADO (igual ao original)'; (Get-WOContexto).Contadores.JaNoAlvo++ }
            }
            'mp_cfa' {
                $alvoCfa = switch ([int]$v.Valor) { 1 { 'Enabled' } 2 { 'AuditMode' } 3 { 'BlockDiskModificationOnly' } 4 { 'AuditDiskModificationOnly' } default { 'Disabled' } }
                [void](Invoke-WOAcao -Descricao "Set-MpPreference -EnableControlledFolderAccess $alvoCfa (original)" -Acao {
                    Set-MpPreference -EnableControlledFolderAccess $alvoCfa -ErrorAction Stop
                    if ([int](Get-MpPreference).EnableControlledFolderAccess -ne [int]$v.Valor) { throw 'não voltou ao original (bloqueado?)' }
                })
            }
            'mp_lowcpu' {
                [void](Invoke-WOAcao -Descricao "Set-MpPreference -EnableLowCpuPriority $($v.Valor) (original)" -Acao {
                    Set-MpPreference -EnableLowCpuPriority ([bool]$v.Valor) -ErrorAction Stop
                    if ([bool](Get-MpPreference).EnableLowCpuPriority -ne [bool]$v.Valor) { throw 'não voltou ao original (bloqueado?)' }
                })
            }
            'mp_fallback' {
                [void](Invoke-WOAcao -Descricao "Set-MpPreference -SignatureFallbackOrder '$($v.Valor)' (original)" -Acao { Set-MpPreference -SignatureFallbackOrder $v.Valor -ErrorAction Stop })
            }
            'mp_excl_path|*' {
                if (@((Get-MpPreference).ExclusionPath) -notcontains $v.Caminho) { Write-WOJa "exclusão de pasta já ausente: $($v.Caminho)"; (Get-WOContexto).Contadores.JaNoAlvo++ }
                else { [void](Invoke-WOAcao -Descricao "Remove-MpPreference -ExclusionPath '$($v.Caminho)' (criada pelo módulo)" -Acao {
                    Remove-MpPreference -ExclusionPath $v.Caminho -ErrorAction Stop
                    if (@((Get-MpPreference).ExclusionPath) -contains $v.Caminho) { throw 'a exclusão continua (bloqueada?)' } }) }
            }
            'mp_excl_proc|*' {
                if (@((Get-MpPreference).ExclusionProcess) -notcontains $v.Caminho) { Write-WOJa "exclusão de processo já ausente: $($v.Caminho)"; (Get-WOContexto).Contadores.JaNoAlvo++ }
                else { [void](Invoke-WOAcao -Descricao "Remove-MpPreference -ExclusionProcess '$($v.Caminho)' (criada pelo módulo)" -Acao {
                    Remove-MpPreference -ExclusionProcess $v.Caminho -ErrorAction Stop
                    if (@((Get-MpPreference).ExclusionProcess) -contains $v.Caminho) { throw 'a exclusão continua (bloqueada?)' } }) }
            }
            'tarefa_criada|*' {
                if (Get-ScheduledTask -TaskPath $v.Caminho -TaskName $v.Nome -ErrorAction SilentlyContinue) {
                    [void](Invoke-WOAcao -Descricao "apagar tarefa $($v.Caminho)$($v.Nome) (criada pelo módulo)" -Acao { Unregister-ScheduledTask -TaskPath $v.Caminho -TaskName $v.Nome -Confirm:$false -ErrorAction Stop })
                } else { Write-WOJa "tarefa $($v.Nome) já não existe" }
            }
            default { Write-WOAviso "item não reconhecido no estado: $($i.Chave)" }
        }
    }
    if ((Test-WOApply) -and $null -ne $estado -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) { Move-WOEstadoRevertido -Modulo '14_Defender' }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
