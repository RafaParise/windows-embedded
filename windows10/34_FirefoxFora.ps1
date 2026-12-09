<#
MÓDULO   : 34_FirefoxFora
OBJETIVO : Tirar do Windows TODOS os rastros do Firefox (pedido do Rafael, 29/11/2026: "exclua o firefox e todos os
           seus rastros, registros, serviços tudo mesmo"). O programa já não existe: eram 3 Firefox de TESTE do ARENA
           em AppData\Local\ARENA-testes (apagada no 33_Espaco); sobraram perfis, tarefas, protocolos e associações.
RISCO    : BAIXO — nada é apagado de vez: pastas e o atalho vão para a quarentena protegida no D:, chaves inteiras e
           tarefas são exportadas (.reg/.xml com SHA-256) antes, e cada valor solto fica gravado no estado.
REVERSÃO : RB_34_FirefoxFora.ps1 (devolve pastas, atalho, chaves, valores e tarefas)
IMPACTO  : Somem os 5 perfis do Firefox (favoritos, histórico, senhas: ficam SÓ na quarentena D:\_quarentena_
           WinOptimizador\34_FirefoxFora), as 3 tarefas "Firefox Background Update", os protocolos http/https/mailto
           do usuário que apontavam para um firefox.exe inexistente (o Windows volta ao do sistema: o Edge, que já é
           o navegador padrão) e as associações .html/.pdf/.svg... com o Firefox. O ARENA não muda: o teste de
           navegadores baixa o próprio Firefox quando roda (docs\NAVEGADORES.md).
           FICA de propósito: HKLM\SOFTWARE\Mozilla\NativeMessagingHosts (registro do DEFENDER, seção 9.3), os
           contadores do Process Lasso (dono da camada, seção 12), o histórico interno do Windows (bam, mantido pelo
           próprio Windows; o TaskCache sai junto com as tarefas) e o índice de busca.
           Firefox INSTALADO (se houver) não é desinstalado aqui: vira adiado (desinstalar não volta pelo RB).
           mailto: só o comando do Firefox sai; a raiz da chave (o registro do esquema do app de e-mail) fica.
TESTE    : Depois: link de um programa antigo (ex.: "Ajuda" de um app) abre no Edge; Win+R "https://exemplo.com" abre
           no Edge; Win+R "mailto:teste@exemplo.com" abre o app de e-mail padrão; nenhuma janela de erro "firefox.exe
           não encontrado"; o menu Iniciar sem "Navegação privativa".
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '34_FirefoxFora' -Apply:$Apply -RegistroProibido @('HKLM:\SOFTWARE\Policies')
$ErrorActionPreference = 'Stop'

$QUAR_RAIZ = 'D:\_quarentena_WinOptimizador'          # HDD que fica (não é formatado na troca para o Linux)
$QUAR = Join-Path $QUAR_RAIZ '34_FirefoxFora'
# o que identifica o Firefox num valor ou numa chave (o caminho do executável ou da pasta dele)
#   ex.: ...\ARENA-testes\navegadores\firefox-158.0.1\core\notificationserver.dll  |  C:\Program Files\Mozilla Firefox\firefox.exe
#   NÃO pega: com.microsoft.defender.be.firefox.json (do Defender) nem o "User Agent" Mozilla/4.0 do Windows
$EH_FIREFOX = '(?i)\\(firefox[^\\]*|Mozilla Firefox)\\([^\\]+\\)*[^\\]+\.(exe|dll)\b|\\(firefox|private_browsing)\.exe\b'

# reg.exe escreve na saída de erro e, com ErrorActionPreference=Stop, o PowerShell 5.1 transforma isso em exceção
# (armadilha conhecida): aqui vale só o código de saída.
function Invoke-Reg {
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $null = & reg.exe @args 2>&1; return $LASTEXITCODE } finally { $ErrorActionPreference = $eap }
}
function Get-NomeSeguro { param([string]$Texto) return (($Texto -replace '[:\\/ *?"<>|{}]', '_').Trim('_')) }

# Quarentena = pasta PROTEGIDA (só SISTEMA/Administradores gravam): o RB importa .reg e recria tarefas a partir dela com
# poder de administrador; um programa comum trocando esses arquivos seria escalada de privilégio. Além da ACL, cada
# .reg/.xml tem o SHA-256 gravado no estado e conferido pelo RB (mesmo desenho do 29_Faxina, revisão de 29/11).
function Test-Quarentena {
    if (-not (Test-Path -LiteralPath 'D:\')) { throw 'o D: (HDD) não está presente: sem quarentena, nada é movido' }
    if ((Get-Volume -DriveLetter D).FileSystemType -ne 'NTFS') { throw 'o D: não é NTFS' }
    if (Test-WOTemReparse -Caminho $QUAR_RAIZ) { throw 'a quarentena passa por junção/link: recusado' }
    [void](Initialize-WOPastaProtegida -Caminho $QUAR_RAIZ -PodeCorrigir)
    if (-not (Test-WOPastaProtegida -Caminho $QUAR_RAIZ)) { throw 'a quarentena não está protegida: recusado' }
}
function Get-Sha256 { param([string]$Arquivo)
    $h = [Security.Cryptography.SHA256]::Create(); $s = [IO.File]::OpenRead($Arquivo)
    try { return ([BitConverter]::ToString($h.ComputeHash($s)) -replace '-', '') } finally { $s.Dispose(); $h.Dispose() }
}
function Get-NArquivos { param([string]$Pasta)
    # cmd "dir" aguenta caminho longo (o Get-ChildItem do PS 5.1 não); as pastas do Firefox não têm link (conferido).
    # Pasta sem arquivo: o "dir" escreve "Arquivo não encontrado" na saída de erro, que com Stop vira exceção (revisão)
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { return @(& cmd.exe /c "dir /s /b /a-d `"$Pasta`"" 2>$null | Where-Object { $_ -and (Test-Path -LiteralPath $_) }).Count } finally { $ErrorActionPreference = $eap }
}

# Pasta -> quarentena (D:). Copia inteira, confere a contagem e só então apaga a origem; o RB devolve.
function Move-ParaQuarentena {
    param([string]$Origem, [string]$Motivo)
    if (-not (Test-Path -LiteralPath $Origem)) { Write-WOJa "$Origem ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    if (Test-WOTemReparse -Caminho $Origem) { Write-WOErro "$Origem passa por junção/link: não mexo"; (Get-WOContexto).Contadores.Erros++; return }
    $destino = Join-Path $QUAR (Get-NomeSeguro $Origem)
    $mb = [math]::Round(((Get-ChildItem -LiteralPath $Origem -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum) / 1MB, 1)
    [void](Invoke-WOAcao -Descricao ("mover para a quarentena {0} ({1} MB) | {2}" -f $Origem, $mb, $Motivo) -Acao {
        Test-Quarentena
        if (Test-Path -LiteralPath $destino) { throw "já existe $destino (rode o RB antes de repetir)" }
        New-Item -ItemType Directory -Path $QUAR -Force | Out-Null
        Save-WOEstado -Chave "quar|$Origem" -Valor ([ordered]@{ Origem = $Origem; Destino = $destino })
        $null = & robocopy.exe $Origem $destino /E /COPY:DATSO /DCOPY:DAT /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS /NP
        if ($LASTEXITCODE -ge 8) { throw "robocopy falhou ($LASTEXITCODE): nada foi apagado da origem" }
        $nOrig = Get-NArquivos $Origem; $nDest = Get-NArquivos $destino
        if ($nDest -lt $nOrig) { throw "cópia incompleta ($nDest de $nOrig arquivos): a origem fica" }
        Remove-Item -LiteralPath $Origem -Recurse -Force
    })
}

# Chave do registro: exporta (.reg) a chave INTEIRA e apaga a chave inteira ou, com -SoSubchaves, só essas subchaves
# (a raiz fica: ex. o "URL Protocol" do mailto, que também registra o esquema do app de e-mail). O RB importa.
# Nunca sobrescreve uma exportação anterior (o estado é write-once e guarda o SHA-256 da 1ª): repetir = rode o RB antes.
function Remove-ChaveExportada {
    param([string]$Chave, [string]$Motivo, [string[]]$SoSubchaves = @())   # formato do reg.exe: HKLM\..., HKCU\...
    if (-not (Test-Path -LiteralPath ('Registry::' + $Chave))) { Write-WOJa "$Chave ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    $alvos = if ($SoSubchaves.Count) { @($SoSubchaves | ForEach-Object { "$Chave\$_" } | Where-Object { Test-Path -LiteralPath ('Registry::' + $_) }) } else { @($Chave) }
    if (-not $alvos.Count) { Write-WOJa "$Chave sem as subchaves $($SoSubchaves -join ', ')"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    $arq = Join-Path $QUAR ("reg_{0}.reg" -f (Get-NomeSeguro $Chave))
    $oque = if ($SoSubchaves.Count) { "as subchaves $(($alvos | ForEach-Object { Split-Path $_ -Leaf }) -join ', ') de" } else { 'a chave' }
    [void](Invoke-WOAcao -Descricao ("exportar {0} e apagar {1} {0} | {2}" -f $Chave, $oque, $Motivo) -Acao {
        Test-Quarentena
        if ((Test-Path -LiteralPath $arq) -or (Get-WOEstadoItem -Chave "regexp|$Chave")) { throw "já existe a exportação de $Chave ($arq): rode o RB_34 antes de repetir" }
        New-Item -ItemType Directory -Path $QUAR -Force | Out-Null
        $c = Invoke-Reg export $Chave $arq
        if ($c -ne 0 -or -not (Test-Path -LiteralPath $arq)) { throw "reg export falhou ($c): a chave fica" }
        Save-WOEstado -Chave "regexp|$Chave" -Valor ([ordered]@{ Chave = $Chave; Arquivo = $arq; Sha = (Get-Sha256 $arq) })
        foreach ($a in $alvos) { $c = Invoke-Reg delete $a /f; if ($c -ne 0) { throw "reg delete $a falhou ($c)" } }
    })
}

# Tarefa agendada: exporta o XML e apaga.
function Remove-TarefaExportada {
    param([string]$Caminho, [string]$Nome, [string]$Motivo)
    $t = Get-ScheduledTask -TaskPath $Caminho -TaskName $Nome -ErrorAction SilentlyContinue
    if (-not $t) { Write-WOJa "tarefa $Caminho$Nome ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    $arq = Join-Path $QUAR ("tarefa_{0}.xml" -f (Get-NomeSeguro "$Caminho$Nome"))
    [void](Invoke-WOAcao -Descricao ("exportar e apagar a tarefa {0}{1} | {2}" -f $Caminho, $Nome, $Motivo) -Acao {
        Test-Quarentena
        if (Test-Path -LiteralPath $arq) { throw "já existe a exportação da tarefa ($arq): rode o RB_34 antes de repetir" }
        New-Item -ItemType Directory -Path $QUAR -Force | Out-Null
        [IO.File]::WriteAllText($arq, (Export-ScheduledTask -TaskPath $Caminho -TaskName $Nome), (New-Object Text.UnicodeEncoding($false, $true)))
        Save-WOEstado -Chave "taskxml|$Caminho$Nome" -Valor ([ordered]@{ Caminho = $Caminho; Nome = $Nome; Xml = $arq; Sha = (Get-Sha256 $arq) })
        Unregister-ScheduledTask -TaskPath $Caminho -TaskName $Nome -Confirm:$false
    })
}

function Remove-ArquivoQuarentena {
    param([string]$Arquivo, [string]$Motivo)
    if (-not (Test-Path -LiteralPath $Arquivo)) { Write-WOJa "$Arquivo ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    $destino = Join-Path $QUAR (Get-NomeSeguro $Arquivo)
    [void](Invoke-WOAcao -Descricao ("mover para a quarentena {0} | {1}" -f $Arquivo, $Motivo) -Acao {
        Test-Quarentena
        if (Test-Path -LiteralPath $destino) { throw "já existe $destino na quarentena: rode o RB_34 antes de repetir" }
        New-Item -ItemType Directory -Path $QUAR -Force | Out-Null
        Save-WOEstado -Chave "quarq|$Arquivo" -Valor ([ordered]@{ Origem = $Arquivo; Destino = $destino })
        Move-Item -LiteralPath $Arquivo -Destination $destino
    })
}

# Valores de uma chave (Get-ItemProperty devolve também PSPath etc.: fora)
function Get-Valores { param([string]$Chave)
    $p = Get-ItemProperty -LiteralPath $Chave -ErrorAction SilentlyContinue
    if (-not $p) { return @() }
    return @($p.PSObject.Properties | Where-Object { $_.Name -notin 'PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider' })
}
# Apaga um valor solto (o estado guarda tipo e dado; o RB devolve)
function Remove-Valor { param([string]$Chave, [string]$Nome, [string]$Motivo)
    [void](Remove-WOReg -Caminho $Chave -Nome $Nome -Motivo $Motivo)
}

try {
    New-Item -ItemType Directory -Path (Join-Path (Get-WORaiz) '_baseline\estado') -Force | Out-Null
    $hkcuC = 'HKCU:\Software\Classes'

    # ---------------------------------------------------------------- 0. Nada do Firefox aberto nem instalado
    Write-WOEtapa '0. Conferência: o Firefox não está instalado nem aberto'
    # só processo cujo EXECUTÁVEL é do Firefox (crashreporter/maintenanceservice também existem no Thunderbird: revisão)
    $abertos = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { "$($_.Path)" -match $EH_FIREFOX })
    foreach ($p in $abertos) { [void](Invoke-WOAcao -Descricao "encerrar $($p.Name) ($($p.Id), $($p.Path))" -Acao { Stop-Process -Id $p.Id -Force }) }
    $inst = foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*') {
        Get-ItemProperty $k -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'Firefox|Mozilla Maintenance' }
    }
    # Instalação de verdade: desinstalar não tem volta pelo RB (seção 14.2) -> adiado, com o comando para o Rafael.
    # (Em 29/11 não há nenhuma: os Firefox eram cópias de teste do ARENA, sem instalador.)
    foreach ($i in @($inst)) {
        Write-WOAdiado -Oque "desinstalar $($i.DisplayName) $($i.DisplayVersion)" -PorQue 'desinstalação não volta pelo RB_34; nome com "Firefox" pode ser outro produto' -ComoManual "Configurações > Aplicativos > $($i.DisplayName) > Desinstalar (ou: $($i.UninstallString)); depois rodar de novo o 34_FirefoxFora para os restos"
    }
    foreach ($s in @(Get-CimInstance Win32_Service | Where-Object { $_.PathName -match $EH_FIREFOX -or ($_.Name -match '^MozillaMaintenance' -and $_.PathName -match '(?i)\\Mozilla Maintenance Service\\maintenanceservice\.exe') })) {
        Write-WOAdiado -Oque "serviço $($s.Name) ($($s.PathName))" -PorQue 'o Mozilla Maintenance Service também serve ao Thunderbird; serviço sai com o desinstalador do programa' -ComoManual "desinstalar o Firefox pelo Configurações; se sobrar: sc.exe delete $($s.Name)"
    }
    if (-not @($inst).Count) { Write-WOInfo 'nenhuma instalação do Firefox registrada (só restos)' }

    # ---------------------------------------------------------------- 1. Pastas e atalho
    Write-WOEtapa '1. Pastas (perfis, cache) e atalho -> quarentena no D:'
    Move-ParaQuarentena -Origem (Join-Path $env:APPDATA 'Mozilla') -Motivo 'perfis do Firefox (favoritos, histórico, senhas): ficam só na quarentena'
    Move-ParaQuarentena -Origem (Join-Path $env:LOCALAPPDATA 'Mozilla') -Motivo 'cache do Firefox'
    foreach ($d in @(Get-ChildItem -LiteralPath $env:ProgramData -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'Mozilla*' })) {
        Move-ParaQuarentena -Origem $d.FullName -Motivo 'dados do atualizador do Firefox'
    }
    foreach ($p in "$env:ProgramFiles\Mozilla Firefox", "${env:ProgramFiles(x86)}\Mozilla Firefox", "$env:ProgramFiles\Mozilla Maintenance Service", "${env:ProgramFiles(x86)}\Mozilla Maintenance Service", "$env:USERPROFILE\AppData\LocalLow\Mozilla") {
        if (Test-Path -LiteralPath $p) { Move-ParaQuarentena -Origem $p -Motivo 'pasta do Firefox' }
    }
    $sh = New-Object -ComObject WScript.Shell
    foreach ($d in "$env:APPDATA\Microsoft\Windows\Start Menu", "$env:ProgramData\Microsoft\Windows\Start Menu", "$env:USERPROFILE\Desktop", "$env:USERPROFILE\OneDrive\Desktop", "$env:PUBLIC\Desktop", "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch") {
        if (-not (Test-Path -LiteralPath $d)) { continue }
        foreach ($l in @(Get-ChildItem -LiteralPath $d -Recurse -Filter '*.lnk' -Force -ErrorAction SilentlyContinue)) {
            $alvo = $sh.CreateShortcut($l.FullName).TargetPath
            if ($alvo -match $EH_FIREFOX -or $alvo -match '(?i)\\private_browsing\.exe$') { Remove-ArquivoQuarentena -Arquivo $l.FullName -Motivo "atalho para $alvo" }
        }
    }

    # ---------------------------------------------------------------- 2. Tarefas agendadas
    Write-WOEtapa '2. Tarefas agendadas do Firefox (e a pasta \Mozilla\)'
    $tarefas = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskPath -like '\Mozilla\*' -or ((@($_.Actions | ForEach-Object { $_.Execute }) -join ' ') -match $EH_FIREFOX) })
    foreach ($t in $tarefas) { Remove-TarefaExportada -Caminho $t.TaskPath -Nome $t.TaskName -Motivo 'atualização em segundo plano de um Firefox que não existe' }
    $svcT = New-Object -ComObject Schedule.Service; $svcT.Connect()
    $pastaM = $null; try { $pastaM = $svcT.GetFolder('\Mozilla') } catch { }
    if ($pastaM) {
        # no DryRun as tarefas ainda estão lá: conta como vazia se só tem as que este módulo tira (revisão: o plano
        # tem de mostrar tudo o que o -Apply faz, seção 14.3)
        $daqui = @($tarefas | Where-Object { $_.TaskPath -eq '\Mozilla\' }).Count
        $sobra = if (Test-WOApply) { $pastaM.GetTasks(1).Count } else { $pastaM.GetTasks(1).Count - $daqui }
        if ($sobra -eq 0 -and $pastaM.GetFolders(0).Count -eq 0) {
            [void](Invoke-WOAcao -Descricao 'apagar a pasta vazia \Mozilla\ do Agendador (o RB recria ao devolver as tarefas)' -Acao { $svcT.GetFolder('\').DeleteFolder('Mozilla', 0) })
        } elseif (Test-WOApply) { Write-WOAviso 'a pasta \Mozilla\ do Agendador ainda tem algo: fica' }
    } else { Write-WOJa 'pasta \Mozilla\ do Agendador ausente'; (Get-WOContexto).Contadores.JaNoAlvo++ }

    # ---------------------------------------------------------------- 3. Chaves inteiras do Firefox
    Write-WOEtapa '3. Chaves do registro que são só do Firefox (exportadas antes)'
    foreach ($k in 'HKCU\Software\Mozilla', 'HKCU\Software\mozilla.org', 'HKLM\SOFTWARE\mozilla.org', 'HKLM\SOFTWARE\WOW6432Node\mozilla.org', 'HKCU\Software\Policies\Mozilla') {
        if (Test-Path -LiteralPath ('Registry::' + $k)) { Remove-ChaveExportada -Chave $k -Motivo 'configuração do Firefox' }
    }
    # HKLM\SOFTWARE\Mozilla: só NativeMessagingHosts do DEFENDER (fica). Outra subchave (do Firefox) sai.
    foreach ($sk in @(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Mozilla' -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -ne 'NativeMessagingHosts' })) {
        Remove-ChaveExportada -Chave ('HKLM\SOFTWARE\Mozilla\' + $sk.PSChildName) -Motivo 'configuração do Firefox (NativeMessagingHosts do Defender fica)'
    }
    foreach ($base in 'HKCU:\Software\Clients\StartMenuInternet', 'HKLM:\SOFTWARE\Clients\StartMenuInternet', 'HKLM:\SOFTWARE\WOW6432Node\Clients\StartMenuInternet') {
        foreach ($sk in @(Get-ChildItem -LiteralPath $base -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^Firefox' })) {
            Remove-ChaveExportada -Chave ($sk.Name -replace '^HKEY_LOCAL_MACHINE', 'HKLM' -replace '^HKEY_CURRENT_USER', 'HKCU') -Motivo 'Firefox na lista de navegadores do Windows'
        }
    }
    foreach ($base in $hkcuC, 'HKLM:\SOFTWARE\Classes') {
        foreach ($sk in @(Get-ChildItem -LiteralPath $base -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^Firefox(HTML|URL|PDF)?-' })) {
            Remove-ChaveExportada -Chave ($sk.Name -replace '^HKEY_LOCAL_MACHINE', 'HKLM' -replace '^HKEY_CURRENT_USER', 'HKCU') -Motivo 'tipo de arquivo/protocolo do Firefox'
        }
        foreach ($sk in @(Get-ChildItem -LiteralPath "$base\AppUserModelId" -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^Firefox' })) {
            Remove-ChaveExportada -Chave ($sk.Name -replace '^HKEY_LOCAL_MACHINE', 'HKLM' -replace '^HKEY_CURRENT_USER', 'HKCU') -Motivo 'notificações do Firefox'
        }
        $app = "$base\Applications\firefox.exe"
        if (Test-Path -LiteralPath $app) { Remove-ChaveExportada -Chave ((Get-Item -LiteralPath $app).Name -replace '^HKEY_LOCAL_MACHINE', 'HKLM' -replace '^HKEY_CURRENT_USER', 'HKCU') -Motivo '"Abrir com" do Firefox' }
    }
    # COM do usuário cujo servidor é uma DLL do Firefox (notificationserver.dll dos Firefox de teste)
    foreach ($sk in @(Get-ChildItem -LiteralPath "$hkcuC\CLSID" -ErrorAction SilentlyContinue)) {
        $srv = (Get-ItemProperty -LiteralPath (Join-Path $sk.PSPath 'InprocServer32') -ErrorAction SilentlyContinue).'(default)'
        if ("$srv" -match $EH_FIREFOX) { Remove-ChaveExportada -Chave ('HKCU\Software\Classes\CLSID\' + $sk.PSChildName) -Motivo "servidor COM do Firefox ($srv)" }
    }
    # protocolos do USUÁRIO que o Firefox gravou (http, https, mailto, ftp...): sem eles vale o do sistema (HKLM)
    # Revisão de 29/11: o mailto NÃO existe em HKLM\SOFTWARE\Classes e a chave do HKCU também é o registro do esquema
    # para o app de e-mail (AppX) escolhido: apagar inteira deixaria "mailto:" sem nada. Então: se o sistema tem o
    # protocolo (http/https -> msedge.exe), sai a chave inteira; se não tem, saem só "shell" e "DefaultIcon" (do Firefox)
    # e a raiz fica com o "URL Protocol".
    foreach ($pr in 'http', 'https', 'mailto', 'ftp', 'irc', 'ircs', 'news', 'snews', 'nntp') {
        $cmd = (Get-ItemProperty -LiteralPath "$hkcuC\$pr\shell\open\command" -ErrorAction SilentlyContinue).'(default)'
        if ("$cmd" -notmatch $EH_FIREFOX) { continue }
        $sistema = (Get-ItemProperty -LiteralPath "HKLM:\SOFTWARE\Classes\$pr\shell\open\command" -ErrorAction SilentlyContinue).'(default)'
        if ($sistema) { Remove-ChaveExportada -Chave "HKCU\Software\Classes\$pr" -Motivo "protocolo $pr do usuário apontava para $cmd (que não existe): volta o do sistema ($sistema)" }
        else { Remove-ChaveExportada -Chave "HKCU\Software\Classes\$pr" -SoSubchaves @('shell', 'DefaultIcon') -Motivo "protocolo ${pr}: o comando do Firefox sai; a raiz (URL Protocol) fica para o app padrão, que não existe em HKLM" }
    }
    # volume por aplicativo do Windows (Mixer): entradas do firefox.exe
    $ps = 'HKCU:\Software\Microsoft\Internet Explorer\LowRegistry\Audio\PolicyConfig\PropertyStore'
    foreach ($sk in @(Get-ChildItem -LiteralPath $ps -ErrorAction SilentlyContinue)) {
        $txt = (@(Get-Valores $sk.PSPath | ForEach-Object { "$($_.Value)" }) + @(Get-ChildItem -LiteralPath $sk.PSPath -ErrorAction SilentlyContinue | ForEach-Object { @(Get-Valores $_.PSPath | ForEach-Object { "$($_.Value)" }) })) -join '|'
        if ($txt -match '(?i)firefox\.exe') { Remove-ChaveExportada -Chave ('HKCU\Software\Microsoft\Internet Explorer\LowRegistry\Audio\PolicyConfig\PropertyStore\' + $sk.PSChildName) -Motivo 'volume do firefox.exe no Mixer do Windows' }
    }

    # 2ª varredura de 29/11 (chaves sem valor, que a 1ª não listou): permissões do Windows (passkeys etc.) dadas a um
    # firefox.exe (o nome da chave é o caminho com '#' no lugar de '\'), cópias de notificação e o diagnóstico RADAR
    foreach ($base in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore') {
        foreach ($cap in @(Get-ChildItem -LiteralPath $base -ErrorAction SilentlyContinue)) {
            foreach ($sk in @(Get-ChildItem -LiteralPath (Join-Path $cap.PSPath 'NonPackaged') -ErrorAction SilentlyContinue | Where-Object { ($_.PSChildName -replace '#', '\') -match $EH_FIREFOX })) {
                Remove-ChaveExportada -Chave ($sk.Name -replace '^HKEY_LOCAL_MACHINE', 'HKLM' -replace '^HKEY_CURRENT_USER', 'HKCU') -Motivo "permissão '$($cap.PSChildName)' do Windows para um firefox.exe que não existe"
            }
        }
    }
    foreach ($sk in @(Get-ChildItem -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications\Backup' -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^Firefox' })) {
        Remove-ChaveExportada -Chave ($sk.Name -replace '^HKEY_CURRENT_USER', 'HKCU') -Motivo 'cópia das configurações de notificação do Firefox'
    }
    $radar = 'HKLM\SOFTWARE\Microsoft\RADAR\HeapLeakDetection\DiagnosedApplications\firefox.exe'
    if (Test-Path -LiteralPath ('Registry::' + $radar)) { Remove-ChaveExportada -Chave $radar -Motivo 'diagnóstico de memória do Windows sobre o firefox.exe' }

    # ---------------------------------------------------------------- 4. Valores soltos (o estado guarda; o RB devolve)
    Write-WOEtapa '4. Valores soltos: inicialização, associações, cache de nomes'
    foreach ($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run') {
        foreach ($v in Get-Valores $k) { if ($v.Name -like 'Mozilla-Firefox-*' -or "$($v.Value)" -match $EH_FIREFOX) { Remove-Valor $k $v.Name 'Firefox abrindo no logon (o executável não existe)' } }
    }
    foreach ($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run') {
        foreach ($v in Get-Valores $k) { if ($v.Name -like 'Mozilla-Firefox-*') { Remove-Valor $k $v.Name 'liga/desliga do Firefox no Gerenciador de Tarefas' } }
    }
    $rn = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunNotification'
    foreach ($v in Get-Valores $rn) { if ($v.Name -match '(?i)firefox|mozilla') { Remove-Valor $rn $v.Name 'aviso de "novo app na inicialização" do Firefox' } }
    foreach ($k in 'HKCU:\Software\RegisteredApplications', 'HKLM:\SOFTWARE\RegisteredApplications') {
        foreach ($v in Get-Valores $k) { if ($v.Name -match '^Firefox') { Remove-Valor $k $v.Name 'Firefox nos "Aplicativos padrão" do Windows' } }
    }
    $toast = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ApplicationAssociationToasts'
    foreach ($v in Get-Valores $toast) { if ($v.Name -match '^Firefox' -or $v.Name -match '(?i)^Applications\\firefox\.exe_') { Remove-Valor $toast $v.Name 'aviso "novo app para este tipo" do Firefox' } }
    $mui = "$hkcuC\Local Settings\Software\Microsoft\Windows\Shell\MuiCache"
    foreach ($v in Get-Valores $mui) { if ($v.Name -match $EH_FIREFOX -or $v.Name -match '(?i)\\private_browsing\.exe') { Remove-Valor $mui $v.Name 'nome em cache de um executável do Firefox' } }
    # extensões: padrão do usuário = FirefoxHTML-...  e as listas "Abrir com"
    foreach ($ext in @(Get-ChildItem -LiteralPath $hkcuC -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -like '.*' })) {
        $pad = (Get-ItemProperty -LiteralPath $ext.PSPath -ErrorAction SilentlyContinue).'(default)'
        if ("$pad" -match '^Firefox') { Remove-Valor ("$hkcuC\" + $ext.PSChildName) '' "padrão do usuário para $($ext.PSChildName) era $pad (some; vale o do sistema)" }
        $ow = Join-Path $ext.PSPath 'OpenWithProgids'
        foreach ($v in Get-Valores $ow) { if ($v.Name -match '^Firefox') { Remove-Valor ("$hkcuC\" + $ext.PSChildName + '\OpenWithProgids') $v.Name '"Abrir com" do Firefox' } }
    }
    $fe = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts'
    foreach ($ext in @(Get-ChildItem -LiteralPath $fe -ErrorAction SilentlyContinue)) {
        $base = "$fe\" + $ext.PSChildName
        foreach ($v in Get-Valores "$base\OpenWithProgids") { if ($v.Name -match '^Firefox') { Remove-Valor "$base\OpenWithProgids" $v.Name '"Abrir com" do Firefox (Explorer)' } }
        foreach ($v in Get-Valores "$base\OpenWithList") { if ($v.Name -ne 'MRUList' -and "$($v.Value)" -match '(?i)^firefox\.exe$') { Remove-Valor "$base\OpenWithList" $v.Name '"Abrir com" recente: firefox.exe' } }
        $uc = (Get-ItemProperty -LiteralPath "$base\UserChoice" -ErrorAction SilentlyContinue).ProgId
        if ("$uc" -match '^Firefox') { Write-WOAdiado -Oque "escolha do usuário $($ext.PSChildName) = $uc" -PorQue 'UserChoice tem hash e ACL do Windows: apagar à força quebra a associação' -ComoManual 'Configurações > Aplicativos > Aplicativos padrão > escolher outro para esse tipo' }
    }
    foreach ($pr in 'http', 'https', 'mailto') {
        $uc = (Get-ItemProperty -LiteralPath "HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\$pr\UserChoice" -ErrorAction SilentlyContinue).ProgId
        if ("$uc" -match '^Firefox') { Write-WOAdiado -Oque "protocolo $pr escolhido = $uc" -PorQue 'UserChoice tem hash e ACL do Windows' -ComoManual 'Configurações > Aplicativos > Aplicativos padrão > Microsoft Edge > Definir padrão' }
        else { Write-WOInfo "protocolo ${pr}: escolha do usuário = $uc (não é o Firefox)" }
    }

    # ---------------------------------------------------------------- 5. Firewall, Defender e conferência final
    Write-WOEtapa '5. Firewall e Defender'
    $fw = @(Get-NetFirewallApplicationFilter -ErrorAction SilentlyContinue | Where-Object { $_.Program -match $EH_FIREFOX })
    if ($fw.Count) { Write-WOAdiado -Oque "$($fw.Count) regra(s) de firewall do Firefox" -PorQue 'não havia nenhuma no levantamento de 29/11: conferir antes de apagar' -ComoManual 'Get-NetFirewallApplicationFilter | ? Program -match firefox | Get-NetFirewallRule | Remove-NetFirewallRule' }
    else { Write-WOJa 'nenhuma regra de firewall do Firefox'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    $mp = Get-MpPreference
    $exc = @(@($mp.ExclusionPath) + @($mp.ExclusionProcess) | Where-Object { $_ -match '(?i)firefox|mozilla' })
    foreach ($e in $exc) { Write-WOAdiado -Oque "exclusão do Defender: $e" -PorQue 'exclusão é camada do 32_DefenderLeve' -ComoManual "Remove-MpPreference -ExclusionPath '$e' (ou -ExclusionProcess)" }
    if (-not $exc.Count) { Write-WOJa 'nenhuma exclusão do Defender para o Firefox'; (Get-WOContexto).Contadores.JaNoAlvo++ }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
