<#
MÓDULO   : RB_19_Firewall
OBJETIVO : Reverter 19_Firewall — religar exatamente as regras que o 19 desativou (lidas de
           _baseline\estado\19_Firewall.json).
RISCO    : BAIXO — só religa regras de permissão para programas que não existiam na hora da aplicação.
REVERSÃO : rodar 19_Firewall.ps1 -Apply de novo
IMPACTO  : As regras antigas voltam a ficar ligadas, como antes.
TESTE    : Get-NetFirewallRule -Name <nome> -PolicyStore PersistentStore → Enabled = True para cada regra gravada.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_19_Firewall' -Apply:$Apply
$ErrorActionPreference = 'Stop'

$ramoReg = 'HKLM\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules'

function Invoke-Etapa {
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}

try {
    Write-WOEtapa 'Religando as regras gravadas pelo 19_Firewall'
    $estado = Read-WOEstado -Modulo '19_Firewall'
    $chaves = @(); if ($estado) { $chaves = @($estado.Keys | Where-Object { $_ -like 'fw|*' }) }
    if (-not $chaves.Count) { Write-WOAviso 'Nenhum estado gravado por 19_Firewall — nada a reverter (o módulo nunca rodou com -Apply?).' }
    else {
        if (-not [Environment]::Is64BitProcess) { throw 'rode no PowerShell 5.1 de 64 bits' }
        $situacao = @{}
        foreach ($k in $chaves) {
            $n = $estado[$k].Nome
            # Revisão R19-1: -Name aceita curinga; o nome embute o caminho do programa
            $r = Get-NetFirewallRule -Name ([Management.Automation.WildcardPattern]::Escape($n)) -PolicyStore PersistentStore -ErrorAction SilentlyContinue
            $situacao[$n] = if ($r) { "$($r.Enabled)" } else { 'ausente' }
        }
        # Revisão RB19-1: regra sumida não impede religar as outras; conta erro e o estado não é arquivado.
        # NÃO importar o .reg inteiro (sobrescreveria regras que mudaram depois): ele serve só de consulta.
        foreach ($n in @($situacao.Keys | Where-Object { $situacao[$_] -eq 'ausente' })) {
            Write-WOErro ("regra gravada não existe mais: {0} — recriar só ela, consultando o .reg de _baseline\registro (não importar o arquivo inteiro)" -f $n)
            (Get-WOContexto).Contadores.Erros++
        }
        if (@($situacao.Values | Where-Object { $_ -eq 'False' }).Count) {
            Invoke-Etapa "ponto de restauração 'AUDITORIA-RB-L05' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-RB-L05' }
            $arqReg = Join-Path (Get-WORaiz) ('_baseline\registro\firewall_regras_antes_RB_L05_{0}.reg' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
            Invoke-Etapa ("exportar {0} para {1}" -f $ramoReg, (Split-Path $arqReg -Leaf)) {
                $s = & reg.exe export $ramoReg $arqReg /y 2>&1
                if ($LASTEXITCODE -ne 0) { throw ("reg export falhou: {0}" -f ($s -join ' ')) }
            }
        }
        foreach ($k in $chaves) {
            $it = $estado[$k]
            if ($situacao[$it.Nome] -eq 'True') { Write-WOJa ("regra '{0}' ligada" -f $it.Exibicao); (Get-WOContexto).Contadores.JaNoAlvo++; continue }
            if ($situacao[$it.Nome] -eq 'ausente') { continue }   # já contado como erro acima
            # Revisão RB-G: tentar todas; erro conta e impede arquivar, mas não pula as outras
            [void](Invoke-WOAcao -Descricao ("religar a regra '{0}' ({1}) — {2}" -f $it.Exibicao, $it.Direcao, $it.Programa) -Acao {
                $nomeEsc = [Management.Automation.WildcardPattern]::Escape($it.Nome)
                $alvoRegra = @(Get-NetFirewallRule -Name $nomeEsc -PolicyStore PersistentStore -ErrorAction Stop)
                if ($alvoRegra.Count -ne 1) { throw ("esperava 1 regra com esse nome, achei {0}" -f $alvoRegra.Count) }
                $alvoRegra[0] | Enable-NetFirewallRule -ErrorAction Stop
                if ("$((Get-NetFirewallRule -Name $nomeEsc -PolicyStore PersistentStore -ErrorAction Stop).Enabled)" -ne 'True') { throw 'a regra continua desligada' }
            })
        }
        if ((Test-WOApply) -and ((Get-WOContexto).Contadores.Erros -eq 0)) { Move-WOEstadoRevertido -Modulo '19_Firewall' }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
