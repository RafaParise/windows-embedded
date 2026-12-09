<#
MÓDULO   : 30_Limpeza
OBJETIVO : Limpar o que é só cache ou sobra (seção 11.1): temporários, miniaturas, relatórios de erro, cache da
           Otimização de Entrega, logs velhos do CBS, Lixeira do C:, caches de pacotes (npm, uv, pip) e a limpeza
           oficial do WinSxS. Deixa a cópia do Kodak menor e mais rápida de fazer.
RISCO    : BAIXO — tudo é regenerável. /ResetBase torna permanentes as atualizações já instaladas (seção 11.1, item 2).
REVERSÃO : RB_30_Limpeza.ps1 (não há o que devolver: cache volta sozinho; o que é do usuário é só a Lixeira —
           conferir antes)
IMPACTO  : O 1º uso depois fica um pouco mais lento: miniaturas refeitas, pacote npm/PyPI baixado de novo se faltar.
           A Lixeira do C: fica vazia. NÃO mexe (de propósito): Prefetch (apagar deixa boot e programas mais
           lentos), caches de shader (10.3: apagar = travadas), %SystemRoot%\Installer (11.2), arquivo de paginação.
TESTE    : Espaço livre do C: maior (o módulo mede antes e depois); Windows Update, OBS e jogos abrem normalmente.
FONTE    : DISM /StartComponentCleanup /ResetBase (learn.microsoft.com, "Clean up the WinSxS folder");
           Delete-DeliveryOptimizationCache; npm cache clean; uv cache prune; pip cache purge.
#>
[CmdletBinding()]
param([switch]$Apply, [switch]$SemWinSxS)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '30_Limpeza' -Apply:$Apply -RegistroProibido @('HKLM:\', 'HKCU:\')
$ErrorActionPreference = 'Stop'

function Get-MB { param([string]$P, [int]$Dias = 0)
    if (-not (Test-Path -LiteralPath $P)) { return 0 }
    $lim = (Get-Date).AddDays(-$Dias)
    return [math]::Round(((Get-ChildItem -LiteralPath $P -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $Dias -eq 0 -or $_.LastWriteTime -lt $lim } | Measure-Object Length -Sum).Sum) / 1MB)
}
# Apaga arquivos (mais velhos que N dias) de uma pasta, pulando o que estiver em uso; nunca segue junção/link.
# Percorre à mão: NUNCA entra em pasta que seja junção/link (o Get-ChildItem -Recurse do 5.1 pode seguir junção e
# apagar fora do alvo). Apaga arquivos mais velhos que o limite e, depois, as subpastas que ficaram vazias.
function Remove-Recursivo { param([string]$Pasta, [string]$Filtro, [string[]]$Pular, [bool]$Raiz = $false)
    if ($Pular -contains $Pasta.TrimEnd('\')) { return }
    try { $itens = [IO.DirectoryInfo]::new($Pasta).GetFileSystemInfos() } catch { return }
    foreach ($i in $itens) {
        if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($i -is [IO.DirectoryInfo]) { Remove-Recursivo -Pasta $i.FullName -Filtro $Filtro -Pular $Pular }
        elseif ($i.Name -like $Filtro -and $i.LastWriteTime -lt $script:limite) {
            try { $i.Attributes = 'Normal'; $i.Delete() } catch { $script:falhou++ }
        }
    }
    if (-not $Raiz) { try { if (-not [IO.DirectoryInfo]::new($Pasta).GetFileSystemInfos().Count) { [IO.Directory]::Delete($Pasta) } } catch { } }
}
function Clear-Pasta { param([string]$P, [int]$Dias, [string]$Filtro = '*', [string]$Motivo, [string[]]$Excluir = @())
    if (-not (Test-Path -LiteralPath $P)) { Write-WOJa "$P ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    if (Test-WOTemReparse -Caminho $P) { Write-WOErro "$P passa por junção/link: não limpo"; (Get-WOContexto).Contadores.Erros++; return }
    $mb = Get-MB $P $Dias
    if ($mb -eq 0) { Write-WOJa "$P sem nada a limpar"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    [void](Invoke-WOAcao -Descricao ("limpar {0} ({1} MB, arquivos com mais de {2} dia(s)) | {3}" -f $P, $mb, $Dias, $Motivo) -Acao {
        $script:limite = (Get-Date).AddDays(-$Dias); $script:falhou = 0
        $pular = @($Excluir | ForEach-Object { (Join-Path $P $_).TrimEnd('\') })
        Remove-Recursivo -Pasta $P -Filtro $Filtro -Pular $pular -Raiz $true
        if ($script:falhou) { Write-WOInfo "$($script:falhou) arquivo(s) em uso ficaram (normal)" }
    })
}
function Invoke-Ferramenta { param([string]$Exe, [string[]]$Argumentos, [string]$Motivo)
    $cmd = Get-Command $Exe -ErrorAction SilentlyContinue
    if (-not $cmd) { Write-WOInfo "$Exe não encontrado: pulado"; return }
    [void](Invoke-WOAcao -Descricao ("{0} {1} | {2}" -f $Exe, ($Argumentos -join ' '), $Motivo) -Acao {
        $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try { $s = & $cmd.Source @Argumentos 2>&1; $c = $LASTEXITCODE } finally { $ErrorActionPreference = $eap }
        @($s) | Select-Object -Last 3 | ForEach-Object { Write-WOInfo "$_" }
        if ($c -ne 0) { throw "$Exe terminou com código $c" }
    })
}

try {
    $livreAntes = (Get-Volume -DriveLetter C).SizeRemaining
    Write-WOInfo ("C: livre antes: {0:N1} GB" -f ($livreAntes / 1GB))

    Write-WOEtapa '1) Temporários, miniaturas, relatórios de erro, logs'
    Clear-Pasta -P $env:TEMP -Dias 1 -Motivo 'temporários do usuário (fora a pasta do Claude Code)' -Excluir @('claude')
    Clear-Pasta -P (Join-Path $env:SystemRoot 'Temp') -Dias 1 -Motivo 'temporários do Windows'
    Clear-Pasta -P (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Explorer') -Dias 0 -Filtro 'thumbcache_*.db' -Motivo 'miniaturas (o Explorer refaz)'
    Clear-Pasta -P (Join-Path $env:ProgramData 'Microsoft\Windows\WER') -Dias 0 -Motivo 'relatórios de erro já enviados/arquivados'
    Clear-Pasta -P (Join-Path $env:LOCALAPPDATA 'CrashDumps') -Dias 0 -Motivo 'despejos de travamento de programas'
    Clear-Pasta -P (Join-Path $env:SystemRoot 'Logs\CBS') -Dias 14 -Filtro 'CbsPersist_*' -Motivo 'logs antigos do servicing (o CBS.log atual fica)'

    Write-WOEtapa '2) Caches do Windows'
    [void](Invoke-WOAcao -Descricao 'cache da Otimização de Entrega (Delete-DeliveryOptimizationCache)' -Acao { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop })
    $dl = Join-Path $env:SystemRoot 'SoftwareDistribution\Download'
    if ((Get-MB $dl) -gt 0) { Write-WOInfo "SoftwareDistribution\Download tem $(Get-MB $dl) MB (atualização em andamento?): não mexo com o serviço vivo" } else { Write-WOJa 'SoftwareDistribution\Download vazia'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    $lix = Get-MB 'C:\$Recycle.Bin'
    if ($lix -gt 0) {
        # Clear-RecycleBin do 5.1 falha com "arquivo não encontrado" quando há item quebrado: apaga a pasta do PRÓPRIO
        # usuário em C:\$Recycle.Bin (o Windows recria), sem seguir junção.
        $sid = ([Security.Principal.WindowsIdentity]::GetCurrent()).User.Value
        $minha = Join-Path 'C:\$Recycle.Bin' $sid
        [void](Invoke-WOAcao -Descricao "esvaziar a Lixeira do C: deste usuário ($lix MB)" -Acao {
            try { Clear-RecycleBin -DriveLetter C -Force -ErrorAction Stop }
            catch {
                if (-not (Test-Path -LiteralPath $minha)) { throw "Lixeira deste usuário não encontrada ($minha)" }
                $script:limite = Get-Date; $script:falhou = 0
                Remove-Recursivo -Pasta $minha -Filtro '*' -Pular @() -Raiz $true
                if ($script:falhou) { Write-WOInfo "$($script:falhou) item(ns) da Lixeira em uso ficaram" }
            }
        })
    }
    else { Write-WOJa 'Lixeira do C: vazia'; (Get-WOContexto).Contadores.JaNoAlvo++ }

    Write-WOEtapa '3) Caches de pacotes de programação (baixados de novo se algum projeto pedir)'
    Invoke-Ferramenta -Exe 'npm.cmd' -Argumentos @('cache', 'clean', '--force') -Motivo ("npm-cache: {0} MB (o _npx dos servidores MCP fica)" -f (Get-MB (Join-Path $env:LOCALAPPDATA 'npm-cache\_cacache')))
    $uvVivo = @(Get-Process -Name 'uv', 'uvx' -ErrorAction SilentlyContinue)
    if ($uvVivo.Count) {
        Write-WOAdiado -Oque ("cache do uv ({0} MB)" -f (Get-MB (Join-Path $env:LOCALAPPDATA 'uv\cache'))) -PorQue ("o cache está trancado por {0} processo(s) uv vivo(s) — o servidor de memória (chroma-mcp) do Claude; forçar quebraria esse servidor" -f $uvVivo.Count) -ComoManual 'com o Claude Code fechado (ou logo depois de reiniciar, antes de abri-lo): uv cache prune  — ou rodar de novo: 30_Limpeza.ps1 -Apply -SemWinSxS'
    } else { Invoke-Ferramenta -Exe 'uv.exe' -Argumentos @('cache', 'prune') -Motivo ("uv: {0} MB; prune só tira o que nenhum ambiente usa" -f (Get-MB (Join-Path $env:LOCALAPPDATA 'uv\cache'))) }
    Invoke-Ferramenta -Exe 'pip.exe' -Argumentos @('cache', 'purge') -Motivo ("pip: {0} MB" -f (Get-MB (Join-Path $env:LOCALAPPDATA 'pip\cache')))

    Write-WOEtapa '4) WinSxS: limpeza oficial (seção 11.1, item 2)'
    if ($SemWinSxS) { Write-WOInfo 'pulado (-SemWinSxS)' }
    else {
        [void](Invoke-WOAcao -Descricao 'DISM /Online /Cleanup-Image /StartComponentCleanup /ResetBase (3,6 GB de cópias antigas; leva de 10 a 30 min)' -Acao {
            Invoke-WONativo -Arquivo 'dism.exe' -Argumentos @('/Online', '/Cleanup-Image', '/StartComponentCleanup', '/ResetBase', '/English') -Silencioso
        })
    }

    $livreDepois = (Get-Volume -DriveLetter C).SizeRemaining
    Write-WOInfo ("C: livre depois: {0:N1} GB (ganho {1:N1} GB)" -f ($livreDepois / 1GB), (($livreDepois - $livreAntes) / 1GB))
    if (Test-WOApply) { Save-WOEstado -Chave ("medida|{0}" -f (Get-Date -Format 'yyyyMMdd_HHmmss')) -Valor ([ordered]@{ LivreAntesGB = [math]::Round($livreAntes / 1GB, 1); LivreDepoisGB = [math]::Round($livreDepois / 1GB, 1) }) }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
