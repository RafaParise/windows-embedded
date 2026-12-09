<#
MÓDULO   : 11_Perfis
OBJETIVO : Perfis de sessão: instala os perfis de OBS A (x264 CRF) e B (AMF CQP), cria a pasta de
           gravação no HDD Samsung e define a sessão no Process Lasso (CPU Sets suaves + prioridade).
RISCO    : BAIXO
REVERSÃO : RB_11_Perfis.ps1
IMPACTO  : - OBS: 2 perfis novos ("WinOpt A - x264 CRF" e "WinOpt B - AMF CQP"), saída em D:\Gravacoes OBS.
             O perfil "Sem nome" do usuário NÃO é tocado. A prioridade própria do OBS (global.ini)
             passa de High para AboveNormal, para concordar com a regra do Process Lasso (seção 10.2).
           - Process Lasso: obs64.exe e pcsx2-qt.exe PERDEM as máscaras RÍGIDAS de afinidade
             (proibidas pela seção 10.2); recebem CPU Sets (afinidade suave). rpcs3/pcsx2 = High,
             OBS = Above Normal (token do .ini: 'above normal', com espaço). O Process Lasso é reiniciado uma vez para reler o .ini.
           - Nada de memória é limpo aqui: o NoDamage.bat pede ao ISLC (dono) um -purge ANTES da sessão.
TESTE    : Portão final (seção 10.1): 2 sessões de 20 min na MESMA cena de God of War, uma com
           "NoDamage.bat rpcs3 A" e outra com "NoDamage.bat rpcs3 B". No log do OBS comparar
           "skipped frames due to encoding lag" e "frames missed due to rendering lag".
           Perfil com qualquer valor > 0 está descartado; se os dois zerarem, fica o x264 (A).

CPU Sets escolhidos (ponto de partida — MEDIR, não é verdade absoluta):
  pcsx2-qt.exe : (0;2;4;6)          = 1º thread dos núcleos 0-3 — mantido como o usuário já tinha.
  obs64.exe    : (1;3;5;7;8;9;10;11) = irmãos SMT dos núcleos 0-3 + núcleos 4-5 inteiros.
                 Com o PCSX2, OBS e emulador não disputam o mesmo processador lógico; o
                 escalonador do Windows ainda prefere os núcleos 4-5 livres para o x264.
  rpcs3.exe    : sem CPU Set — o RPCS3 escala com todos os 12 threads (SPU/PPU); limitar custa fps.
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '11_Perfis' -Apply:$Apply

# ----------------------------------------------------------------------------
# Parâmetros desta máquina
# ----------------------------------------------------------------------------
$raiz          = Get-WORaiz
$modelos       = Join-Path $raiz 'OBS\Perfis'
$obsDir        = Join-Path $env:APPDATA 'obs-studio'
$obsPerfis     = Join-Path $obsDir 'basic\profiles'
$obsGlobal     = Join-Path $obsDir 'global.ini'
$saidaGravacao = 'D:\Gravacoes OBS'
$plIni         = 'C:\ProgramData\ProcessLasso\config\prolasso.ini'

$alvosPL   = @('obs64.exe', 'pcsx2-qt.exe', 'rpcs3.exe')
$prioNovas = @('rpcs3.exe', 'high', 'pcsx2-qt.exe', 'high', 'obs64.exe', 'above normal')
$cpuSetsNovos = @('obs64.exe', '(1;3;5;7;8;9;10;11)', 'pcsx2-qt.exe', '(0;2;4;6)')

function Get-HashArquivo { param([string]$P) if (Test-Path -LiteralPath $P) { (Get-FileHash -LiteralPath $P -Algorithm SHA256).Hash } else { $null } }

try {
    $obsRodando = [bool](Get-Process -Name obs64 -ErrorAction SilentlyContinue)

    # ========================================================================
    # PARTE A — perfis de OBS (arquivos importáveis em OBS\Perfis\ + instalação)
    # ========================================================================
    Write-WOEtapa 'PARTE A — perfis de OBS A (x264) e B (AMF)'
    if (-not (Test-Path -LiteralPath $modelos)) {
        Write-WOErro "Modelos de perfil não encontrados em $modelos"
    } elseif (-not (Test-Path -LiteralPath $obsPerfis)) {
        Write-WOErro "Pasta de perfis do OBS não existe ($obsPerfis) — abra o OBS uma vez e rode de novo."
    } elseif ($obsRodando) {
        Write-WOErro 'OBS está aberto: ele regrava os perfis ao fechar. Feche o OBS e rode de novo.'
    } else {
        foreach ($m in Get-ChildItem -LiteralPath $modelos -Directory) {
            # Arquivo com BOM quebraria o primeiro [General] no parser do OBS
            foreach ($f in Get-ChildItem -LiteralPath $m.FullName -File) {
                $b = [IO.File]::ReadAllBytes($f.FullName)
                if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { Write-WOAviso "$($f.Name) do modelo $($m.Name) tem BOM — o OBS pode ignorar a 1ª seção" }
            }
            $destino = Join-Path $obsPerfis $m.Name
            $nome = ((Get-Content -LiteralPath (Join-Path $m.FullName 'basic.ini') -Encoding UTF8) | Where-Object { $_ -like 'Name=*' } | Select-Object -First 1) -replace '^Name=', ''
            if (Test-Path -LiteralPath $destino) {
                $igual = $true
                foreach ($f in Get-ChildItem -LiteralPath $m.FullName -File) {
                    if ((Get-HashArquivo $f.FullName) -ne (Get-HashArquivo (Join-Path $destino $f.Name))) { $igual = $false }
                }
                if ($igual) { Write-WOJa "perfil '$nome' instalado e idêntico ao modelo"; (Get-WOContexto).Contadores.JaNoAlvo++ }
                else { Write-WOAviso "perfil '$nome' já existe em $destino e DIFERE do modelo — mantido como está (apague a pasta para reinstalar)" }
            } else {
                [void](Invoke-WOAcao -Descricao "instalar perfil OBS '$nome' em $destino" -Acao {
                    Save-WOEstado -Chave "obsperfil|$destino" -Valor ([ordered]@{ Destino = $destino; Existia = $false })
                    Copy-Item -LiteralPath $m.FullName -Destination $destino -Recurse -Force
                })
            }
        }

        # Prioridade própria do OBS: o dono da prioridade é o Process Lasso (seção 12). O OBS
        # se auto-promove para High ao abrir; isso brigaria com a regra "OBS = Above Normal"
        # (seção 10.2: o emulador precisa ganhar a disputa de CPU). Os dois passam a concordar.
        Write-WOEtapa 'Prioridade própria do OBS (global.ini)'
        if (Test-Path -LiteralPath $obsGlobal) {
            $bytes  = [IO.File]::ReadAllBytes($obsGlobal)
            $temBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
            $linhas = [System.Collections.Generic.List[string]]([IO.File]::ReadAllLines($obsGlobal))
            $iGeneral = $linhas.IndexOf('[General]')
            $iPrio = -1
            for ($i = 0; $i -lt $linhas.Count; $i++) { if ($linhas[$i] -like 'ProcessPriority=*') { $iPrio = $i; break } }
            $atualPrio = '<ausente: OBS usa Normal>'
            if ($iPrio -ge 0) { $atualPrio = $linhas[$iPrio].Substring(16) }
            if ($atualPrio -eq 'AboveNormal') {
                Write-WOJa 'OBS ProcessPriority = AboveNormal'; (Get-WOContexto).Contadores.JaNoAlvo++
            } elseif ($iGeneral -lt 0) {
                Write-WOAviso 'global.ini sem seção [General] — ajuste manual: OBS → Configurações → Avançado → Prioridade do processo = Acima do normal'
            } else {
                [void](Invoke-WOAcao -Descricao "OBS global.ini ProcessPriority: $atualPrio -> AboveNormal | concorda com a regra do Process Lasso (10.2)" -Acao {
                    [void](Backup-WOArquivo -Origem $obsGlobal)
                    if ($iPrio -ge 0) { $linhas[$iPrio] = 'ProcessPriority=AboveNormal' } else { $linhas.Insert($iGeneral + 1, 'ProcessPriority=AboveNormal') }
                    [IO.File]::WriteAllLines($obsGlobal, $linhas, (New-Object Text.UTF8Encoding($temBom)))
                })
            }
        } else { Write-WOAviso "global.ini do OBS não encontrado ($obsGlobal)" }
    }

    # ========================================================================
    # Pasta de gravação no HDD Samsung (nunca no SSD do sistema durante a gravação)
    # ========================================================================
    Write-WOEtapa 'Pasta de gravação no HDD (D:)'
    $volD = Get-Volume -DriveLetter D -ErrorAction SilentlyContinue
    if (-not $volD) {
        Write-WOErro 'Volume D: não encontrado — os perfis apontam para D:\Gravacoes OBS.'
    } else {
        $livreGB = [math]::Round($volD.SizeRemaining / 1GB, 1)
        Write-WOInfo ("D: ({0}) livre: {1} GB" -f $volD.FileSystemLabel, $livreGB)
        if ($livreGB -lt 15) { Write-WOAviso "Só $livreGB GB livres em D:. Cada sessão de teste de 20 min ocupa ~3-6 GB. Libere espaço no HDD." }
        if (Test-Path -LiteralPath $saidaGravacao) { Write-WOJa "$saidaGravacao existe"; (Get-WOContexto).Contadores.JaNoAlvo++ }
        else {
            [void](Invoke-WOAcao -Descricao "criar $saidaGravacao" -Acao {
                Save-WOEstado -Chave "dir|$saidaGravacao" -Valor ([ordered]@{ Caminho = $saidaGravacao; Existia = $false })
                New-Item -ItemType Directory -Path $saidaGravacao -Force | Out-Null
            })
        }
    }

    # ========================================================================
    # PARTE B — sessão no Process Lasso (dono de prioridade/afinidade, seção 12)
    # ========================================================================
    Write-WOEtapa 'PARTE B — regras de sessão no Process Lasso'
    if (-not (Test-Path -LiteralPath $plIni)) {
        Write-WOErro "Config do Process Lasso não encontrada: $plIni"
    } else {
        $txt = [IO.File]::ReadAllText($plIni, [Text.Encoding]::Unicode)
        $linhasPL = $txt -split "`r`n"

        function Get-PLIndice { param([string]$Chave) for ($i = 0; $i -lt $linhasPL.Count; $i++) { if ($linhasPL[$i].StartsWith("$Chave=")) { return $i } } return -1 }
        # Sempre chamar com @(...) — retorno enumerado normal (sem vírgula unária, que aninharia o array)
        function Split-PL { param([string]$Linha) $v = $Linha.Substring($Linha.IndexOf('=') + 1); if ($v -eq '') { return } $v -split ',' }
        # Remove de uma lista "a,b,c,..." os grupos (de tamanho $Passo) cujo 1º item é um processo-alvo
        function Remove-Grupos { param([string[]]$Itens, [int]$Passo)
            for ($i = 0; $i -lt $Itens.Count; $i += $Passo) {
                if ($alvosPL -notcontains $Itens[$i].ToLowerInvariant()) { for ($j = 0; $j -lt $Passo; $j++) { $Itens[$i + $j] } }
            }
        }
        # O Process Lasso normaliza a notação ao reler (ex.: "(7;8;9;10;11)" vira "(7-11)").
        # Por isso a comparação é SEMÂNTICA: expande intervalos e compara o conjunto de CPUs.
        function Expand-CpuSet { param([string]$Texto)
            $nums = foreach ($parte in ($Texto.Trim('(', ')') -split ';')) {
                if ($parte -match '^(\d+)-(\d+)$') { [int]$Matches[1]..[int]$Matches[2] } elseif ($parte -match '^\d+$') { [int]$parte }
            }
            return (($nums | Sort-Object -Unique) -join ',')
        }
        function Test-SessaoPL { param([string[]]$Pri, [string[]]$Aff, [string[]]$Cpu)
            $esperadoPri = @{ 'rpcs3.exe' = 'high'; 'pcsx2-qt.exe' = 'high'; 'obs64.exe' = 'above normal' }
            $esperadoCpu = @{ 'obs64.exe' = (Expand-CpuSet '(1;3;5;7;8;9;10;11)'); 'pcsx2-qt.exe' = (Expand-CpuSet '(0;2;4;6)') }
            $vistoPri = @{}; for ($i = 0; $i -lt $Pri.Count; $i += 2) { $vistoPri[$Pri[$i].ToLowerInvariant()] = $Pri[$i + 1].ToLowerInvariant() }
            foreach ($k in $esperadoPri.Keys) { if ($vistoPri[$k] -ne $esperadoPri[$k]) { return $false } }
            for ($i = 0; $i -lt $Aff.Count; $i += 3) { if ($alvosPL -contains $Aff[$i].ToLowerInvariant()) { return $false } }
            $vistoCpu = @{}; for ($i = 0; $i -lt $Cpu.Count; $i += 2) { $vistoCpu[$Cpu[$i].ToLowerInvariant()] = Expand-CpuSet $Cpu[$i + 1] }
            foreach ($k in $esperadoCpu.Keys) { if ($vistoCpu[$k] -ne $esperadoCpu[$k]) { return $false } }
            if ($vistoCpu.ContainsKey('rpcs3.exe')) { return $false }
            return $true
        }
        function Show-Grupos { param([string[]]$Itens, [int]$Passo)
            $r = @(); for ($i = 0; $i -lt $Itens.Count; $i += $Passo) { if ($alvosPL -contains $Itens[$i].ToLowerInvariant()) { $r += ($Itens[$i..($i + $Passo - 1)] -join ',') } }
            if ($r.Count -eq 0) { return '<nenhuma regra>' } return ($r -join ' | ')
        }

        $iPri = Get-PLIndice 'DefaultPriorities'; $iAff = Get-PLIndice 'DefaultAffinitiesEx'; $iCpu = Get-PLIndice 'CPUSets'
        if ($iPri -lt 0 -or $iAff -lt 0 -or $iCpu -lt 0) {
            Write-WOErro 'prolasso.ini sem DefaultPriorities/DefaultAffinitiesEx/CPUSets — formato inesperado, nada será alterado.'
        } else {
            $pri = @(Split-PL $linhasPL[$iPri]); $aff = @(Split-PL $linhasPL[$iAff]); $cpu = @(Split-PL $linhasPL[$iCpu])
            if (($pri.Count % 2) -ne 0 -or ($aff.Count % 3) -ne 0 -or ($cpu.Count % 2) -ne 0) {
                Write-WOErro 'listas do prolasso.ini com contagem inesperada — formato não reconhecido, nada será alterado.'
            } else {
                $priNova = @(Remove-Grupos -Itens $pri -Passo 2) + $prioNovas
                $affNova = @(Remove-Grupos -Itens $aff -Passo 3)
                $cpuNova = @(Remove-Grupos -Itens $cpu -Passo 2) + $cpuSetsNovos

                Write-WOInfo ("Prioridade   antes: {0}" -f (Show-Grupos $pri 2));  Write-WOInfo ("             depois: {0}" -f (Show-Grupos $priNova 2))
                Write-WOInfo ("Afinidade RÍGIDA antes: {0}" -f (Show-Grupos $aff 3)); Write-WOInfo ("             depois: {0}  (máscara rígida é proibida pela seção 10.2)" -f (Show-Grupos $affNova 3))
                Write-WOInfo ("CPU Sets     antes: {0}" -f (Show-Grupos $cpu 2));  Write-WOInfo ("             depois: {0}" -f (Show-Grupos $cpuNova 2))

                $novoPri = 'DefaultPriorities=' + ($priNova -join ',')
                $novoAff = 'DefaultAffinitiesEx=' + ($affNova -join ',')
                $novoCpu = 'CPUSets=' + ($cpuNova -join ',')
                if (Test-SessaoPL -Pri $pri -Aff $aff -Cpu $cpu) {
                    Write-WOJa 'regras de sessão do Process Lasso'; (Get-WOContexto).Contadores.JaNoAlvo++
                } else {
                    [void](Invoke-WOAcao -Descricao 'gravar regras de sessão no prolasso.ini (backup em _baseline) e reiniciar o Process Lasso' -Acao {
                        [void](Backup-WOArquivo -Origem $plIni)
                        # Ordem: fecha a GUI (sem salvar por cima), para o núcleo, grava, sobe de novo.
                        Get-Process -Name 'ProcessLasso', 'bitsumsessionagent' -ErrorAction SilentlyContinue | Stop-Process -Force
                        Stop-Service -Name 'ProcessGovernor' -Force -ErrorAction Stop
                        Start-Sleep -Seconds 2
                        $linhasPL[$iPri] = $novoPri; $linhasPL[$iAff] = $novoAff; $linhasPL[$iCpu] = $novoCpu
                        [IO.File]::WriteAllText($plIni, ($linhasPL -join "`r`n"), [Text.Encoding]::Unicode)
                        Start-Service -Name 'ProcessGovernor' -ErrorAction Stop
                        foreach ($t in 'Process Lasso Management Console (GUI)', 'Session agent for Process Lasso') {
                            Start-ScheduledTask -TaskPath '\' -TaskName $t -ErrorAction SilentlyContinue
                        }
                    })
                    if (Test-WOApply) {
                        Start-Sleep -Seconds 3
                        $linhasPL = ([IO.File]::ReadAllText($plIni, [Text.Encoding]::Unicode)) -split "`r`n"
                        $ok = Test-SessaoPL -Pri @(Split-PL $linhasPL[(Get-PLIndice 'DefaultPriorities')]) -Aff @(Split-PL $linhasPL[(Get-PLIndice 'DefaultAffinitiesEx')]) -Cpu @(Split-PL $linhasPL[(Get-PLIndice 'CPUSets')])
                        if ($ok) { Write-WOOk 'prolasso.ini relido após reiniciar o Process Lasso: regras de sessão presentes' } else { Write-WOErro 'prolasso.ini não contém as regras após reiniciar — o Process Lasso pode ter sobrescrito. Conferir na GUI.'; (Get-WOContexto).Contadores.Erros++ }
                        $gov = Get-Service -Name 'ProcessGovernor' -ErrorAction SilentlyContinue
                        Write-WOInfo ("ProcessGovernor: {0}" -f $gov.Status)
                    }
                }
            }
        }
        $sm = $linhasPL | Where-Object { $_ -like 'SmartTrimIsEnabled=*' } | Select-Object -First 1
        if ($sm -eq 'SmartTrimIsEnabled=true') {
            Write-WOAviso 'SmartTrim do Process Lasso está LIGADO — conflita com o ISLC (dono da memória). Desligar pela GUI (12_Ferramentas.md §9). Não alterado por script: é configuração própria da ferramenta.'
        }
    }

    Write-WOEtapa 'PARTE C e D'
    Write-WOInfo 'Lançador: NoDamage.bat (rpcs3|pcsx2  A|B). Checklist manual: 11_Checklist_Manual.md'
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
