<#
MÓDULO   : RB_Tarefa-Medicao
OBJETIVO : Reverter o ferramentas\Tarefa-Medicao.ps1: remover a tarefa \WinOptimizador\AUDITORIA-POS-REINICIO.
RISCO    : BAIXO — remove só a tarefa temporária criada pela auditoria (ponto de restauração antes).
REVERSÃO : Tarefa-Medicao.ps1 -Apply (cria de novo).
IMPACTO  : A medição automática depois do logon deixa de rodar.
TESTE    : Get-ScheduledTask -TaskPath '\WinOptimizador\' -TaskName 'AUDITORIA-POS-REINICIO' não encontra nada.
USO      : powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\ferramentas\RB_Tarefa-Medicao.ps1 [-Apply]
#>
[CmdletBinding()]
param([switch]$Apply)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
# A reversão é a própria remoção do script de origem (mesmo DryRun, mesmo ponto de restauração, mesmo log)
& (Join-Path $PSScriptRoot 'Tarefa-Medicao.ps1') -Remover -Apply:$Apply -PontoRestauracao 'AUDITORIA-RB-L00'
exit $LASTEXITCODE
