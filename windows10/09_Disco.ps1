<#
MÓDULO   : 09_Disco
OBJETIVO : Redução de espaço no SSD do sistema (seção 11.1, na ordem) + regras de indexação (11.3) e de
           "Otimizar Unidades" (11.2). Mostra o espaço livre antes e o recuperado por bloco.
RISCO    : BAIXO nesta máquina (os itens grandes e irreversíveis já estavam feitos ou ficam ADIADOS)
REVERSÃO : RB_09_Disco.ps1 — SÓ para: cota do ponto de restauração (9), indexação (11.3), agendamento do
           "Otimizar Unidades" (11.2) e, se este módulo os tiver mudado, Reserved Storage (1) e hibernação (3).
           O QUE NÃO VOLTA (irreversível por natureza):
             - cache de download do Windows Update apagado (4) — o WU baixa de novo se precisar;
             - cache do Delivery Optimization apagado (5) — idem;
             - /StartComponentCleanup /ResetBase (2) — NÃO executado aqui (adiado; se você rodar à mão,
               as atualizações já instaladas viram permanentes e não podem mais ser desinstaladas).
IMPACTO  : 1  Reserved Storage desligado (já estava).            6  Capabilities: só LISTA + candidatos.
           2  WinSxS: só ANÁLISE (limpeza adiada — 14.2).         7  Recursos opcionais: só LISTA + candidatos.
           3  Hibernação desligada (já estava).                    8  Windows.old: remove? (não existe aqui)
           4  Cache de download do WU (só se > 50 MB e sem reinício pendente).
           5  Cache do Delivery Optimization.                       9  Cota da Restauração do Sistema: 5% do C:.
           11.3 Indexação desligada só nos HDDs (C: segue indexado; WSearch religado no módulo 02).
           11.2 "Otimizar Unidades" HABILITADO, só para os SSDs INTERNOS (lista explícita, ex.: "C: -h -o -$"): TRIM
           do NVMe; HDDs são do Defraggler; o SSD USB fica de fora (o Windows o vê como HD e o desfragmentaria).
           BLOQUEADO POR CÓDIGO (11.2): compact /compactos, apagar %SystemRoot%\Installer, desligar ou mover o
           arquivo de paginação, desligar o "Otimizar Unidades", remover pacote NonRemovable.
TESTE    : reiniciar → sfc /scannow limpo (07_Integridade -SomenteVerificar) → Store abre → busca do
           Explorador acha arquivos do C: → gravar o espaço recuperado em _metricas\.
USO      : .\09_Disco.ps1 -Apply                (pede confirmação a cada bloco)
           .\09_Disco.ps1 -Apply -SemPerguntar  (modo autônomo)
#>
[CmdletBinding()]
param([switch]$Apply, [switch]$SemPerguntar)

# Seção 12.4 — só Windows PowerShell 5.1 (cmdlets de DISM e Delivery Optimization nativos)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '09_Disco' -Apply:$Apply

$ganhos = [ordered]@{}
function Get-LivreC { return [math]::Round((Get-Volume -DriveLetter C).SizeRemaining / 1GB, 2) }
function Confirm-Bloco {
    param([string]$Titulo)
    if (-not (Test-WOApply) -or $SemPerguntar) { return $true }
    $r = Read-Host "Aplicar o bloco '$Titulo'? (s/N)"
    return ($r -match '^(s|sim|y)$')
}
function Add-Ganho { param([string]$Bloco, [double]$Antes) $ganhos[$Bloco] = [math]::Round((Get-LivreC) - $Antes, 2) }

# Bloqueios da seção 11.2: qualquer exclusão passa por aqui
$proibidosApagar = @("$env:SystemRoot\Installer", "$env:SystemRoot\WinSxS", "$env:SystemRoot\System32", 'C:\pagefile.sys', 'C:\swapfile.sys')
function Clear-WOConteudo {
    param([string]$Pasta)
    $full = [IO.Path]::GetFullPath($Pasta).TrimEnd('\')
    foreach ($p in $proibidosApagar) { if ($full -ieq $p -or $full.StartsWith("$p\", [StringComparison]::OrdinalIgnoreCase)) { Write-WOBloqueio "apagar $full — proibido pela seção 11.2"; return } }
    Get-ChildItem -LiteralPath $full -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
}

try {
    $inicial = Get-LivreC
    $volC = Get-Volume -DriveLetter C
    Write-WOEtapa ("Espaço livre no SSD do sistema (C:) ANTES: {0} GB de {1} GB" -f $inicial, [math]::Round($volC.Size / 1GB, 1))
    $hdds = @(Get-PhysicalDisk | Where-Object MediaType -eq 'HDD' | ForEach-Object { Get-Partition -DiskNumber $_.DeviceId -ErrorAction SilentlyContinue } | Where-Object DriveLetter | ForEach-Object { "$($_.DriveLetter):" })
    Write-WOInfo ("volumes em HDD (Samsung): {0}" -f ($hdds -join ' '))

    # ========================================================================
    Write-WOEtapa '1) Reserved Storage (~7 GB)'
    $rs = (Get-WindowsReservedStorageState).ReservedStorageState
    if ("$rs" -eq 'Disabled') { Write-WOJa 'Reserved Storage desligado'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    elseif (Confirm-Bloco 'Reserved Storage') {
        $a = Get-LivreC
        # Coerente com a seção 9.1: com update manual, não há por que reservar ~7 GB para ele.
        [void](Invoke-WOAcao -Descricao 'Set-WindowsReservedStorageState -State Disabled' -Acao {
            Save-WOEstado -Chave 'rs|estado' -Valor ([ordered]@{ Estado = "$rs" })
            Set-WindowsReservedStorageState -State Disabled -ErrorAction Stop | Out-Null
        })
        Add-Ganho '1 Reserved Storage' $a
    }

    # ========================================================================
    Write-WOEtapa '2) WinSxS — somente ANÁLISE (limpeza ADIADA)'
    if (Test-WOApply) {
        Write-WOInfo 'DISM /AnalyzeComponentStore (só leitura, 1-3 min)...'
        $out = & "$env:SystemRoot\System32\Dism.exe" /Online /Cleanup-Image /AnalyzeComponentStore /NoRestart 2>&1
        $out | ForEach-Object { "$_" } | Where-Object { $_ -match ':\s' -and $_ -notmatch '^\s*\[' } | ForEach-Object { Write-WOInfo $_.Trim() }
    } else { Write-WOPlano 'DISM /Online /Cleanup-Image /AnalyzeComponentStore (só leitura)' }
    Write-WOAdiado -Oque 'Limpeza do WinSxS: DISM /Online /Cleanup-Image /StartComponentCleanup /ResetBase (3-8 GB)' `
        -PorQue 'Mexe na store de componentes e é irreversível: /ResetBase torna permanentes as atualizações instaladas (não dá mais para desinstalá-las). Seção 14.2: em modo autônomo, não executar.' `
        -ComoManual 'Quando estiver tudo estável: PowerShell elevado → DISM /Online /Cleanup-Image /StartComponentCleanup (só isso já recupera a maior parte; reversível no sentido de não travar updates). Se quiser o máximo e aceitar que updates atuais viram permanentes: acrescente /ResetBase. A análise acima (AnalyzeComponentStore) mostra quanto dá para recuperar.'

    # ========================================================================
    Write-WOEtapa '3) Hibernação (~40% da RAM)'
    $hib = (Get-WOReg -Caminho 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Nome 'HibernateEnabled').Valor
    $hiberfil = Test-Path -LiteralPath 'C:\hiberfil.sys'
    if ("$hib" -eq '0' -and -not $hiberfil) { Write-WOJa 'hibernação desligada e sem hiberfil.sys'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    elseif (Confirm-Bloco 'Hibernação') {
        $a = Get-LivreC
        # Coerente com o Fast Startup desligado no módulo 04: sem hibernação, o hiberfil.sys some.
        [void](Invoke-WOAcao -Descricao 'powercfg -h off' -Acao {
            Save-WOEstado -Chave 'hib|estado' -Valor ([ordered]@{ HibernateEnabled = "$hib" })
            [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\powercfg.exe" -Argumentos @('-h', 'off'))
        })
        Add-Ganho '3 Hibernação' $a
    }

    # ========================================================================
    Write-WOEtapa '4) Cache de download do Windows Update (SoftwareDistribution\Download)'
    $dl = "$env:SystemRoot\SoftwareDistribution\Download"
    $tam = [math]::Round(((Get-ChildItem -LiteralPath $dl -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum) / 1GB, 2)
    $reinicio = (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')
    Write-WOInfo "tamanho: $tam GB | reinício de update pendente: $reinicio"
    if ($tam -lt 0.05) { Write-WOJa 'cache de download do WU vazio'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    elseif ($reinicio) { Write-WOAviso 'há reinício de update pendente — o cache NÃO é apagado agora (pode conter o que vai ser instalado)' }
    elseif (Confirm-Bloco 'Cache do WU') {
        $a = Get-LivreC
        [void](Invoke-WOAcao -Descricao "apagar o conteúdo de $dl ($tam GB; pacotes já aplicados)" -Acao {
            foreach ($s in 'wuauserv', 'BITS') { if ((Get-Service $s).Status -eq 'Running') { throw "$s está rodando — rode de novo com o Windows Update ocioso" } }
            Clear-WOConteudo -Pasta $dl
        })
        Add-Ganho '4 Cache do WU' $a
    }

    # ========================================================================
    Write-WOEtapa '5) Cache do Delivery Optimization'
    $doCache = 0
    try { $doCache = [int64](Get-DeliveryOptimizationPerfSnap -WarningAction SilentlyContinue -ErrorAction Stop).CacheSizeBytes } catch { $doCache = -1 }
    if ($doCache -ge 0 -and $doCache -lt 50MB) { Write-WOJa ("cache do Delivery Optimization vazio ({0:N1} MB)" -f ($doCache / 1MB)); (Get-WOContexto).Contadores.JaNoAlvo++ }
    elseif (Confirm-Bloco 'Cache do Delivery Optimization') {
        $a = Get-LivreC
        [void](Invoke-WOAcao -Descricao 'Delete-DeliveryOptimizationCache -Force' -Acao { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop | Out-Null })
        Add-Ganho '5 Cache DO' $a
    }

    # ========================================================================
    Write-WOEtapa '6) Capabilities instaladas — LISTA e candidatos (nada é removido)'
    $capCand = @{ 'App.StepsRecorder*' = 'gravador de passos'; 'Browser.InternetExplorer*' = 'IE (modo legado)'; 'Hello.Face*' = 'Windows Hello facial (não há câmera)';
                  'MathRecognizer*' = 'reconhecedor de escrita matemática'; 'Microsoft.Windows.WordPad*' = 'WordPad'; 'Microsoft.Windows.PowerShell.ISE*' = 'ISE (há PS7/VS Code)';
                  'Print.Fax.Scan*' = 'fax e scanner (spooler desligado)'; 'Print.Management.Console*' = 'console de impressão'; 'XPS.Viewer*' = 'visualizador XPS';
                  'OneCoreUAP.OneSync*' = 'sincronização de e-mail/calendário'; 'Microsoft.Wallpapers.Extended*' = 'papéis de parede extras'; 'Accessibility.Braille*' = 'braille';
                  'Analog.Holographic.Desktop*' = 'realidade mista'; 'Media.WindowsMediaPlayer*' = 'Windows Media Player legado (avaliar: usa VLC)' }
    $caps = @(Get-WindowsCapability -Online | Where-Object State -eq 'Installed' | Sort-Object Name)
    $linhasCap = foreach ($c in $caps) {
        $marca = ''
        foreach ($k in $capCand.Keys) { if ($c.Name -like $k) { $marca = "CANDIDATO: $($capCand[$k])" } }
        if ($c.Name -match '^Language\.(Handwriting|OCR|Speech|TextToSpeech)~~~(?!pt-BR)') { $marca = 'CANDIDATO: pacote de idioma que não é pt-BR' }
        if ($c.Name -match '^(DirectX|Microsoft\.Windows\.(Ethernet|Wifi)|Language\.Basic~~~pt-BR|Microsoft\.Windows\.Notepad)') { $marca = 'MANTER (seção 4.1 / rede / idioma)' }
        "{0,-70} {1}" -f $c.Name, $marca
    }
    $linhasCap | Where-Object { $_ -match 'CANDIDATO|MANTER' } | ForEach-Object { Write-WOInfo $_ }
    Write-WOInfo ("{0} capabilities instaladas; lista completa em _logs\09_capabilities.txt" -f $caps.Count)

    # ========================================================================
    Write-WOEtapa '7) Recursos opcionais habilitados — LISTA e candidatos (nada é desligado)'
    $recCand = @{ 'Microsoft-Hyper-V*' = 'Hyper-V (o hipervisor está DESLIGADO desde o módulo 10 — não roda VM)'; 'VirtualMachinePlatform' = 'plataforma de VM (WSL2) — sem hipervisor não funciona';
                  'HypervisorPlatform' = 'API de hipervisor (WHPX) — emuladores deste projeto não usam'; 'Containers-DisposableClientVM' = 'Windows Sandbox (precisa de hipervisor)';
                  'Microsoft-Windows-Subsystem-Linux' = 'WSL'; 'MicrosoftWindowsPowerShellV2*' = 'PowerShell 2.0 (risco de segurança)'; 'SMB1Protocol*' = 'SMB1 (risco de segurança)';
                  'WorkFolders-Client' = 'Pastas de Trabalho'; 'Printing-*' = 'impressão (avaliar: imprimir em PDF para a escola?)'; 'TelnetClient' = 'telnet'; 'TFTP' = 'tftp' }
    $manter = 'NetFx|DirectPlay|LegacyComponents|MediaPlayback|WindowsMediaPlayer|Windows-Defender|SearchEngine|MSRDC|RemoteDesktop|Microsoft-RemoteDesktopConnection'
    $recs = @(Get-WindowsOptionalFeature -Online | Where-Object State -eq 'Enabled' | Sort-Object FeatureName)
    $linhasRec = foreach ($r in $recs) {
        $marca = ''
        foreach ($k in $recCand.Keys) { if ($r.FeatureName -like $k) { $marca = "CANDIDATO: $($recCand[$k])" } }
        if ($r.FeatureName -match $manter) { $marca = 'MANTER (runtime de jogo/mídia/Defender/busca — seção 4.1)' }
        "{0,-60} {1}" -f $r.FeatureName, $marca
    }
    $linhasRec | Where-Object { $_ -match 'CANDIDATO|MANTER' } | ForEach-Object { Write-WOInfo $_ }
    Write-WOInfo ("{0} recursos habilitados; lista completa em _logs\09_recursos_opcionais.txt" -f $recs.Count)
    if (Test-WOApply) {
        $enc = New-Object Text.UTF8Encoding($true)
        $cab = @("Gerado por 09_Disco em $(Get-Date -Format 'yyyy-MM-dd HH:mm'). NADA foi removido — escolha você.",
                 'Remover capability (exemplo): Remove-WindowsCapability -Online -Name "<Nome>"  | voltar: Add-WindowsCapability -Online -Name "<Nome>" (precisa de fonte/Internet)',
                 'Desligar recurso (exemplo): Disable-WindowsOptionalFeature -Online -FeatureName "<Nome>" -NoRestart | voltar: Enable-WindowsOptionalFeature -Online -FeatureName "<Nome>"', '')
        [IO.File]::WriteAllLines((Join-Path (Get-WORaiz) '_logs\09_capabilities.txt'), [string[]]($cab + $linhasCap), $enc)
        [IO.File]::WriteAllLines((Join-Path (Get-WORaiz) '_logs\09_recursos_opcionais.txt'), [string[]]($cab + $linhasRec), $enc)
    }

    # ========================================================================
    Write-WOEtapa '8) Windows.old'
    if (Test-Path -LiteralPath 'C:\Windows.old') {
        Write-WOAdiado -Oque 'Remover C:\Windows.old' -PorQue 'Irreversível: elimina a volta para a versão anterior do Windows (seção 14.5: caminho conservador).' `
            -ComoManual 'Configurações → Sistema → Armazenamento → Arquivos temporários → "Instalação(ões) anterior(es) do Windows" → Remover.'
    } else { Write-WOJa 'C:\Windows.old não existe'; (Get-WOContexto).Contadores.JaNoAlvo++ }

    # ========================================================================
    Write-WOEtapa '9) Ponto de restauração: cota de 5% do C: (não desligar — o projeto depende dele)'
    $volIdC = (Get-CimInstance Win32_Volume -Filter "DriveLetter='C:'").DeviceID
    $ss = Get-CimInstance Win32_ShadowStorage | Where-Object { $_.Volume.DeviceID -eq $volIdC } | Select-Object -First 1
    $pct = if ($ss) { [math]::Round(100 * $ss.MaxSpace / $volC.Size, 1) } else { 0 }
    Write-WOInfo ("atual: {0:N2} GB ({1}% do volume), em uso {2:N2} GB" -f ($ss.MaxSpace / 1GB), $pct, ($ss.UsedSpace / 1GB))
    if ($pct -ge 5 -and $pct -le 8) { Write-WOJa "cota já entre 5% e 8% ($pct%)"; (Get-WOContexto).Contadores.JaNoAlvo++ }
    elseif (Confirm-Bloco 'Cota do ponto de restauração') {
        # Hoje 1% (~4,8 GB) cabe só ~1 ponto: o ponto anterior foi descartado quando o do projeto foi criado.
        [void](Invoke-WOAcao -Descricao ("vssadmin resize shadowstorage /For=C: /On=C: /MaxSize=5% (era {0}%)" -f $pct) -Acao {
            Save-WOEstado -Chave 'vss|C:' -Valor ([ordered]@{ MaxSpaceBytes = [int64]$ss.MaxSpace })
            [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\vssadmin.exe" -Argumentos @('resize', 'shadowstorage', '/For=C:', '/On=C:', '/MaxSize=5%'))
        })
    }

    # ========================================================================
    Write-WOEtapa '11.3) Indexação: desligada só nos HDDs Samsung (C: continua indexado)'
    foreach ($l in $hdds) {
        $v = Get-CimInstance Win32_Volume -Filter "DriveLetter='$l'"
        if (-not $v.IndexingEnabled) { Write-WOJa "$l sem indexação"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        [void](Invoke-WOAcao -Descricao "$l ($($v.Label)): IndexingEnabled True -> False | volume de mídia/gravação não precisa de índice" -Acao {
            Save-WOEstado -Chave "idx|$l" -Valor ([ordered]@{ Letra = $l; IndexingEnabled = [bool]$v.IndexingEnabled })
            Set-CimInstance -InputObject $v -Property @{ IndexingEnabled = $false } -ErrorAction Stop
        })
    }
    $vc = Get-CimInstance Win32_Volume -Filter "DriveLetter='C:'"
    if ($vc.IndexingEnabled) { Write-WOJa 'C: segue com indexação permitida (busca do Explorador)'; (Get-WOContexto).Contadores.JaNoAlvo++ } else { Write-WOAviso 'C: está com indexação DESLIGADA no volume — a seção 11.3 pede ligada (ajuste manual: Propriedades do C:)' }

    # ========================================================================
    Write-WOEtapa '11.2) "Otimizar Unidades": nunca desligado — TRIM nos SSDs, HDDs ficam com o Defraggler'
    $tp = '\Microsoft\Windows\Defrag\'; $tn = 'ScheduledDefrag'
    $tk = Get-ScheduledTask -TaskPath $tp -TaskName $tn -ErrorAction SilentlyContinue
    if (-not $tk) { Write-WOErro 'tarefa ScheduledDefrag não encontrada'; (Get-WOContexto).Contadores.Erros++ }
    else {
        $argsAtuais = $tk.Actions[0].Arguments
        # Fase 4 da auditoria (07/10/2026): lista EXPLÍCITA só dos SSDs INTERNOS, em vez de "todos menos os HDDs".
        # Motivo medido em 05/10: o SSD USB (E:, ponte JMicron) é visto pelo Windows SEM "SSD" (MediaType
        # Unspecified, fsutil "Executa busca normal"), então o "-o" o trataria como HD e o DESFRAGMENTARIA; ele é
        # disco de backup/portátil e não deve ser otimizado pela manutenção. A lista explícita também não depende
        # de o E: estar conectado nem da letra dele. HDDs continuam com o Defraggler (seção 12).
        $ssdInternos = @(Get-PhysicalDisk | Where-Object { "$($_.MediaType)" -eq 'SSD' -and "$($_.BusType)" -ne 'USB' } |
            ForEach-Object { Get-Partition -DiskNumber $_.DeviceId -ErrorAction SilentlyContinue } | Where-Object DriveLetter |
            ForEach-Object { "$($_.DriveLetter):" } | Sort-Object -Unique)
        $usb = @(Get-PhysicalDisk | Where-Object { "$($_.BusType)" -eq 'USB' } | ForEach-Object { Get-Partition -DiskNumber $_.DeviceId -ErrorAction SilentlyContinue } |
            Where-Object DriveLetter | ForEach-Object { "$($_.DriveLetter):" })
        Write-WOInfo ("SSDs internos (otimizados: TRIM): {0} | HDDs (Defraggler): {1} | USB (fora): {2}" -f ($ssdInternos -join ' '), ($hdds -join ' '), ($usb -join ' '))
        # Revisão R09-1 (Windows portátil): sem SSD interno (o C: é o SSD USB), NUNCA "-c" — excluir HDDs e USB
        $foraDaLista = @($hdds + $usb | Sort-Object -Unique)
        $argsAlvo = if ($ssdInternos.Count -gt 0 -and $foraDaLista.Count -gt 0) { ($ssdInternos -join ' ') + ' -h -o -$' }
                    elseif ($foraDaLista.Count -gt 0) { '-e ' + ($foraDaLista -join ' ') + ' -h -o -$' } else { '-c -h -o -$' }
        $habil = ($tk.State.ToString() -ne 'Disabled')
        if ($argsAtuais -eq $argsAlvo -and $habil) { Write-WOJa "ScheduledDefrag habilitada com '$argsAlvo'"; (Get-WOContexto).Contadores.JaNoAlvo++ }
        else {
            [void](Invoke-WOAcao -Descricao ("ScheduledDefrag: '{0}' (habilitada={1}) -> '{2}' (habilitada=True) | TRIM semanal nos SSDs; HDDs excluídos (dono: Defraggler)" -f $argsAtuais, $habil, $argsAlvo) -Acao {
                Save-WOEstado -Chave 'defrag|ScheduledDefrag' -Valor ([ordered]@{ Execute = $tk.Actions[0].Execute; Arguments = $argsAtuais; Habilitada = $habil })
                $acao = New-ScheduledTaskAction -Execute $tk.Actions[0].Execute -Argument $argsAlvo
                Set-ScheduledTask -TaskPath $tp -TaskName $tn -Action $acao -ErrorAction Stop | Out-Null
                Enable-ScheduledTask -TaskPath $tp -TaskName $tn -ErrorAction Stop | Out-Null
            })
        }
    }
    # Verificações (somente leitura) do resto da seção 11.2
    $pf = Get-CimInstance Win32_PageFileUsage
    $auto = (Get-CimInstance Win32_ComputerSystem).AutomaticManagedPagefile
    if ($pf -and ($pf | Where-Object { $_.Name -like 'C:*' })) { Write-WOJa ("arquivo de paginação ativo no C: ({0} MB; gerenciado pelo sistema: {1}) — nunca desligar nem mover para HDD" -f ($pf | Select-Object -First 1).AllocatedBaseSize, $auto); (Get-WOContexto).Contadores.JaNoAlvo++ }
    else { Write-WOAviso 'arquivo de paginação não está no C: — a seção 11.2 pede paginação ATIVA e no SSD' }
    $co = (& "$env:SystemRoot\System32\compact.exe" /compactos:query 2>&1) | Out-String
    Write-WOInfo ("CompactOS (só consulta; ativar é proibido): {0}" -f (($co -split "`r?`n" | Where-Object { $_.Trim() }) | Select-Object -Last 1))
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    if ($ganhos.Count -gt 0 -or (Test-WOApply)) {
        Write-WOEtapa 'Espaço recuperado por bloco (GB)'
        foreach ($k in $ganhos.Keys) { Write-WOInfo ("{0,-26} {1,8:N2} GB" -f $k, $ganhos[$k]) }
        try { Write-WOInfo ("C: livre DEPOIS: {0} GB (antes: {1} GB)" -f (Get-LivreC), $inicial) } catch { }
    }
    $codigo = Complete-WinOpt
}
exit $codigo
