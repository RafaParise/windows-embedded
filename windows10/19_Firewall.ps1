<#
MÓDULO   : 19_Firewall
OBJETIVO : DESATIVAR (não apagar) as regras de PERMISSÃO do firewall que apontam para programas que não existem
           mais no C: — sobras de cópias temporárias do ARENA (python.exe) e de versões antigas do WebView2.
RISCO    : BAIXO — desativar é reversível na hora; nenhuma regra é apagada. Ficam de fora: regras internas do
           Windows (grupo "@..."), regras de bloqueio, regras já desligadas e regras de programas em OUTROS discos
           (HD e SSD USB podem estar desconectados na hora da execução).
REVERSÃO : RB_19_Firewall.ps1 (religa exatamente as regras que este módulo desativou)
IMPACTO  : Nenhum programa que existe perde acesso à rede. Se um programa voltar a existir no mesmo caminho, o
           Windows pede a permissão de novo (um clique) em vez de liberar sozinho por uma regra antiga.
TESTE    : Steam, OBS, emuladores, Edge e o ARENA (se rodar de um caminho novo, o Windows pergunta) funcionando em
           rede; nenhuma regra ligada de PERMISSÃO para programa inexistente no C:. Prova de reversão (auditoria,
           regra 7): aplicar → RB_19 → as mesmas regras ligadas de novo → aplicar de novo; diff dos dois .reg
           (só o campo Active das regras muda). Revisão R19-3: o "Windows pergunta de novo" não foi provado — se um
           programa voltar ao mesmo caminho e ficar sem rede SEM perguntar, religar a regra (RB_19 ou wf.msc).
PROVA    : Conferida a cada execução: o caminho do programa (com variáveis expandidas) não existe. Em 05/10/2026:
           51 regras (48 do python.exe de cópias do ARENA em pastas temporárias/apagadas e 3 do msedgewebview2.exe
           de versões que o Edge já trocou).
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '19_Firewall' -Apply:$Apply
$ErrorActionPreference = 'Stop'

$ramoReg = 'HKLM\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules'

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE o módulo.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}

try {
    # Revisão R19-2: num processo de 32 bits, %SystemRoot%\system32 vira SysWOW64 e o Test-Path mentiria
    if (-not [Environment]::Is64BitProcess) { throw 'rode no PowerShell 5.1 de 64 bits (o de 32 bits enxerga outro system32)' }
    Write-WOEtapa 'Regras locais de permissão para programas que não existem mais no C:'
    # PersistentStore = regras locais (não as de política de grupo); uma consulta só para os filtros de programa
    $regras = @(Get-NetFirewallRule -PolicyStore PersistentStore -ErrorAction Stop)
    $programaDe = @{}
    foreach ($f in @(Get-NetFirewallApplicationFilter -All -PolicyStore PersistentStore -ErrorAction Stop)) { $programaDe[$f.InstanceID] = $f.Program }
    Write-WOInfo ("regras locais: {0}" -f $regras.Count)

    $alvos = @()
    foreach ($r in $regras) {
        if ("$($r.Enabled)" -ne 'True' -or "$($r.Action)" -ne 'Allow') { continue }   # só permissões ligadas
        if ("$($r.Group)" -like '@*') { continue }                                     # regras internas do Windows
        $prog = $programaDe[$r.Name]
        if (-not $prog -or $prog -in 'Any', 'System') { continue }
        $exp = [Environment]::ExpandEnvironmentVariables($prog)
        if ($exp -notmatch '^[Cc]:\\') { continue }                                     # outros discos podem estar desconectados
        if (Test-Path -LiteralPath $exp) { continue }
        $alvos += [pscustomobject]@{ Nome = $r.Name; Exibicao = $r.DisplayName; Direcao = "$($r.Direction)"; Programa = $exp }
    }
    Write-WOInfo ("candidatas: {0}" -f $alvos.Count)
    $alvos | Group-Object { Split-Path $_.Programa -Leaf } | ForEach-Object { Write-WOInfo ("  {0} × {1}" -f $_.Count, $_.Name) }

    if (-not $alvos.Count) { Write-WOJa 'nenhuma regra ligada de permissão para programa inexistente no C:'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        # Estado ORIGINAL (write-once): cada regra estava LIGADA; a volta religa exatamente estas
        foreach ($a in $alvos) {
            Save-WOEstado -Chave ("fw|{0}" -f $a.Nome) -Valor ([ordered]@{ Nome = $a.Nome; Exibicao = $a.Exibicao; Direcao = $a.Direcao; Programa = $a.Programa; Ligada = 'True' })
        }
        # Regra 8 da auditoria: lote L05 — ponto de restauração VERIFICADO e exportação .reg das regras antes
        Invoke-Etapa "ponto de restauração 'AUDITORIA-L05' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-L05' }
        $arqReg = Join-Path (Get-WORaiz) ('_baseline\registro\firewall_regras_antes_L05_{0}.reg' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        Invoke-Etapa ("exportar {0} para {1}" -f $ramoReg, (Split-Path $arqReg -Leaf)) {
            New-Item -ItemType Directory -Force -Path (Split-Path $arqReg -Parent) | Out-Null
            $s = & reg.exe export $ramoReg $arqReg /y 2>&1
            if ($LASTEXITCODE -ne 0) { throw ("reg export falhou: {0}" -f ($s -join ' ')) }
        }
        Write-WOEtapa 'Desativando (nenhuma regra é apagada)'
        foreach ($a in $alvos) {
            Invoke-Etapa ("desativar a regra '{0}' ({1}) — programa inexistente: {2}" -f $a.Exibicao, $a.Direcao, $a.Programa) {
                # Revisão R19-1: -Name aceita curinga e o nome das regras "Query User" embute o caminho: escapar
                $nomeEsc = [Management.Automation.WildcardPattern]::Escape($a.Nome)
                $alvoRegra = @(Get-NetFirewallRule -Name $nomeEsc -PolicyStore PersistentStore -ErrorAction Stop)
                if ($alvoRegra.Count -ne 1) { throw ("esperava 1 regra com esse nome, achei {0}" -f $alvoRegra.Count) }
                $alvoRegra[0] | Disable-NetFirewallRule -ErrorAction Stop
                if ("$((Get-NetFirewallRule -Name $nomeEsc -PolicyStore PersistentStore -ErrorAction Stop).Enabled)" -ne 'False') { throw 'a regra continua ligada' }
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
