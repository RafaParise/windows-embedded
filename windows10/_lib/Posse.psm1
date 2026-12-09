<#
BIBLIOTECA : Posse.psm1 — posse PONTUAL de pastas/arquivos (seção 9.2), usada por 06_Acesso e RB_06_Acesso.
REGRAS     : - nunca recursiva (só o objeto informado);
             - recusa C:\Windows, System32, SysWOW64 e WinSxS (e qualquer coisa dentro de WinSxS);
             - outros caminhos dentro de C:\Windows só com -PermitirSistema (decisão sua, nunca do agente);
             - ACL salva com "icacls /save" ANTES de mexer; o dono original vai para o CSV (o /save não guarda dono);
             - SIDs, não nomes localizados: Administradores = *S-1-5-32-544, TrustedInstaller = *S-1-5-80-9560...
#>

$script:SID_ADMINS = 'S-1-5-32-544'
$script:SID_TI     = 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'

function Get-PosseRaiz { return (Split-Path -Parent $PSScriptRoot) }
function Get-PosseCsv  { return (Join-Path (Get-PosseRaiz) '_baseline\posse_concedida.csv') }

function Test-CaminhoProibido {
    param([string]$Caminho, [switch]$PermitirSistema)
    $c = [IO.Path]::GetFullPath($Caminho).TrimEnd('\').ToLowerInvariant()
    $win = $env:SystemRoot.TrimEnd('\').ToLowerInvariant()
    $proibidos = @($win, "$win\system32", "$win\syswow64", "$win\winsxs")
    if ($proibidos -contains $c) { return "raiz protegida ($c) — seção 8: nunca alterar ACL de C:\Windows, System32 ou WinSxS" }
    if ($c.StartsWith("$win\winsxs\")) { return 'dentro do WinSxS — store de componentes nunca tem ACL alterada' }
    if ($c.StartsWith("$win\") -and -not $PermitirSistema) { return 'caminho dentro de C:\Windows — só com -PermitirSistema (decisão manual sua, não do agente)' }
    return $null
}

function Get-DonoSid {
    param([string]$Caminho)
    $acl = Get-Acl -LiteralPath $Caminho
    try { return ([Security.Principal.NTAccount]$acl.Owner).Translate([Security.Principal.SecurityIdentifier]).Value } catch { return $acl.Owner }
}

function Grant-PosseTemporaria {
    <#
    .SYNOPSIS  Dá a posse de UM arquivo/pasta ao grupo Administradores (*S-1-5-32-544), sem recursão,
               salvando antes a ACL em _baseline\acl\ e registrando em _baseline\posse_concedida.csv.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Caminho, [switch]$Apply, [switch]$PermitirSistema)
    if (-not (Test-Path -LiteralPath $Caminho)) { throw "não existe: $Caminho" }
    $full = [IO.Path]::GetFullPath($Caminho).TrimEnd('\')
    $bloq = Test-CaminhoProibido -Caminho $full -PermitirSistema:$PermitirSistema
    if ($bloq) { Write-Host "[BLOQUEADO] posse de $full — $bloq" -ForegroundColor Red; return $false }

    $donoSid = Get-DonoSid -Caminho $full
    if ($donoSid -eq $script:SID_ADMINS) { Write-Host "[=]  já no alvo: $full já pertence a Administradores" -ForegroundColor DarkGreen; return $true }
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $dirAcl = Join-Path (Get-PosseRaiz) '_baseline\acl'
    $nomeArq = ('acl_{0}_{1}.txt' -f (($full -replace '[:\\/ ]', '_').Trim('_')), $stamp)
    $arqAcl = Join-Path $dirAcl $nomeArq
    if (-not $Apply) {
        Write-Host "[DRYRUN] faria: icacls `"$full`" /save `"$arqAcl`" /t ; icacls `"$full`" /setowner *$($script:SID_ADMINS) (dono atual: $donoSid; sem recursão) ; registrar em posse_concedida.csv" -ForegroundColor Magenta
        return $true
    }
    if (-not (Test-Path -LiteralPath $dirAcl)) { New-Item -ItemType Directory -Path $dirAcl -Force | Out-Null }
    # 1) backup da ACL com /t (regra 5.8, literal). O /t só LÊ a árvore para o arquivo de backup —
    #    a mudança de posse abaixo continua NÃO recursiva (só o objeto informado).
    $o = & "$env:SystemRoot\System32\icacls.exe" $full /save $arqAcl /t /c 2>&1
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $arqAcl)) { throw "icacls /save falhou — posse NÃO alterada: $o" }
    # 2) registrar ANTES de mudar (se a mudança falhar no meio, o rollback ainda sabe o que fazer)
    $csv = Get-PosseCsv
    $linha = [pscustomobject]@{ Data = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); Caminho = $full; DonoOriginalSid = $donoSid; ArquivoAcl = $arqAcl; Restaurado = 'nao' }
    $linha | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8 -Append
    # 3) posse ao grupo Administradores, por SID, sem recursão
    $o = & "$env:SystemRoot\System32\icacls.exe" $full /setowner "*$($script:SID_ADMINS)" 2>&1
    if ($LASTEXITCODE -ne 0) { throw "icacls /setowner falhou: $o" }
    Write-Host "[OK] posse de $full -> Administradores (*$($script:SID_ADMINS)); ACL salva em $nomeArq" -ForegroundColor Green
    return $true
}

function Restore-PosseTrustedInstaller {
    <#
    .SYNOPSIS  Desfaz Grant-PosseTemporaria: restaura a ACL salva e devolve a posse ao dono ORIGINAL
               registrado no CSV (em caminhos de sistema, NT SERVICE\TrustedInstaller).
    #>
    [CmdletBinding()]
    param([string]$Caminho = '', [switch]$Apply)
    $csv = Get-PosseCsv
    if (-not (Test-Path -LiteralPath $csv)) { Write-Host '    nenhuma posse concedida registrada (posse_concedida.csv ausente).' -ForegroundColor Gray; return 0 }
    $linhas = @(Import-Csv -LiteralPath $csv)
    $erros = 0
    for ($i = $linhas.Count - 1; $i -ge 0; $i--) {
        $l = $linhas[$i]
        if ($l.Restaurado -eq 'sim') { continue }
        if ($Caminho -and ($l.Caminho -ne [IO.Path]::GetFullPath($Caminho).TrimEnd('\'))) { continue }
        $dono = $l.DonoOriginalSid; if (-not $dono) { $dono = $script:SID_TI }
        if (-not $Apply) { Write-Host "[DRYRUN] faria: icacls (pai) /restore `"$($l.ArquivoAcl)`" ; icacls `"$($l.Caminho)`" /setowner *$dono" -ForegroundColor Magenta; continue }
        if (-not (Test-Path -LiteralPath $l.Caminho)) { Write-Host "[!]  $($l.Caminho) não existe mais — marcado como restaurado" -ForegroundColor Yellow; $l.Restaurado = 'sim'; continue }
        # /restore precisa ser executado na pasta-PAI (o arquivo de ACL guarda o nome relativo do objeto)
        $pai = Split-Path -Parent $l.Caminho
        $o1 = & "$env:SystemRoot\System32\icacls.exe" $pai /restore $l.ArquivoAcl 2>&1; $c1 = $LASTEXITCODE
        $o2 = & "$env:SystemRoot\System32\icacls.exe" $l.Caminho /setowner "*$dono" 2>&1; $c2 = $LASTEXITCODE
        if ($c1 -eq 0 -and $c2 -eq 0) { $l.Restaurado = 'sim'; Write-Host "[OK] $($l.Caminho): ACL restaurada e posse devolvida a *$dono" -ForegroundColor Green }
        else { $erros++; Write-Host "[X]  $($l.Caminho): restore=$c1 ($o1) setowner=$c2 ($o2)" -ForegroundColor Red }
    }
    if ($Apply) { $linhas | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8 }
    return $erros
}

Export-ModuleMember -Function Grant-PosseTemporaria, Restore-PosseTrustedInstaller, Test-CaminhoProibido, Get-DonoSid
