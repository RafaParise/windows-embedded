<#
MÓDULO   : RB_34_FirefoxFora
OBJETIVO : Desfazer o 34_FirefoxFora: devolver da quarentena (D:) as pastas (perfis) e o atalho, reimportar as chaves
           exportadas, devolver os valores soltos e recriar as tarefas "Firefox Background Update".
RISCO    : BAIXO — só devolve o que o 34 gravou em _baseline\estado\34_FirefoxFora.json.
REVERSÃO : 34_FirefoxFora.ps1 -Apply de novo
IMPACTO  : Os restos do Firefox voltam exatamente como estavam (inclusive os protocolos http/https/mailto do usuário
           apontando para um firefox.exe que não existe).
TESTE    : %APPDATA%\Mozilla volta; as 3 tarefas reaparecem em \Mozilla\ no Agendador.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_34_FirefoxFora' -Apply:$Apply -RegistroProibido @('HKLM:\SOFTWARE\Policies')
$ErrorActionPreference = 'Stop'

$QUAR_RAIZ = 'D:\_quarentena_WinOptimizador'
function Get-Sha256 { param([string]$Arquivo)
    $h = [Security.Cryptography.SHA256]::Create(); $s = [IO.File]::OpenRead($Arquivo)
    try { return ([BitConverter]::ToString($h.ComputeHash($s)) -replace '-', '') } finally { $s.Dispose(); $h.Dispose() }
}
# Só restaura com poder de administrador o que vem de pasta protegida e com o SHA-256 gravado na hora da exportação.
function Assert-Confiavel { param([string]$Chave, $Item, [string]$Arquivo)
    if (-not (Test-WOPastaProtegida -Caminho $QUAR_RAIZ)) { throw "a quarentena $QUAR_RAIZ não está protegida (outro usuário pode gravar): recusado" }
    $esperado = $Item.Sha
    if (-not $esperado) { $s = Read-WOEstado -Modulo '34_FirefoxFora'; if ($s -and $s.Contains("sha|$Chave")) { $esperado = (ConvertTo-WOHashtable $s["sha|$Chave"]).Sha } }
    if (-not $esperado) { throw "sem SHA-256 gravado para ${Arquivo}: recusado (importe à mão depois de conferir o conteúdo)" }
    if ((Get-Sha256 $Arquivo) -ne $esperado) { throw "o arquivo $Arquivo MUDOU desde a exportação (SHA-256 diferente): recusado" }
}

try {
    Write-WOEtapa 'Revertendo o 34_FirefoxFora'
    $errosAntes = (Get-WOContexto).Contadores.Erros
    # reg| (valores soltos apagados pelo Remove-WOReg) voltam pela rotina genérica
    $resto = Restore-WOEstadoCompleto -Modulo '34_FirefoxFora'
    $naoReconhecidos = 0
    foreach ($r in $resto) {
        $v = ConvertTo-WOHashtable $r.Valor
        switch -Wildcard ($r.Chave) {
            'quar|*' {
                if (-not (Test-Path -LiteralPath $v.Destino)) {
                    if (Test-Path -LiteralPath $v.Origem) { Write-WOJa "$($v.Origem) no lugar (quarentena já devolvida)"; (Get-WOContexto).Contadores.JaNoAlvo++ }
                    else { Write-WOErro "quarentena ausente: $($v.Destino)"; (Get-WOContexto).Contadores.Erros++ }
                    break
                }
                # Origem que ainda existe pode ser uma origem apagada PELA METADE (o 34 copia, confere e só então apaga):
                # junta sem sobrescrever o que existe (/XC /XN /XO) e só então tira a quarentena (revisão de 29/11).
                $junta = Test-Path -LiteralPath $v.Origem
                $desc = if ($junta) { "completar $($v.Origem) com o que falta da quarentena (sem sobrescrever)" } else { "devolver $($v.Origem) da quarentena" }
                [void](Invoke-WOAcao -Descricao $desc -Acao {
                    $extra = if ($junta) { @('/XC', '/XN', '/XO') } else { @() }
                    $null = & robocopy.exe $v.Destino $v.Origem /E /COPY:DATSO /DCOPY:DAT /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS /NP @extra
                    if ($LASTEXITCODE -ge 8) { throw "robocopy falhou ($LASTEXITCODE): a quarentena fica" }
                    Remove-Item -LiteralPath $v.Destino -Recurse -Force
                })
            }
            'quarq|*' {
                if (Test-Path -LiteralPath $v.Origem) { Write-WOJa "$($v.Origem) já existe"; (Get-WOContexto).Contadores.JaNoAlvo++; break }
                [void](Invoke-WOAcao -Descricao "devolver o arquivo $($v.Origem)" -Acao { Move-Item -LiteralPath $v.Destino -Destination $v.Origem })
            }
            'regexp|*' {
                [void](Invoke-WOAcao -Descricao "reimportar a chave $($v.Chave)" -Acao {
                    Assert-Confiavel -Chave $r.Chave -Item $v -Arquivo $v.Arquivo
                    # reg import escreve o SUCESSO na saída de erro (armadilha conhecida): vale o código de saída
                    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
                    try { $null = & reg.exe import $v.Arquivo 2>&1; $c = $LASTEXITCODE } finally { $ErrorActionPreference = $eap }
                    if ($c -ne 0) { throw "reg import falhou ($c)" }
                })
            }
            'taskxml|*' {
                if (Get-ScheduledTask -TaskPath $v.Caminho -TaskName $v.Nome -ErrorAction SilentlyContinue) { Write-WOJa "tarefa $($v.Caminho)$($v.Nome) existe"; (Get-WOContexto).Contadores.JaNoAlvo++; break }
                [void](Invoke-WOAcao -Descricao "recriar a tarefa $($v.Caminho)$($v.Nome)" -Acao {
                    Assert-Confiavel -Chave $r.Chave -Item $v -Arquivo $v.Xml
                    Register-ScheduledTask -TaskPath $v.Caminho -TaskName $v.Nome -Xml ([IO.File]::ReadAllText($v.Xml)) | Out-Null
                })
            }
            'fw|*' {
                if (Get-NetFirewallRule -Name $v.Name -ErrorAction SilentlyContinue) { Write-WOJa "regra $($v.DisplayName) existe"; (Get-WOContexto).Contadores.JaNoAlvo++; break }
                [void](Invoke-WOAcao -Descricao "recriar a regra de firewall $($v.DisplayName) ($($v.Direction))" -Acao {
                    $p = @{ Name = $v.Name; DisplayName = $v.DisplayName; Direction = $v.Direction; Action = $v.Action; Profile = $v.Profile; Enabled = $v.Enabled }
                    if ($v.Program -and $v.Program -ne 'Any') { $p.Program = $v.Program }
                    if ($v.Protocol -and $v.Protocol -ne 'Any') { $p.Protocol = $v.Protocol }
                    if ($v.LocalPort -and @($v.LocalPort) -notcontains 'Any') { $p.LocalPort = @($v.LocalPort) }
                    New-NetFirewallRule @p | Out-Null
                })
            }
            'env|*' {
                [void](Invoke-WOAcao -Descricao "devolver a variável $($v.Nome)=$($v.Valor) ($($v.Escopo))" -Acao { [Environment]::SetEnvironmentVariable($v.Nome, $v.Valor, $v.Escopo) })
            }
            'sha|*' { }   # marcas de conferência, usadas por Assert-Confiavel
            default { Write-WOAviso "item não reconhecido no estado: $($r.Chave)"; $naoReconhecidos++ }
        }
    }
    if ((Test-WOApply) -and $null -ne (Read-WOEstado -Modulo '34_FirefoxFora') -and $naoReconhecidos -eq 0 -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) {
        Move-WOEstadoRevertido -Modulo '34_FirefoxFora'
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
