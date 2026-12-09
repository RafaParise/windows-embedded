<#
MÓDULO   : 29_Faxina
OBJETIVO : Tirar o PC HelpSoft Driver Updater e os restos do Ollama (pedido do Rafael, 29/11/2026), os restos de
           programas já desinstalados (serviço, tarefas, entradas e pastas órfãs) e o que abre sozinho sem servir ao
           uso (Docker, Firefox de teste do ARENA, Wise com otimização automática, dicas do Windows).
RISCO    : BAIXO — nada é apagado: pastas vão para a quarentena no D:, chaves de registro e tarefas são exportadas
           antes; inicialização só é DESLIGADA (o mesmo mecanismo do Gerenciador de Tarefas).
REVERSÃO : RB_29_Faxina.ps1 (devolve pastas, chaves, tarefas, regras de firewall, variável e inicialização)
IMPACTO  : O PC HelpSoft some (programa e tarefa); o Docker Desktop passa a abrir só quando você abrir (economiza a
           máquina WSL dele, 1 a 2 GB de RAM desde o logon); os 3 Firefox de teste do ARENA param de abrir no logon e
           de se atualizar sozinhos; o Wise deixa de rodar em segundo plano (seção 12.2: só ANTES da sessão, à mão).
TESTE    : Depois de reiniciar: Steam, OBS, JBL, Handy, WARP, Tailscale e KDE Connect abrem como antes; o Docker abre
           pelo menu Iniciar; nenhum aviso de programa faltando.
FONTE    : Levantamento só de leitura de 29/11/2026 (serviços/tarefas/Run cujo executável não existe mais; entradas de
           desinstalação com desinstalador ausente). StartupApproved: valor binário 03 = desligado pelo usuário, o que
           o Gerenciador de Tarefas grava (docs: learn.microsoft.com, "Startup apps" do Windows).
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '29_Faxina' -Apply:$Apply -RegistroProibido @('HKLM:\SOFTWARE\Policies')
$ErrorActionPreference = 'Stop'

$QUAR = 'D:\_quarentena_WinOptimizador\29_Faxina'   # HDD que fica (não vai ser formatado na troca para o Linux)
$HKCURun = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$Aprov = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
$Desligado = [byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # 03 = desligado pelo usuário (Gerenciador de Tarefas)

# reg.exe escreve na saída de erro e, com ErrorActionPreference=Stop, o PowerShell 5.1 transforma isso em exceção
# (armadilha conhecida): aqui vale só o código de saída.
function Invoke-Reg {
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $null = & reg.exe @args 2>&1; return $LASTEXITCODE } finally { $ErrorActionPreference = $eap }
}

function Get-NomeSeguro { param([string]$Texto) return (($Texto -replace '[:\\/ *?"<>|{}]', '_').Trim('_')) }

# Quarentena = pasta PROTEGIDA (só SISTEMA/Administradores gravam; revisão de segurança de 29/11): o RB importa .reg e
# recria tarefas a partir dela com poder de administrador; se um programa comum pudesse trocar esses arquivos, seria
# escalada de privilégio. Além da ACL, cada .reg/.xml tem o SHA-256 gravado no estado e conferido pelo RB.
$QUAR_RAIZ = 'D:\_quarentena_WinOptimizador'
function Test-Quarentena {
    if (-not (Test-Path -LiteralPath 'D:\')) { throw 'o D: (HDD) não está presente: sem quarentena, nada é movido' }
    if ((Get-Volume -DriveLetter D).FileSystemType -ne 'NTFS') { throw 'o D: não é NTFS' }
    if (Test-WOTemReparse -Caminho $QUAR_RAIZ) { throw 'a quarentena passa por junção/link: recusado' }
    [void](Initialize-WOPastaProtegida -Caminho $QUAR_RAIZ -PodeCorrigir)
}
function Get-Sha256 { param([string]$Arquivo)
    $h = [Security.Cryptography.SHA256]::Create(); $s = [IO.File]::OpenRead($Arquivo)
    try { return ([BitConverter]::ToString($h.ComputeHash($s)) -replace '-', '') } finally { $s.Dispose(); $h.Dispose() }
}

# Pasta -> quarentena (D:). Move inteira; o RB move de volta.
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
        $nOrig = @(Get-ChildItem -LiteralPath $Origem -Recurse -File -Force).Count
        $nDest = @(Get-ChildItem -LiteralPath $destino -Recurse -File -Force).Count
        if ($nDest -lt $nOrig) { throw "cópia incompleta ($nDest de $nOrig arquivos): a origem fica" }
        Remove-Item -LiteralPath $Origem -Recurse -Force
    })
}

# Chave inteira do registro: exporta (.reg) e apaga; o RB importa.
function Remove-ChaveExportada {
    param([string]$Chave, [string]$Motivo)   # formato do reg.exe: HKLM\..., HKCU\...
    if (-not (Test-Path -LiteralPath ('Registry::' + $Chave))) { Write-WOJa "$Chave ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    $arq = Join-Path $QUAR ("reg_{0}.reg" -f (Get-NomeSeguro $Chave))
    [void](Invoke-WOAcao -Descricao ("exportar e apagar a chave {0} | {1}" -f $Chave, $Motivo) -Acao {
        Test-Quarentena
        New-Item -ItemType Directory -Path $QUAR -Force | Out-Null
        $c = Invoke-Reg export $Chave $arq /y
        if ($c -ne 0 -or -not (Test-Path -LiteralPath $arq)) { throw "reg export falhou ($c): a chave fica" }
        Save-WOEstado -Chave "regexp|$Chave" -Valor ([ordered]@{ Chave = $Chave; Arquivo = $arq; Sha = (Get-Sha256 $arq) })
        $c = Invoke-Reg delete $Chave /f
        if ($c -ne 0) { throw "reg delete falhou ($c)" }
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
        New-Item -ItemType Directory -Path $QUAR -Force | Out-Null
        Save-WOEstado -Chave "quarq|$Arquivo" -Valor ([ordered]@{ Origem = $Arquivo; Destino = $destino })
        Move-Item -LiteralPath $Arquivo -Destination $destino -Force
    })
}

try {
    New-Item -ItemType Directory -Path (Join-Path (Get-WORaiz) '_baseline\estado') -Force | Out-Null
    Write-WOEtapa 'Ponto de restauração (hoje o C: não tem nenhum)'
    if (Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Where-Object { $_.Description -eq 'ANTES-29-FAXINA' }) { Write-WOJa 'ponto de restauração ANTES-29-FAXINA existe'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        [void](Invoke-WOAcao -Descricao 'ligar a proteção do sistema no C: e criar o ponto ANTES-29-FAXINA' -Acao {
            Enable-ComputerRestore -Drive 'C:\'
            New-WOPontoRestauracao -Descricao 'ANTES-29-FAXINA'
        })
    }

    Write-WOEtapa 'Quarentena protegida (só administradores) e marca SHA-256 do que já foi exportado'
    if (Test-Path -LiteralPath $QUAR_RAIZ) {
        $est = (Get-WOContexto).Estado
        $semSha = @($est.Keys | Where-Object { ($_ -like 'regexp|*' -or $_ -like 'taskxml|*') -and -not $est.Contains("sha|$_") -and -not (ConvertTo-WOHashtable $est[$_]).Sha })
        if ((Test-WOPastaProtegida -Caminho $QUAR_RAIZ) -and -not $semSha.Count) { Write-WOJa 'quarentena protegida e com SHA-256'; (Get-WOContexto).Contadores.JaNoAlvo++ }
        else {
            [void](Invoke-WOAcao -Descricao ("proteger {0} (ACL só administradores, filhos herdam) e gravar o SHA-256 de {1} arquivo(s) exportado(s)" -f $QUAR_RAIZ, $semSha.Count) -Acao {
                Test-Quarentena
                $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
                # só o CONTEÚDO volta a herdar da raiz protegida (resetar a raiz a faria herdar do D: de novo)
                try { $null = & icacls.exe (Join-Path $QUAR_RAIZ '*') /reset /t /c /q 2>&1 } finally { $ErrorActionPreference = $eap }
                if (-not (Test-WOPastaProtegida -Caminho $QUAR_RAIZ)) { throw 'a quarentena não ficou protegida' }
                foreach ($k in $semSha) {
                    $item = ConvertTo-WOHashtable $est[$k]
                    $arqK = if ($item.Arquivo) { $item.Arquivo } else { $item.Xml }
                    Save-WOEstado -Chave "sha|$k" -Valor ([ordered]@{ Arquivo = $arqK; Sha = (Get-Sha256 $arqK) })
                }
            })
        }
    }

    # ---------------------------------------------------------------- A. Pedido explícito: PC HelpSoft e Ollama
    Write-WOEtapa 'A1. PC HelpSoft Driver Updater (o desinstalador dele já sumiu: remoção manual completa)'
    $pch = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -like '*\PCHelpSoft\*' }
    foreach ($p in $pch) { [void](Invoke-WOAcao -Descricao "encerrar $($p.Name) ($($p.Id))" -Acao { Stop-Process -Id $p.Id -Force }) }
    foreach ($s in @(Get-CimInstance Win32_Service | Where-Object { $_.PathName -like '*PCHelpSoft*' })) {
        Write-WOAviso "serviço do PC HelpSoft encontrado: $($s.Name) — exportado e apagado"
        [void](Invoke-WOAcao -Descricao "parar o serviço $($s.Name)" -Acao { Stop-Service -Name $s.Name -Force -ErrorAction SilentlyContinue })
        Remove-ChaveExportada -Chave "HKLM\SYSTEM\CurrentControlSet\Services\$($s.Name)" -Motivo 'serviço do PC HelpSoft'
    }
    Remove-TarefaExportada -Caminho '\' -Nome 'PCHelpSoft Driver Updater' -Motivo 'abre o atualizador sozinho'
    Remove-ChaveExportada -Chave 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{71D45518-260C-46A3-814F-FC5156E385DF}' -Motivo 'entrada de desinstalação (desinstalador ausente)'
    Remove-ChaveExportada -Chave 'HKLM\SOFTWARE\PCHelpSoft' -Motivo 'configuração do PC HelpSoft'
    Remove-ChaveExportada -Chave 'HKLM\SOFTWARE\WOW6432Node\PCHelpSoft' -Motivo 'configuração do PC HelpSoft (32 bits)'
    Remove-ChaveExportada -Chave 'HKCU\Software\PCHelpSoft' -Motivo 'configuração do PC HelpSoft (usuário)'
    Move-ParaQuarentena -Origem 'C:\Program Files\PCHelpSoft' -Motivo 'programa'
    Move-ParaQuarentena -Origem 'C:\ProgramData\PCHelpSoft' -Motivo 'dados'
    Move-ParaQuarentena -Origem (Join-Path $env:APPDATA 'PCHelpSoft') -Motivo 'dados do usuário'
    foreach ($lnk in @(Get-ChildItem "$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$env:APPDATA\Microsoft\Windows\Start Menu\Programs", "$env:PUBLIC\Desktop", "$env:USERPROFILE\Desktop" -Recurse -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'PCHelpSoft|Driver Updater' })) {
        if ($lnk.PSIsContainer) { Move-ParaQuarentena -Origem $lnk.FullName -Motivo 'pasta do menu Iniciar' } else { Remove-ArquivoQuarentena -Arquivo $lnk.FullName -Motivo 'atalho' }
    }

    Write-WOEtapa 'A2. Ollama (programa e modelos já tinham saído em 13/11; sobraram estes restos)'
    Remove-ChaveExportada -Chave 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\{44E83376-CE68-45EB-8FC1-393500EB558C}_is1' -Motivo 'entrada de desinstalação (desinstalador ausente)'
    Remove-ArquivoQuarentena -Arquivo (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup\Ollama.lnk') -Motivo 'abria no logon um programa que não existe'
    Move-ParaQuarentena -Origem (Join-Path $env:APPDATA 'ollama app.exe') -Motivo 'cache do navegador embutido do Ollama'
    foreach ($d in (Join-Path $env:LOCALAPPDATA 'Ollama'), (Join-Path $env:USERPROFILE '.ollama'), (Join-Path $env:LOCALAPPDATA 'Programs\Ollama')) { Move-ParaQuarentena -Origem $d -Motivo 'pasta do Ollama' }
    $regras = @(Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match '^ollama' })
    foreach ($r in $regras) {
        $f = $r | Get-NetFirewallApplicationFilter; $pf = $r | Get-NetFirewallPortFilter
        $dados = [ordered]@{ Name = $r.Name; DisplayName = $r.DisplayName; Direction = "$($r.Direction)"; Action = "$($r.Action)"; Profile = "$($r.Profile)"; Enabled = "$($r.Enabled)"; Program = $f.Program; Protocol = "$($pf.Protocol)"; LocalPort = @($pf.LocalPort) }
        [void](Invoke-WOAcao -Descricao ("apagar a regra de firewall {0} ({1}, {2}) | programa não existe mais" -f $r.DisplayName, $r.Direction, $pf.Protocol) -Acao {
            Save-WOEstado -Chave "fw|$($dados.Name)" -Valor $dados
            Remove-NetFirewallRule -Name $dados.Name
        })
    }
    $oh = [Environment]::GetEnvironmentVariable('OLLAMA_HOST', 'User')
    if ($null -ne $oh) {
        [void](Invoke-WOAcao -Descricao "apagar a variável de usuário OLLAMA_HOST (era $oh) | nada mais usa (conferido nos scripts do kit e do univo)" -Acao {
            Save-WOEstado -Chave 'env|User|OLLAMA_HOST' -Valor ([ordered]@{ Escopo = 'User'; Nome = 'OLLAMA_HOST'; Valor = $oh })
            [Environment]::SetEnvironmentVariable('OLLAMA_HOST', $null, 'User')
        })
    } else { Write-WOJa 'variável OLLAMA_HOST ausente'; (Get-WOContexto).Contadores.JaNoAlvo++ }

    # ---------------------------------------------------------------- B. Restos de programas já desinstalados
    Write-WOEtapa 'B. Restos de programas desinstalados (executável não existe mais)'
    $ee = Get-CimInstance Win32_Service -Filter "Name='ElevExec'" -ErrorAction SilentlyContinue
    if ($ee -and -not (Test-Path -LiteralPath 'C:\Program Files (x86)\EaseUS\Fixo\ElevExec.exe')) {
        Remove-ChaveExportada -Chave 'HKLM\SYSTEM\CurrentControlSet\Services\ElevExec' -Motivo 'serviço automático do EaseUS Fixo, que foi desinstalado (o executável sumiu)'
        Write-WOInfo 'o serviço some da lista depois de reiniciar'
    } else { Write-WOJa 'serviço ElevExec ausente ou com executável presente'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    # entradas de desinstalação órfãs (o desinstalador e a pasta não existem): achadas pelo nome, conferidas uma a uma
    $un = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
    foreach ($base in $un) {
        foreach ($k in @(Get-ChildItem -LiteralPath $base -ErrorAction SilentlyContinue)) {
            $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
            if ($p.DisplayName -notmatch '^(Infanto PC|RetroArch|Icewind Dale 2)') { continue }
            $exe = if ("$($p.UninstallString)" -match '^"([^"]+)"') { $Matches[1] } else { ("$($p.UninstallString)" -split ' ')[0] }
            $pasta = Split-Path $exe -Parent
            if ((Test-Path -LiteralPath $exe) -or (Test-Path -LiteralPath $pasta)) { Write-WOInfo "$($p.DisplayName): a pasta $pasta existe — entrada mantida"; continue }
            $reg = $k.Name -replace '^HKEY_LOCAL_MACHINE', 'HKLM' -replace '^HKEY_CURRENT_USER', 'HKCU'
            Remove-ChaveExportada -Chave $reg -Motivo ("entrada órfã de '{0}' (não existe {1})" -f $p.DisplayName, $pasta)
        }
    }
    Remove-TarefaExportada -Caminho '\' -Nome 'Iniciar X-Mouse' -Motivo 'o X-Mouse Button Control não está mais instalado'
    Remove-TarefaExportada -Caminho '\WinOptimizador\' -Nome 'RetroBar' -Motivo 'RetroBar desinstalado; visual 97 revogado (13.2)'
    foreach ($t in @(Get-ScheduledTask -TaskPath '\Mozilla\' -ErrorAction SilentlyContinue)) {
        $exe = @($t.Actions | ForEach-Object { $_.Execute })[0]
        if ($exe -and -not (Test-Path -LiteralPath $exe)) { Remove-TarefaExportada -Caminho $t.TaskPath -Nome $t.TaskName -Motivo "Firefox de teste que não existe mais ($exe)" }
    }
    $amd = Get-WOReg -Caminho $HKCURun -Nome 'AMDNoiseSuppression'
    if ($amd.Existe -and -not (Test-Path -LiteralPath "$env:windir\system32\AMD\ANR\AMDNoiseSuppression.exe")) {
        [void](Remove-WOReg -Caminho $HKCURun -Nome 'AMDNoiseSuppression' -Motivo 'aponta para um executável da AMD que não existe mais')
    }
    Move-ParaQuarentena -Origem (Join-Path $env:APPDATA 'GOG Galaxy Notifications Renderer') -Motivo 'resto do GOG Galaxy (desinstalado)'

    # ---------------------------------------------------------------- C. Inicialização: só o que serve ao uso
    Write-WOEtapa 'C. Inicialização mais leve (desligar, não apagar)'
    if ((Get-WOReg -Caminho $HKCURun -Nome 'Docker Desktop').Existe) {
        [void](Set-WOReg -Caminho $Aprov -Nome 'Docker Desktop' -Tipo Binary -Valor $Desligado -Motivo 'Docker sobe uma máquina WSL (1-2 GB de RAM) a cada logon; abre quando você abrir')
    }
    foreach ($v in @((Get-ItemProperty -LiteralPath $HKCURun -ErrorAction SilentlyContinue).PSObject.Properties | Where-Object { $_.Name -like 'Mozilla-Firefox-*' })) {
        $ap = (Get-WOReg -Caminho $Aprov -Nome $v.Name)
        if ($ap.Existe -and @(3, 7) -contains [int](@($ap.Valor)[0])) { Write-WOJa "$($v.Name) já desligado pelo usuário"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        if ("$($v.Value)" -like '*\ARENA-testes\*') {
            [void](Set-WOReg -Caminho $Aprov -Nome $v.Name -Tipo Binary -Valor $Desligado -Motivo 'Firefox de TESTE do ARENA reabrindo no logon')
        }
    }
    foreach ($t in @(Get-ScheduledTask -TaskPath '\Mozilla\' -ErrorAction SilentlyContinue)) {
        if ((@($t.Actions | ForEach-Object { $_.Execute }) -join ' ') -like '*\ARENA-testes\*') {
            [void](Set-WOTarefa -Caminho $t.TaskPath -Nome $t.TaskName -Habilitada $false -Motivo 'atualização em segundo plano de um Firefox de teste do ARENA (a versão fixa é o objetivo do teste)')
        }
    }
    # O Wise estava com otimização automática A CADA 5 MIN (MemoryConfig.ini: AutoOpt=1, periodOpt=1, periodMinute=5):
    # despejo de working set em plena sessão = o stutter da seção 10.3. Desliga no próprio programa e no logon.
    $wiseIni = Join-Path $env:APPDATA 'Wise Memory Optimzer\MemoryConfig.ini'
    if (Test-Path -LiteralPath $wiseIni) {
        $txt = [IO.File]::ReadAllText($wiseIni)
        $novo = $txt -replace '(?m)^AutoOpt=1', 'AutoOpt=0' -replace '(?m)^periodOpt=1', 'periodOpt=0' -replace '(?m)^AutoRun=1', 'AutoRun=0'
        if ($novo -eq $txt) { Write-WOJa 'Wise sem otimização automática nem início com o Windows'; (Get-WOContexto).Contadores.JaNoAlvo++ }
        else {
            [void](Invoke-WOAcao -Descricao "Wise: AutoOpt, periodOpt (a cada 5 min) e AutoRun 1 -> 0 em $wiseIni | seções 10.3 e 12.2" -Acao {
                [void](Backup-WOArquivo -Origem $wiseIni)
                Get-Process -Name 'WiseMemoryOptimzer' -ErrorAction SilentlyContinue | Stop-Process -Force
                Start-Sleep -Seconds 1
                # mesma codificação do arquivo original (o Wise lê UTF-16 ou ANSI conforme a versão)
                $b = [IO.File]::ReadAllBytes($wiseIni)
                $enc = if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { New-Object Text.UnicodeEncoding($false, $true) }
                       elseif ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { New-Object Text.UTF8Encoding($true) }
                       else { [Text.Encoding]::Default }
                [IO.File]::WriteAllText($wiseIni, $novo, $enc)
            })
        }
    }
    # Wise aberto À MÃO com a otimização automática desligada é o uso permitido (12.2: antes da sessão): não fecho.
    [void](Set-WOTarefa -Caminho '\' -Nome 'Wise Memory Optimizer Task.job' -Habilitada $false -Motivo 'seção 12.2: o Wise só roda à mão, ANTES da sessão; em segundo plano despeja o cache de shader da Vega 7 (o ISLC já cuida da memória)')
    $soft = @(Get-ScheduledTask -TaskPath '\SoftLanding\*' -ErrorAction SilentlyContinue)
    foreach ($t in $soft) { [void](Set-WOTarefa -Caminho $t.TaskPath -Nome $t.TaskName -Habilitada $false -Motivo 'dicas e sugestões do Windows (seção 13.3)') }

    # ---------------------------------------------------------------- D. Adiados (registrados, não feitos)
    Write-WOEtapa 'D. Adiados'
    if (Test-Path -LiteralPath 'C:\Program Files\WindowsApps.tmp') {
        Write-WOAdiado -Oque 'C:\Program Files\WindowsApps.tmp (2,8 GB, de 30/10/2026)' -PorQue 'resto de operação na pasta de apps da Store, com dono TrustedInstaller: apagar exige tomar posse em Program Files (regra 8) e não há prova de que nada a usa' -ComoManual 'conferir em Configurações > Apps que a Store e o Game Bar funcionam; então: takeown /f "C:\Program Files\WindowsApps.tmp" /r /d s; icacls ... /grant *S-1-5-32-544:F /t; apagar a pasta'
    }
    Write-WOAdiado -Oque 'pastas de montagem do ARENA em %LOCALAPPDATA% (ARENA-android 20 GB, ARENA-montagem 6 GB, ARENA-montagem-2026.11.13.2 4,3 GB, ARENA-testes 4,1 GB, ARENA-release-2026.11.14 1,7 GB)' -PorQue 'são trabalho do projeto ARENA (outra linha de trabalho); apagar sem o Rafael pode perder build ou teste em andamento' -ComoManual 'o Rafael diz quais montagens antigas podem sair; o resto vai junto na cópia do Kodak'
    Write-WOAdiado -Oque 'dados do Docker Desktop (11,5 GB em %LOCALAPPDATA%\Docker) e WSL (wsl + wslc, 12 GB)' -PorQue 'imagens e distribuições podem ter trabalho; limpar exige o Docker aberto' -ComoManual 'abrir o Docker e rodar: docker system prune (só o que não está em uso); wsl --manage Ubuntu --set-sparse true para o disco encolher'
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
