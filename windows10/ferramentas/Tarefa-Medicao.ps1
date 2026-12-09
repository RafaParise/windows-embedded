<#
MÓDULO   : Tarefa-Medicao (instrumentação temporária da auditoria — não é otimização)
OBJETIVO : Criar (ou remover) a tarefa \WinOptimizador\AUDITORIA-POS-REINICIO, que roda o ferramentas\Medir.ps1
           no logon e grava em _metricas\<lote>\pos_reinicio_<data>\ (protocolo: medir DEPOIS do logon).
RISCO    : BAIXO — tarefa nova, só de medição. Antes de mexer: ponto de restauração (regra 8).
           SEGURANÇA: a tarefa roda SEM ELEVAÇÃO (RunLevel Limited), com os direitos do próprio usuário. Assim ela
           não atravessa fronteira de privilégio: executar um script da pasta do projeto (que o usuário pode
           alterar) e gravar o resultado nela não dá a ninguém nada além do que o usuário já tem. As duas versões
           anteriores (elevada; elevada com cópia protegida) foram rejeitadas pela revisão automática de segurança
           de 05/10/2026 — escalada de privilégio e gravação privilegiada em pasta gravável — antes de qualquer -Apply.
           Custo: sem elevação, a contagem de tarefas e os eventos de boot do Medir ficam incompletos; esses dois
           itens são lidos depois, numa sessão elevada (não dependem do momento do logon).
REVERSÃO : RB_Tarefa-Medicao.ps1 (= este script com -Remover). A Fase 8 da auditoria remove a tarefa.
IMPACTO  : Depois de cada logon, por ~35 min, uma janela minimizada do PowerShell mede o sistema parado.
           Não abrir programas nesse tempo (o protocolo pede repouso).
TESTE    : Get-ScheduledTask -TaskPath '\WinOptimizador\' -TaskName 'AUDITORIA-POS-REINICIO' existe, com
           Principal.RunLevel = Limited; depois do próximo logon aparece _metricas\<lote>\pos_reinicio_<data>\medicao.json.
USO      : powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\ferramentas\Tarefa-Medicao.ps1 [-Apply] [-Lote antes] [-Remover]
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [string]$Lote = 'antes',
    [switch]$Remover,
    [string]$PontoRestauracao = 'AUDITORIA-L00'
)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
$Raiz = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $Raiz '_lib\WinOpt.psm1') -Force -DisableNameChecking
# Criar/remover a tarefa e o ponto de restauração exigem admin; a TAREFA em si roda sem elevação.
Initialize-WinOpt -Modulo 'Tarefa-Medicao' -Apply:$Apply
$ErrorActionPreference = 'Continue'

$caminho = '\WinOptimizador\'
$nome = 'AUDITORIA-POS-REINICIO'
$medir = Join-Path $Raiz 'ferramentas\Medir.ps1'
$saida = Join-Path $Raiz ("_metricas\{0}\pos_reinicio_{{data}}" -f $Lote)
$argumentos = ('-NoProfile -WindowStyle Minimized -ExecutionPolicy RemoteSigned -File "{0}" -Apply -Saida "{1}"' -f $medir, $saida)
$atual = Get-ScheduledTask -TaskPath $caminho -TaskName $nome -ErrorAction SilentlyContinue

function New-Ponto {
    # Regra 8 da auditoria: ponto de restauração antes de qualquer lote que mexa em tarefas.
    # Invoke-WOAcao devolve $false em erro: sem ponto de restauração, o script PARA sem mexer em nada.
    $ok = Invoke-WOAcao -Descricao ("ponto de restauração '{0}' (regra 8)" -f $PontoRestauracao) -Acao {
        Checkpoint-Computer -Description $PontoRestauracao -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
    }
    if (-not $ok) { Write-WOErro 'sem ponto de restauração: nada foi alterado'; exit (Complete-WinOpt) }
}

if ($Remover) {
    Write-WOEtapa 'Remover a tarefa temporária de medição'
    if (-not $atual) { Write-WOJa ("tarefa {0}{1} ausente" -f $caminho, $nome); (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        New-Ponto
        [void](Invoke-WOAcao -Descricao ("remover tarefa {0}{1}" -f $caminho, $nome) -Acao { Unregister-ScheduledTask -TaskPath $caminho -TaskName $nome -Confirm:$false -ErrorAction Stop })
    }
    exit (Complete-WinOpt)
}

Write-WOEtapa 'Criar a tarefa temporária de medição pós-reinício (sem elevação)'
$mesma = $atual -and (($atual.Actions | Select-Object -First 1).Arguments -eq $argumentos) -and ([string]$atual.Principal.RunLevel -eq 'Limited')
if ($mesma) {
    Write-WOJa ("tarefa {0}{1} já existe, sem elevação e com os mesmos argumentos (lote {2})" -f $caminho, $nome, $Lote)
    (Get-WOContexto).Contadores.JaNoAlvo++
    exit (Complete-WinOpt)
}
Save-WOEstado -Chave ("tarefa_auditoria|{0}{1}" -f $caminho, $nome) -Valor ([ordered]@{ Existia = [bool]$atual })
New-Ponto
$usuario = "{0}\{1}" -f $env:USERDOMAIN, $env:USERNAME
[void](Invoke-WOAcao -Descricao ("criar tarefa {0}{1}: no logon de {2}, SEM elevação (Limited), Medir.ps1 -Apply → {3}" -f $caminho, $nome, $usuario, $saida) -Acao {
    $acao = New-ScheduledTaskAction -Execute (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -Argument $argumentos -WorkingDirectory $Raiz
    $gatilho = New-ScheduledTaskTrigger -AtLogOn -User $usuario
    $quem = New-ScheduledTaskPrincipal -UserId $usuario -LogonType Interactive -RunLevel Limited
    # Uma execução por vez; até 1 h (o protocolo leva ~35 min)
    $cfg = New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Hours 1) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
    Register-ScheduledTask -TaskPath $caminho -TaskName $nome -Action $acao -Trigger $gatilho -Principal $quem -Settings $cfg `
        -Description 'Auditoria do WinOptimizador: mede o repouso depois do logon (ferramentas\Medir.ps1), sem elevação. Temporária: a Fase 8 remove.' -Force -ErrorAction Stop | Out-Null
})
exit (Complete-WinOpt)
