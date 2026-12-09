<#
MÓDULO   : RB_26_ExplorerClassico
OBJETIVO : Reverter 26_ExplorerClassico — tira o recurso Classic Explorer pelo MSI (só se foi o módulo que o pôs) e
           devolve cada configuração de HKCU\Software\OpenShell\ClassicExplorer ao valor lido antes.
RISCO    : BAIXO
REVERSÃO : rodar 26_ExplorerClassico.ps1 -Apply de novo
IMPACTO  : Janelas novas do Explorer voltam ao quadro "Windows 10" sem a barra clássica do Open-Shell.
           ORDEM: rodar ANTES do RB_20_OpenShell (o RB_20 desinstala o Open-Shell inteiro).
TESTE    : recurso ClassicExplorer = ausente (2); _baseline\estado\26_ExplorerClassico.json arquivado.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_26_ExplorerClassico' -Apply:$Apply

$codigoProduto = '{E7FAF594-3859-4121-9030-EDB2880E562F}'
$pastaMsi = Join-Path $env:ProgramData 'WinOptimizador\openshell'
function Get-EstadoRecurso([string]$f) { try { $i = New-Object -ComObject WindowsInstaller.Installer; return [int]$i.FeatureState($codigoProduto, $f) } catch { return -99 } }

try {
    Write-WOEtapa 'Revertendo o 26_ExplorerClassico'
    $estado = Read-WOEstado -Modulo '26_ExplorerClassico'
    if (-not $estado) { Write-WOAviso 'Nenhum estado gravado por 26_ExplorerClassico — nada a reverter.' }
    else {
        $errosAntes = (Get-WOContexto).Contadores.Erros
        # configurações (reg|) voltam pela rotina genérica; o recurso do MSI fica para cá
        $resto = Restore-WOEstadoCompleto -Modulo '26_ExplorerClassico'
        $naoReconhecidos = 0
        foreach ($r in $resto) {
            $v = ConvertTo-WOHashtable $r.Valor
            if ($r.Chave -eq 'openshell|classicexplorer') {
                if (-not $v.Instalado -and (Get-EstadoRecurso 'ClassicExplorer') -eq 3) {
                    $logMsi = Join-Path (Get-WOContexto).DirLogs ('RB_26_ExplorerClassico_msi_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
                    [void](Invoke-WOAcao -Descricao ("tirar o recurso ClassicExplorer (msiexec /i {0} REMOVE=ClassicExplorer /qn); log {1}" -f $codigoProduto, (Split-Path $logMsi -Leaf)) -Acao {
                        $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList '/i', $codigoProduto, 'REMOVE=ClassicExplorer', '/qn', '/norestart', ('/l*v "{0}"' -f $logMsi) -WorkingDirectory $pastaMsi -Wait -PassThru
                        if ($p.ExitCode -notin 0, 3010) { throw ("msiexec terminou com {0} (ver {1})" -f $p.ExitCode, $logMsi) }
                        if ((Get-EstadoRecurso 'ClassicExplorer') -eq 3) { throw 'o recurso ClassicExplorer continua instalado' }
                    })
                } else { Write-WOJa 'Classic Explorer ausente ou já estava instalado antes do módulo'; (Get-WOContexto).Contadores.JaNoAlvo++ }
            } else { Write-WOAviso "item não reconhecido no estado: $($r.Chave)"; $naoReconhecidos++ }
        }
        if ((Test-WOApply) -and $naoReconhecidos -eq 0 -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) { Move-WOEstadoRevertido -Modulo '26_ExplorerClassico' }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
