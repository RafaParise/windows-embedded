<#
MÓDULO   : RB_17_Recursos
OBJETIVO : Reverter 17_Recursos — religar cada recurso opcional que estava LIGADO antes da 1ª aplicação (lido de
           _baseline\estado\17_Recursos.json), um por um.
RISCO    : BAIXO — os arquivos dos recursos continuam no Windows (o 17 não usa -Remove): a volta é local e o
           -LimitAccess impede o DISM de ir ao Windows Update.
REVERSÃO : rodar 17_Recursos.ps1 -Apply de novo
IMPACTO  : Depois do reinício voltam o Hyper-V (vmms, HNS, vEthernet, UDP 53, porta 2179), as Pastas de Trabalho e
           o SMB Direct — exatamente como estavam.
TESTE    : Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All = Enabled (ou EnablePending antes
           do reinício); idem para cada recurso gravado no estado. O estado só é arquivado com tudo "Enabled": se
           ficou pendente, reiniciar e rodar o RB_17 -Apply de novo. Depois, 02_Servicos.ps1 -Apply (o vmms volta
           Automático junto com o recurso; o 02 o quer Manual). hypervisorlaunchtype tem de continuar Off.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_17_Recursos' -Apply:$Apply
$ErrorActionPreference = 'Stop'

$ligados = @('Enabled', 'EnablePending')

function Invoke-Etapa {
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}

try {
    if (-not [Environment]::Is64BitProcess) { throw 'rode no PowerShell 5.1 de 64 bits' }
    Write-WOEtapa 'Religando os recursos gravados pelo 17_Recursos'
    $estado = Read-WOEstado -Modulo '17_Recursos'
    $chaves = @(); if ($estado) { $chaves = @($estado.Keys | Where-Object { $_ -like 'feat|*' }) }
    if (-not $chaves.Count) { Write-WOAviso 'Nenhum estado gravado por 17_Recursos — nada a reverter (o módulo nunca rodou com -Apply?).' }
    else {
        $todos = @(Get-WindowsOptionalFeature -Online)
        $estadoDe = @{}; foreach ($f in $todos) { $estadoDe[$f.FeatureName] = "$($f.State)" }
        $faltam = @($chaves | Where-Object { $ligados -notcontains $estadoDe[$estado[$_].Nome] })
        if ($faltam.Count) {
            Invoke-Etapa "ponto de restauração 'AUDITORIA-RB-L03' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-RB-L03' }
        }
        # Revisão RB17-2: o hypervisorlaunchtype é do 10_Grafico (original Off); religar o Hyper-V não pode mudá-lo
        $bcdAntes = Get-WOBcdValor -Nome 'hypervisorlaunchtype'
        # Revisão RB-G: na volta, tentar TODOS os recursos; erro conta e impede arquivar, mas não pula os outros
        foreach ($k in $chaves) {
            $nome = $estado[$k].Nome
            # Estado lido de novo a cada recurso: o -All de um recurso anterior pode já ter religado este (pai)
            $atual = "$((Get-WindowsOptionalFeature -Online -FeatureName $nome).State)"
            if ($ligados -contains $atual) { Write-WOJa ("{0} {1}" -f $nome, $atual); (Get-WOContexto).Contadores.JaNoAlvo++; continue }
            if ($atual -eq 'DisabledWithPayloadRemoved') { Write-WOErro ("{0} está sem os arquivos (payload removido): a volta precisaria de fonte externa — resolver à mão" -f $nome); (Get-WOContexto).Contadores.Erros++; continue }
            [void](Invoke-WOAcao -Descricao ("religar o recurso {0} (estava {1})" -f $nome, $estado[$k].Estado) -Acao {
                # -All religa os "pais" que o recurso exigir; -LimitAccess: só arquivos locais, sem Windows Update
                Enable-WindowsOptionalFeature -Online -FeatureName $nome -All -LimitAccess -NoRestart -ErrorAction Stop | Out-Null
                $agora = "$((Get-WindowsOptionalFeature -Online -FeatureName $nome).State)"
                if ($ligados -notcontains $agora) { throw ("depois do comando o estado ficou '{0}'" -f $agora) }
            })
        }
        $bcdDepois = Get-WOBcdValor -Nome 'hypervisorlaunchtype'
        if ("$bcdDepois" -ne "$bcdAntes") {
            Write-WOErro ("hypervisorlaunchtype mudou de '{0}' para '{1}' ao religar: rode 10_Grafico.ps1 -Apply (dono do valor, seção 10.5)" -f $bcdAntes, $bcdDepois)
            (Get-WOContexto).Contadores.Erros++
        }
        if ((Test-WOApply) -and ((Get-WOContexto).Contadores.Erros -eq 0)) {
            # Revisão RB17-1: só arquivar quando TODOS estiverem Enabled de fato (EnablePending ainda pode ser
            # desfeito pelo Windows no boot). Com algo pendente, o estado fica para a conferência pós-reinício.
            $pend = @($chaves | Where-Object { "$((Get-WindowsOptionalFeature -Online -FeatureName $estado[$_].Nome).State)" -ne 'Enabled' })
            if ($pend.Count) {
                Write-WOAviso ("REINÍCIO necessário: {0} recurso(s) ainda pendente(s). Depois do reinício rode RB_17_Recursos.ps1 -Apply de novo para conferir e arquivar o estado; e 02_Servicos.ps1 -Apply para o vmms voltar a Manual." -f $pend.Count)
            } else {
                Move-WOEstadoRevertido -Modulo '17_Recursos'
            }
        }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
