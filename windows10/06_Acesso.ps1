<#
MÓDULO   : 06_Acesso
OBJETIVO : Acesso administrativo com atrito zero SEM quebrar UWP (seção 9.2) + posse pontual sob demanda.
RISCO    : MÉDIO (segurança: elevação sem prompt para administradores — decisão já tomada na seção 9.2)
REVERSÃO : RB_06_Acesso.ps1
IMPACTO  : (a) ConsentPromptBehaviorAdmin = 0 (eleva sem perguntar) e EnableLUA = 1 GRAVADO explicitamente
               (hoje os dois valores estão AUSENTES na chave de política). EnableLUA = 0 é bloqueado por código:
               desligar o UAC de verdade impede QUALQUER app UWP de abrir — inclusive Game Bar e Store.
           (b) Conta Administrador embutida (RID 500) como conta de RESGATE: só com -AtivarResgate, e a senha é
               digitada por você (Read-Host -AsSecureString). AVISO: sob essa conta, apps UWP NÃO iniciam
               (token não filtrado) — ela serve para consertar o sistema, não para o dia a dia.
           (c) Grant-PosseTemporaria -Caminho <alvo> (via -PosseTemporaria): salva a ACL em _baseline\acl\
               (icacls /save), dá a posse a *S-1-5-32-544 SEM recursão e registra em _baseline\posse_concedida.csv.
               Recusa C:\Windows, System32, SysWOW64 e WinSxS. Nenhuma operação recursiva. Nem como exemplo.
TESTE    : sfc /scannow sem erro de acesso; Store abre; Game Bar abre (se reinstalado);
           Grant-PosseTemporaria numa pasta de TESTE e RB_06_Acesso -PosseCaminho na mesma pasta ANTES de
           usar em alvo real.
USO      : .\06_Acesso.ps1 -Apply                                   (parte a)
           .\06_Acesso.ps1 -AtivarResgate -Apply                    (parte b — interativo, pede senha)
           .\06_Acesso.ps1 -PosseTemporaria 'D:\pasta' -Apply        (parte c)
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [switch]$AtivarResgate,
    [string]$PosseTemporaria = '',
    [switch]$PermitirSistema
)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '_lib\Posse.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '06_Acesso' -Apply:$Apply

$SYS = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
try {
    # ========================================================================
    Write-WOEtapa '(a) UAC: elevação sem prompt, UAC continua LIGADO'
    # EnableLUA = 1: mantém o UAC (e o token filtrado) — requisito para apps UWP abrirem.
    # A biblioteca BLOQUEIA qualquer tentativa de gravar 0 aqui (seção 9.2).
    [void](Set-WOReg -Caminho $SYS -Nome 'EnableLUA' -Tipo DWord -Valor 1 -Motivo 'UAC ligado explicitamente (o valor estava ausente) — UWP/Store/Game Bar dependem disso')
    # ConsentPromptBehaviorAdmin = 0: administradores elevam sem a janela de consentimento (atrito zero).
    [void](Set-WOReg -Caminho $SYS -Nome 'ConsentPromptBehaviorAdmin' -Tipo DWord -Valor 0 -Motivo 'eleva sem prompt para administradores (seção 9.2)')
    $lua = Get-WOReg -Caminho $SYS -Nome 'EnableLUA'
    if ($lua.Existe -and "$($lua.Valor)" -eq '0') { Write-WOErro 'EnableLUA = 0 detectado — viola a seção 9.2 (UWP não abre). Corrigir para 1.'; (Get-WOContexto).Contadores.Erros++ }

    # ========================================================================
    Write-WOEtapa '(b) Conta Administrador embutida (RID 500) como conta de RESGATE'
    $adm = Get-LocalUser | Where-Object { $_.SID.Value -match '^S-1-5-21-.*-500$' }
    Write-WOInfo ("conta RID 500: '{0}' — habilitada: {1}" -f $adm.Name, $adm.Enabled)
    if (-not $AtivarResgate) {
        Write-WOAdiado -Oque 'Ativar a conta Administrador embutida (RID 500) como conta de resgate' `
            -PorQue 'Exige uma senha digitada por você (Read-Host -AsSecureString). Em modo autônomo ninguém digita, e ativar a conta SEM senha seria uma brecha de segurança.' `
            -ComoManual 'PowerShell 5.1 elevado, na pasta do projeto: .\06_Acesso.ps1 -AtivarResgate -Apply  (pede a senha duas vezes). Lembre: apps UWP não abrem nessa conta. Desfazer: .\RB_06_Acesso.ps1 -Apply.'
    } elseif ($adm.Enabled) {
        Write-WOJa "conta '$($adm.Name)' já habilitada"; (Get-WOContexto).Contadores.JaNoAlvo++
    } elseif (-not (Test-WOApply)) {
        Write-WOPlano "pedir senha e habilitar a conta '$($adm.Name)' (SID $($adm.SID.Value))"
    } else {
        Write-WOAviso 'Sob a conta Administrador embutida os apps UWP NÃO iniciam (token não filtrado). Use só para resgate.'
        $s1 = Read-Host -AsSecureString "Senha para '$($adm.Name)'"
        $s2 = Read-Host -AsSecureString 'Repita a senha'
        $p1 = [Runtime.InteropServices.Marshal]::PtrToStringUni([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s1))
        $p2 = [Runtime.InteropServices.Marshal]::PtrToStringUni([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s2))
        if ([string]::IsNullOrEmpty($p1) -or $p1 -cne $p2) { $p1 = $null; $p2 = $null; throw 'senhas vazias ou diferentes — conta NÃO ativada' }
        $p1 = $null; $p2 = $null
        [void](Invoke-WOAcao -Descricao "definir senha e habilitar '$($adm.Name)' como conta de resgate" -Acao {
            Save-WOEstado -Chave 'admin|resgate' -Valor ([ordered]@{ Sid = $adm.SID.Value; HabilitadaAntes = [bool]$adm.Enabled })
            Set-LocalUser -SID $adm.SID -Password $s1 -ErrorAction Stop
            Enable-LocalUser -SID $adm.SID -ErrorAction Stop
        })
    }

    # ========================================================================
    Write-WOEtapa '(c) Posse pontual (Grant-PosseTemporaria)'
    if ($PosseTemporaria) {
        $ok = Grant-PosseTemporaria -Caminho $PosseTemporaria -Apply:(Test-WOApply) -PermitirSistema:$PermitirSistema
        if (-not $ok) { (Get-WOContexto).Contadores.Bloqueadas++ }
    } else {
        Write-WOInfo "nenhum alvo informado. Uso: .\06_Acesso.ps1 -PosseTemporaria '<caminho>' -Apply  (desfazer: .\RB_06_Acesso.ps1 -PosseCaminho '<caminho>' -Apply)"
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
