<#
MÓDULO   : RB_30_Limpeza
OBJETIVO : Par de reversão do 30_Limpeza. O 30 só apaga cache e sobra regenerável: não há arquivo a devolver.
RISCO    : BAIXO (este script não muda nada)
REVERSÃO : —
IMPACTO  : nenhum. Caches voltam sozinhos com o uso; npm/uv/pip baixam de novo o que faltar.
TESTE    : —
NOTA     : o que poderia ser do usuário é a Lixeira do C:. Se algo dela fizer falta: ponto de restauração
           "ANTES-29-FAXINA" (Proteção do Sistema) NÃO guarda arquivos pessoais; a fonte é a cópia do Kodak (F:) ou
           o histórico de arquivos, se existir. O /ResetBase do WinSxS não tem volta (seção 11.1, aceito).
#>
[CmdletBinding()]
param([switch]$Apply)
if ($PSVersionTable.PSVersion.Major -ge 6) { Write-Host 'ERRO: rode no Windows PowerShell 5.1.' -ForegroundColor Red; exit 2 }
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_30_Limpeza' -Apply:$Apply
$e = Read-WOEstado -Modulo '30_Limpeza'
if ($e) { foreach ($k in $e.Keys) { Write-WOInfo ("{0}: {1}" -f $k, (ConvertTo-Json $e[$k] -Compress)) } }
Write-WOInfo 'O 30_Limpeza só apaga cache regenerável: nada a devolver (ver NOTA no cabeçalho).'
exit (Complete-WinOpt)
