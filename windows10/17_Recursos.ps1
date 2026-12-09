<#
MÓDULO   : 17_Recursos
OBJETIVO : Desligar recursos opcionais do Windows sem uso provado (CLAUDE.md 11.1, item 7): Hyper-V, Pastas de
           Trabalho e SMB Direct.
RISCO    : BAIXO — "desligar" não é "remover": sem -Remove, os arquivos ficam no Windows e a volta é local (sem
           internet). Qualquer etapa que falhar interrompe o módulo.
REVERSÃO : RB_17_Recursos.ps1 (religa cada recurso que estava ligado, lido de _baseline\estado\17_Recursos.json)
IMPACTO  : Vale depois do REINÍCIO. Saem o adaptador "vEthernet (Default Switch)", o proxy DNS do HNS (UDP 53 na
           rede toda), a porta 2179 (vmms), os serviços vmms/vmcompute/hns/nvagent e os drivers do comutador
           virtual. Param de funcionar: máquinas virtuais do Hyper-V (não existe nenhuma, e o hipervisor já está
           desligado pela seção 10.5), Pastas de Trabalho (recurso corporativo, sem servidor configurado) e SMB
           Direct (exige placa de rede RDMA; a única rede é o Wi-Fi Intel AX210). WSL, Sandbox e plataforma de VM
           já estavam desligados. FICAM: tudo da seção 4.1, .NET 3.5/4.8 e WCF (partes do .NET), DirectPlay e
           LegacyComponents (jogos antigos), MSRDC (dependentes incertos) e a busca.
TESTE    : Depois do reinício: Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All = Disabled;
           Get-NetAdapter sem "vEthernet"; netstat -ano sem a porta 2179 e sem UDP 53; Wi-Fi, Steam, OBS e
           emuladores normais. Prova de reversão (auditoria, regra 7) COM REINÍCIOS (revisão R17-1: nada de
           aplicar/reverter com operação pendente): 17 -Apply → reiniciar → conferir → RB_17 -Apply → reiniciar →
           conferir os recursos "Enabled" → 02_Servicos -Apply (o vmms volta Automático com o recurso; o 02 o quer
           Manual) → RB_17 -Apply de novo (confere e arquiva) → 17 -Apply → reiniciar → DryRun "já no alvo".
           Com o L03 aplicado, o RB_02 acusa 1 erro no vmms (o serviço não existe): esperado.
PROVA    : Conferida antes de cada mudança: hypervisorlaunchtype Off (ou ausente); nenhuma máquina virtual (WMI do
           Hyper-V, quando responde, e as pastas "Virtual Machines"/"Planned Virtual Machines", sempre); nenhum disco
           virtual nas pastas padrão. Em 05/10: 0 VMs, 0 discos, só os 25 arquivos "Resource Types" do próprio
           Hyper-V; a virtualização (SVM) está desligada no BIOS.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '17_Recursos' -Apply:$Apply
$ErrorActionPreference = 'Stop'

# Recursos a desligar e por quê. Desligar o "pai" Microsoft-Hyper-V-All desliga também os filhos (plataforma,
# hipervisor, serviços e ferramentas); por isso o estado de CADA recurso do Hyper-V é gravado antes, e a volta
# religa um por um, exatamente os que estavam ligados.
$alvos = [ordered]@{
    'Microsoft-Hyper-V-All' = 'Hyper-V: hipervisor desligado (10.5) e nenhuma VM; tira vEthernet, HNS (UDP 53) e vmms (2179)'
    'WorkFolders-Client'    = 'Pastas de Trabalho: sincronização corporativa, sem servidor configurado'
    'SmbDirect'             = 'SMB Direct: só funciona com placa de rede RDMA (a única rede é o Wi-Fi)'
}
$desligados = @('Disabled', 'DisablePending', 'DisabledWithPayloadRemoved')

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE o módulo.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}

try {
    if (-not [Environment]::Is64BitProcess) { throw 'rode no PowerShell 5.1 de 64 bits (o de 32 bits enxerga outro system32)' }
    Write-WOEtapa 'Estado atual dos recursos'
    $todos = @(Get-WindowsOptionalFeature -Online)   # uma consulta só: cada chamada ao DISM é lenta
    $estadoDe = @{}; foreach ($f in $todos) { $estadoDe[$f.FeatureName] = "$($f.State)" }
    $relacionados = @($todos | Where-Object { $_.FeatureName -like 'Microsoft-Hyper-V*' -or $alvos.Contains($_.FeatureName) } | Sort-Object FeatureName)
    foreach ($f in $relacionados) { Write-WOInfo ("{0}: {1}" -f $f.FeatureName, $f.State) }

    $aDesligar = @()
    foreach ($n in $alvos.Keys) {
        if (-not $estadoDe.ContainsKey($n)) { Write-WOAviso ("recurso {0} não existe nesta build — ignorado" -f $n); continue }
        if ($desligados -contains $estadoDe[$n]) { Write-WOJa ("{0} {1}" -f $n, $estadoDe[$n]); (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        $aDesligar += $n
    }

    if ($aDesligar.Count) {
        # Revisão R17-1: com operação pendente de reinício, o estado "original" não é confiável (um recurso
        # EnablePending seria desligado sem registro). Só seguir com tudo estável.
        $pendentes = @($relacionados | Where-Object { "$($_.State)" -like '*Pending' })
        if ($pendentes.Count) { throw ("há recurso pendente de reinício ({0}): reinicie e rode de novo — nada foi feito" -f (($pendentes | ForEach-Object { "$($_.FeatureName)=$($_.State)" }) -join ', ')) }

        Write-WOEtapa 'Prova de não uso (conferida agora, não só no inventário)'
        # Revisão R17-3: valor ausente no BCD = o hipervisor não é lançado (equivale a Off)
        $hl = Get-WOBcdValor -Nome 'hypervisorlaunchtype'
        Write-WOInfo ("hypervisorlaunchtype = {0}" -f $(if ($hl) { $hl } else { '(ausente = não lança)' }))
        if ($hl -and $hl -ne 'Off') { throw ("o hipervisor não está desligado ('{0}'): VBS/Hyper-V pode estar em uso — nada foi feito" -f $hl) }
        $svm = @(Get-CimInstance -ClassName Win32_Processor -ErrorAction SilentlyContinue | ForEach-Object { $_.VirtualizationFirmwareEnabled })
        Write-WOInfo ("virtualização no BIOS (SVM) ligada: {0}" -f ($svm -join ','))
        # Revisão R17-2: o WMI do Hyper-V só responde com o vmms rodando. A entrada do próprio PC serve de sentinela;
        # sem ela, a prova é feita pelas pastas de configuração de VM (offline).
        $cs = @(Get-CimInstance -Namespace 'root\virtualization\v2' -ClassName 'Msvm_ComputerSystem' -ErrorAction SilentlyContinue)
        if (@($cs | Where-Object { $_.Name -eq $env:COMPUTERNAME }).Count) {
            # Máquina virtual tem Name = GUID; a entrada do próprio computador tem Name = nome do PC
            $vms = @($cs | Where-Object { $_.Name -match '^[0-9A-Fa-f]{8}-([0-9A-Fa-f]{4}-){3}[0-9A-Fa-f]{12}$' })
            Write-WOInfo ("máquinas virtuais registradas (WMI do Hyper-V respondeu): {0}" -f $vms.Count)
            if ($vms.Count) { throw ("existe máquina virtual ({0}): o Hyper-V está em uso — nada foi feito" -f (($vms | ForEach-Object { $_.ElementName }) -join ', ')) }
        } else { Write-WOInfo 'WMI do Hyper-V sem resposta (vmms parado): prova pelas pastas de configuração de VM' }
        $pastasVm = @('C:\ProgramData\Microsoft\Windows\Hyper-V\Virtual Machines', 'C:\ProgramData\Microsoft\Windows\Hyper-V\Planned Virtual Machines')
        $cfgVm = @(foreach ($pv in $pastasVm) { if (Test-Path -LiteralPath $pv) { Get-ChildItem -LiteralPath $pv -Recurse -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.vmcx', '.xml', '.lnk' -or $_.Attributes -band [IO.FileAttributes]::ReparsePoint } } })
        Write-WOInfo ("configurações de VM nas pastas do Hyper-V: {0}" -f $cfgVm.Count)
        if ($cfgVm.Count) { throw ("há configuração de VM em {0}: conferir antes — nada foi feito" -f $cfgVm[0].FullName) }
        $pastasVhd = @('C:\ProgramData\Microsoft\Windows\Virtual Hard Disks', (Join-Path $env:PUBLIC 'Documents\Hyper-V\Virtual Hard Disks'))
        $vhds = @(foreach ($pv in $pastasVhd) {
            if (Test-Path -LiteralPath $pv) { Get-ChildItem -LiteralPath $pv -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.vhd', '.vhdx', '.avhdx' } }
        })
        Write-WOInfo ("discos virtuais nas pastas padrão: {0}" -f $vhds.Count)
        if ($vhds.Count) { throw ("há disco virtual em {0}: conferir antes — nada foi feito" -f $vhds[0].FullName) }

        # Estado ORIGINAL de cada recurso ligado (write-once; em DryRun não grava nada)
        foreach ($f in $relacionados) {
            if ("$($f.State)" -eq 'Enabled') {
                Save-WOEstado -Chave ("feat|{0}" -f $f.FeatureName) -Valor ([ordered]@{ Nome = $f.FeatureName; Estado = "$($f.State)" })
            }
        }
        # Regra 8 da auditoria: lote L03 — ponto de restauração VERIFICADO antes de mudar. Não há .reg para VOLTAR
        # (estado do DISM/CBS não se restaura por importação de Registro: corromperia o servicing); a volta é o RB_17
        # + o ponto. O .reg dos serviços abaixo serve SÓ para comparar antes/depois (regra 7) — nunca importar.
        Invoke-Etapa "ponto de restauração 'AUDITORIA-L03' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-L03' }
        $arqSvc = Join-Path (Get-WORaiz) ('_baseline\registro\servicos_antes_L03_{0}_SO_COMPARAR.reg' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        Invoke-Etapa ("exportar HKLM\SYSTEM\CurrentControlSet\Services para {0} (só para comparação)" -f (Split-Path $arqSvc -Leaf)) {
            New-Item -ItemType Directory -Force -Path (Split-Path $arqSvc -Parent) | Out-Null
            $s = & reg.exe export 'HKLM\SYSTEM\CurrentControlSet\Services' $arqSvc /y 2>&1
            if ($LASTEXITCODE -ne 0) { throw ("reg export falhou: {0}" -f ($s -join ' ')) }
        }

        Write-WOEtapa 'Desligando (sem -Remove: os arquivos ficam e a volta é local)'
        foreach ($n in $aDesligar) {
            Invoke-Etapa ("desligar o recurso {0} — {1}" -f $n, $alvos[$n]) {
                Disable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart -ErrorAction Stop | Out-Null
                $agora = "$((Get-WindowsOptionalFeature -Online -FeatureName $n).State)"
                if ($desligados -notcontains $agora) { throw ("depois do comando o estado ficou '{0}'" -f $agora) }
            }
        }
        if (Test-WOApply) { Write-WOAviso 'REINÍCIO necessário: os recursos só saem de verdade no próximo boot.' }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
