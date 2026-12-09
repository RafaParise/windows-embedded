<#
MÓDULO   : 02_Servicos
OBJETIVO : Reduzir serviços em segundo plano ao mínimo da carga (jogo + gravação), só com 'Manual' — e
           desfazer dois desligamentos antigos que violam as seções 11.2 e 11.3.
RISCO    : MÉDIO (módulo de maior chance de efeito colateral — mas nenhum serviço da seção 4 é tocado)
REVERSÃO : RB_02_Servicos.ps1 (StartMode exato, serviço por serviço, lido antes da alteração)
IMPACTO  : Vale no PRÓXIMO BOOT (nenhum serviço é parado agora — a sessão e a rede continuam de pé).
           Auto → Manual (o Windows ainda acorda o serviço sob demanda/gatilho):
             vmms         Hyper-V: o hipervisor está desligado (hypervisorlaunchtype Off), VM não roda; o
                          serviço só mantinha HNS/vmcompute/NAT e o adaptador "vEthernet (Default Switch)".
             InventorySvc inventário/avaliação de compatibilidade de apps (alimenta telemetria).
             whesvc       "Integridade e Experiências Otimizadas" — sugestões/diagnóstico em 2º plano.
             CDPSvc       Plataforma de Dispositivos Conectados (Phone Link, compartilhamento próximo).
             StiSvc       WIA (scanner/câmera de aquisição) — não há scanner.
             iphlpsvc     túneis IPv6 (Teredo/6to4/IP-HTTPS) — não usados.
             LanmanServer servidor SMB (Fase 4 da auditoria, 07/10/2026): sem compartilhamento próprio nem sessão;
                          deixa de subir no boot (a porta 445 não escuta). Tem gatilho (RPC/pipe srvsvc): abrir "Rede"
                          no Explorer ou "net share" o liga sob demanda até o próximo boot — esperado. Efeito colateral: este PC deixa de compartilhar pastas/impressora na
                          rede e "net session" passa a falhar. O cliente SMB (abrir pastas de outros PCs) continua.
           Correções de regra do CLAUDE.md (estavam Disabled por um debloat antigo):
             WSearch      Disabled → Automático (atraso): seção 11.3 manda manter indexação no SSD.
             defragsvc    Disabled → Manual: seção 11.2 proíbe desligar o "Otimizar Unidades" (TRIM do NVMe).
           SysMain       permanece Disabled — discos.txt confirma NVMe no sistema (justificativa abaixo).
TESTE    : PORTÃO (maior chance de problema): reiniciar → login → som no OBS → rede Wi-Fi → Steam loga →
           gravação de 10 min com encoding lag e frames missed em zero → busca do Explorer acha arquivos do C:.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '02_Servicos' -Apply:$Apply

# Além da lista da biblioteca (seção 4), estes ficam BLOQUEADOS neste módulo por causa desta máquina:
$protegidosLocais = @(
    'wlidsvc', 'TokenBroker', 'NgcSvc', 'NgcCtnrSvc',            # login com Conta Microsoft / PIN do Windows Hello
    'WlanSvc', 'Wcmsvc', 'netprofm', 'DusmSvc', 'WinHttpAutoProxySvc', # a ÚNICA rede é Wi-Fi (Intel AX210)
    'camsvc', 'Themes', 'TextInputManagementService', 'cbdhsvc',  # permissões de microfone, tema clássico, teclado
    'InstallService', 'LicenseManager', 'sppsvc', 'UsoSvc', 'BITS', 'DoSvc', # Store, ativação, update manual (9.1)
    'CryptSvc', 'VaultSvc', 'KeyIso', 'SamSs', 'LanmanWorkstation', 'EventSystem', 'SENS', 'ShellHWDetection',
    'ProcessGovernor', 'QuantumService', 'AMD Crash Defender Service', 'Steam Client Service', 'ElevExec',
    'hidserv', 'DeviceAssociationService', 'XboxGipSvc', 'DPS'
)

# Lista final proposta: nome | início alvo | justificativa
$plano = @(
    @('vmms',         'Manual',           'hipervisor desligado: VM não roda; sobe HNS/vmcompute/NAT e o vEthernet à toa'),
    @('InventorySvc', 'Manual',           'inventário de compatibilidade de apps em 2º plano (alimenta telemetria)'),
    @('whesvc',       'Manual',           '"experiências otimizadas"/diagnóstico em 2º plano; acorda sob demanda'),
    @('CDPSvc',       'Manual',           'Phone Link/compartilhamento próximo não usados; acorda sob demanda'),
    @('StiSvc',       'Manual',           'WIA sem scanner; um app de digitalização acorda o serviço se precisar'),
    @('iphlpsvc',     'Manual',           'túneis IPv6 de transição não usados nesta rede'),
    @('WSearch',      'AutomaticDelayed', 'seção 11.3: indexação mantida no SSD (busca do Explorer); HDDs saem do índice no módulo 09'),
    @('defragsvc',    'Manual',           'seção 11.2: "Otimizar Unidades" não pode ficar desligado (TRIM agendado do NVMe)'),
    # Fase 4 da auditoria (07/10/2026). PROVA: só os compartilhamentos administrativos padrão (ADMIN$, C$, D$, E$,
    # G$, IPC$); 0 sessões SMB; nenhuma regra de entrada ligada para a porta 445; nenhum serviço dependente. O
    # cliente SMB (LanmanWorkstation, para abrir pastas de outros PCs) continua protegido acima.
    @('LanmanServer', 'Manual',           'servidor de arquivos SMB sem uso: não sobe no boot (445 fechada; sobe sob demanda pelo gatilho srvsvc); o cliente SMB continua')
)

try {
    $base = Join-Path (Get-WORaiz) '_baseline'
    $csv = Join-Path $base 'servicos.csv'; $discos = Join-Path $base 'discos.txt'
    if (-not (Test-Path $csv) -or -not (Test-Path $discos)) { throw 'Baseline ausente (_baseline\servicos.csv / discos.txt). Rode 00_Baseline.ps1 antes.' }
    $baseSvc = @{}; foreach ($l in (Import-Csv $csv)) { $baseSvc[$l.Name] = $l.StartMode }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'SysMain — decisão pelo tipo de disco do sistema (discos.txt)'
    $txtDiscos = Get-Content $discos -Raw
    $numDisco = (Get-Partition -DriveLetter C).DiskNumber
    $pd = Get-PhysicalDisk | Where-Object { [int]$_.DeviceId -eq $numDisco }
    $ehFlash = ($pd.MediaType -eq 'SSD' -or $pd.BusType -eq 'NVMe') -and ($txtDiscos -match [regex]::Escape($pd.FriendlyName))
    Write-WOInfo ("C: está no disco {0} — {1} ({2}/{3}); discos.txt confirma: {4}" -f $numDisco, $pd.FriendlyName, $pd.MediaType, $pd.BusType, ($txtDiscos -match [regex]::Escape($pd.FriendlyName)))
    if ($ehFlash) {
        # 'Disabled' justificado: SysMain não tem gatilho de início; em 'Manual' ele simplesmente não roda,
        # mas Disabled impede que outro componente o religue. Pré-carregamento contra NVMe não tem ganho e
        # o I/O de "superfetch" concorre com a gravação nos HDDs. Já estava assim — só confirmado.
        [void](Set-WOServico -Nome 'SysMain' -Inicio Disabled -Motivo 'sistema em NVMe: pré-carregamento sem ganho (Disabled justificado no cabeçalho)')
    } else {
        Write-WOAviso 'Disco do sistema NÃO confirmado como SSD/NVMe — SysMain não é alterado (regra do prompt do módulo 02).'
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Serviços de segundo plano (lista final proposta)'
    foreach ($p in $plano) {
        $nome = $p[0]
        if ($protegidosLocais -contains $nome) { Write-WOBloqueio "$nome está protegido neste módulo"; continue }
        $b = $baseSvc[$nome]; if (-not $b) { $b = '<fora do CSV>' }
        Write-WOInfo ("{0}: baseline CSV = {1}" -f $nome, $b)
        [void](Set-WOServico -Nome $nome -Inicio $p[1] -Motivo $p[2])
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa 'Verificação explícita da lista de preservação (seções 4.2 e 4.3)'
    foreach ($s in 'Audiosrv','AudioEndpointBuilder','Dhcp','Dnscache','nsi','RpcSs','DcomLaunch','PlugPlay','Power','ProfSvc','StateRepository','AppXSvc','EventLog','Schedule','UserManager','gpsvc','BrokerInfrastructure','CoreMessagingRegistrar','SystemEventsBroker','LSM','RpcEptMapper','AMD External Events Utility','GameInputSvc','Winmgmt','wuauserv') {
        $sv = Get-WOServico -Nome $s
        if ($sv.Existe -and $sv.Inicio -eq 'Disabled') { Write-WOErro "$s está DISABLED — viola a seção 4 (corrigir manualmente para o padrão)"; (Get-WOContexto).Contadores.Erros++ }
    }
    Write-WOInfo 'nenhum serviço da seção 4 foi alterado por este módulo (bloqueio por código na biblioteca).'
    Write-WOAviso 'Mudanças de inicialização valem no PRÓXIMO BOOT. Nada foi parado agora.'
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
