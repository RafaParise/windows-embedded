<#
MÓDULO   : RB_15_Classico
OBJETIVO : Reverter 15_Classico — cores, papel de parede, modo escuro/claro, destaque, fontes, barra de tarefas,
           ícones e o tema gerado voltam ao estado lido antes da 1ª alteração.
RISCO    : BAIXO
REVERSÃO : rodar 15_Classico.ps1 -Apply de novo
IMPACTO  : Volta a foto da Terra como papel de parede, o modo escuro, o destaque azul padrão, Segoe UI 9 pt e
           os índices antigos das Shell Icons (inclusive os trocados). O tema "WinOpt Classico 98" é apagado.
           Fontes/medidas voltam por completo após sair e entrar.
TESTE    : Sair e entrar; Personalização mostra o tema anterior.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '_lib\Aparencia.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_15_Classico' -Apply:$Apply
try {
    Write-WOEtapa 'Restaurando aparência original'
    $errosAntes = (Get-WOContexto).Contadores.Erros
    $resto = Restore-WOEstadoCompleto -Modulo '15_Classico' -Arquivar
    # Efeitos gravados pela API (Fase 5): 'spi|<Nome>' com o valor lido antes da 1ª alteração
    $naoReconhecidos = 0
    foreach ($r in $resto) {
        if ($r.Chave -like 'spi|*') {
            $v = ConvertTo-WOHashtable $r.Valor
            $agoraSpi = Get-WOSpiBool -Get ([uint32]$v.Get)
            if ($agoraSpi -eq [bool]$v.Valor) { Write-WOJa ("{0} = {1} (original)" -f $v.Nome, $v.Valor); (Get-WOContexto).Contadores.JaNoAlvo++; continue }
            [void](Invoke-WOAcao -Descricao ("{0}: {1} -> {2} (original)" -f $v.Nome, $agoraSpi, $v.Valor) -Acao {
                Set-WOSpiBool -Set ([uint32]$v.Set) -Valor ([bool]$v.Valor)
                if ((Get-WOSpiBool -Get ([uint32]$v.Get)) -ne [bool]$v.Valor) { throw 'o valor não voltou' }
            })
        } else { Write-WOAviso "item não reconhecido no estado: $($r.Chave)"; $naoReconhecidos++ }
    }
    # Restore-WOEstadoCompleto só arquiva sozinho quando não sobra item próprio do módulo: com 'spi|', arquiva aqui
    if ((Test-WOApply) -and @($resto).Count -gt 0 -and $naoReconhecidos -eq 0 -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) {
        Move-WOEstadoRevertido -Modulo '15_Classico'
    }
    if ((Test-WOApply) -and (Get-WOContexto).Contadores.Aplicadas -gt 0) {
        $v = Update-WOAparenciaAoVivo
        Write-WOInfo ("ao vivo: SetSysColors={0} | papel de parede={1}" -f $v.Cores, $v.PapelDeParede)
    }
    Write-WOAviso 'Saia e entre de novo para fontes e medidas voltarem por completo.'
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
