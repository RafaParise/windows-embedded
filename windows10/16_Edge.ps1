<#
MÓDULO   : 16_Edge
OBJETIVO : Políticas OFICIAIS do Microsoft Edge (ramos ...\Policies\Microsoft\Edge da máquina e do usuário). Hoje: decisão B-14 — tirar BrowserSignin=0.
RISCO    : BAIXO
REVERSÃO : RB_16_Edge.ps1 (devolve os valores exatos lidos antes: _baseline\estado\16_Edge.json)
IMPACTO  : Volta o comportamento padrão do Edge para login: o navegador pode entrar com uma conta e o SSO (entrar
           sozinho nos sites Microsoft/escola com a conta do Windows) volta a funcionar. A sincronização continua
           sendo escolha do usuário dentro do Edge. Nenhum efeito em jogo, gravação ou latência.
TESTE    : Reabrir o Edge → edge://policy sem "BrowserSignin" (nem em "Máquina" nem em "Usuário atual"); YouTube,
           Sala do Futuro e a conta escolar entram (docs\ROTEIRO-MANUAL.md, item 6).
FONTE    : https://learn.microsoft.com/deployedge/microsoft-edge-policies/browsersignin — 0 = "Disable browser
           sign-in": desliga o login no navegador e os "account-related services like sync and single sign-on (SSO)".
           Ausente = padrão (1, permitir). Pesquisa R3 (docs\PESQUISA-OTIMIZACOES.md).
NOTA     : O valor existe em HKLM E em HKCU (revisão independente, achado E1): o Edge lê os dois; se só o da máquina
           sair, vale o do usuário. Por isso os dois saem. A origem provável dos dois é o O&O ShutUp10 (opções do
           Edge da máquina e do usuário): reaplicar a cfg dele traria o 0 de volta (docs\CONFLITOS.md, C-16).
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '16_Edge' -Apply:$Apply

$alvos = [ordered]@{
    'HKLM:\SOFTWARE\Policies\Microsoft\Edge' = 'HKLM\SOFTWARE\Policies\Microsoft\Edge'
    'HKCU:\SOFTWARE\Policies\Microsoft\Edge' = 'HKCU\SOFTWARE\Policies\Microsoft\Edge'
}
$carimbo = Get-Date -Format 'yyyyMMdd_HHmmss'
try {
    Write-WOEtapa 'Decisão B-14 (aprovada pelo Rafael em 05/10/2026: "Faça todas as opções citadas acima: B-09, B-11, B-14, B-18")'
    # O HKCU deste processo elevado é o do usuário que o executa: conferir que é a conta de uso diário
    Write-WOInfo ("HKCU deste processo = usuário {0}\{1}" -f $env:USERDOMAIN, $env:USERNAME)
    $existentes = @($alvos.Keys | Where-Object { (Get-WOReg -Caminho $_ -Nome 'BrowserSignin').Existe })
    if ($existentes.Count) {
        # Regra 8: lote L01 — ponto de restauração VERIFICADO e exportação .reg dos ramos ANTES de mudar.
        # Se qualquer um falhar, nada é alterado.
        if (-not (Invoke-WOAcao -Descricao "ponto de restauração 'AUDITORIA-L01' (regra 8, verificado)" -Acao { New-WOPontoRestauracao -Descricao 'AUDITORIA-L01' })) { throw 'sem ponto de restauração: nada foi alterado' }
        foreach ($c in $existentes) {
            $nomeRamo = $alvos[$c]
            $arq = Join-Path $PSScriptRoot ('_baseline\registro\edge_politicas_{0}_antes_L01_{1}.reg' -f $nomeRamo.Substring(0, 4).ToLowerInvariant(), $carimbo)
            if (-not (Invoke-WOAcao -Descricao ("exportar {0} para {1}" -f $nomeRamo, (Split-Path $arq -Leaf)) -Acao {
                $r = & reg.exe export $nomeRamo $arq /y 2>&1
                if ($LASTEXITCODE -ne 0) { throw "reg export falhou: $r" } })) { throw 'sem exportação .reg: nada foi alterado' }
        }
    }
    # Tirar o valor (não gravar 1): "ausente" é o padrão documentado e deixa o Edge decidir como em qualquer PC
    foreach ($c in $alvos.Keys) {
        [void](Remove-WOReg -Caminho $c -Nome 'BrowserSignin' -Motivo 'B-14: 0 desliga o login no Edge e o SSO (doc oficial); a seção 13.3 exige logins funcionando')
    }
    if (Test-WOApply) { Write-WOAviso 'Feche e abra o Edge para ele reler as políticas (edge://policy → "Recarregar políticas").' }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
