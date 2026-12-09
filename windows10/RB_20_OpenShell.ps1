<#
MÓDULO   : RB_20_OpenShell
OBJETIVO : Reverter 20_OpenShell — fechar o menu clássico, desinstalar o Open-Shell (só se foi este módulo que
           instalou) e apagar as configurações que ele criou em HKCU\Software\OpenShell.
RISCO    : BAIXO — a desinstalação é a do próprio MSI (msiexec /x); o Explorer volta ao menu do Windows 11.
REVERSÃO : rodar 20_OpenShell.ps1 -Apply de novo
IMPACTO  : A tecla Windows volta a abrir o menu Iniciar do Windows 11.
TESTE    : Open-Shell ausente em Aplicativos instalados; HKCU\Software\OpenShell ausente; tasklist /m StartMenuDLL.dll vazio.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_20_OpenShell' -Apply:$Apply
$ErrorActionPreference = 'Stop'

$startMenu = Join-Path $env:ProgramFiles 'Open-Shell\StartMenu.exe'
$chaveCfg = 'HKCU\Software\OpenShell'

# O reg.exe escreve até a mensagem de SUCESSO do "import" na saída de ERRO; com $ErrorActionPreference='Stop' e
# "2>&1", o PowerShell 5.1 transforma esse sucesso em exceção (visto na prova do L09 em 08/10/2026: "A operação foi
# concluída com êxito" contado como erro). Vale o CÓDIGO DE SAÍDA, não o texto.
function Invoke-RegExe {
    param([Parameter(Mandatory)][string[]]$Argumentos)
    $p = Start-Process -FilePath 'reg.exe' -ArgumentList $Argumentos -Wait -PassThru -WindowStyle Hidden
    if ($p.ExitCode -ne 0) { throw ("reg {0} terminou com código {1}" -f $Argumentos[0], $p.ExitCode) }
}

try {
    Write-WOEtapa 'Revertendo o 20_OpenShell'
    $estado = Read-WOEstado -Modulo '20_OpenShell'
    if (-not $estado -or -not $estado.Contains('openshell|instalacao')) { Write-WOAviso 'Nenhum estado gravado por 20_OpenShell — nada a reverter.' }
    else {
        $orig = $estado['openshell|instalacao']
        if ($orig.Instalado) { Write-WOAviso 'o Open-Shell já estava instalado antes do módulo: não desinstalo (só as configurações seriam do módulo)' }
        $inst = $null
        foreach ($r in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*') {
            $e = @(Get-ItemProperty $r -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'Open-Shell*' }); if ($e.Count) { $inst = $e[0]; break }
        }
        if (-not $orig.Instalado -and $inst) {
            [void](Invoke-WOAcao -Descricao "ponto de restauração 'AUDITORIA-RB-L09' (regra 8, verificado)" -Acao { New-WOPontoRestauracao -Descricao 'AUDITORIA-RB-L09' })
            if (Test-Path -LiteralPath $startMenu) {
                [void](Invoke-WOAcao -Descricao 'fechar o menu (StartMenu.exe -exit)' -Acao { Start-Process -FilePath $startMenu -ArgumentList '-exit' -Wait -WindowStyle Hidden; Start-Sleep -Seconds 2 })
            }
            $guid = $inst.PSChildName
            if ($guid -notmatch '^\{[0-9A-Fa-f-]{36}\}$') { throw ("não achei o código do produto MSI do Open-Shell (entrada: {0})" -f $guid) }
            $logMsi = Join-Path (Get-WOContexto).DirLogs ('RB_20_OpenShell_msi_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
            [void](Invoke-WOAcao -Descricao ("desinstalar o Open-Shell (msiexec /x {0} /qn); log {1}" -f $guid, (Split-Path $logMsi -Leaf)) -Acao {
                $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList '/x', $guid, '/qn', '/norestart', ('/l*v "{0}"' -f $logMsi) -Wait -PassThru
                if ($p.ExitCode -notin 0, 3010, 1605) { throw ("msiexec terminou com {0} (ver {1})" -f $p.ExitCode, $logMsi) }
            })
        } elseif (-not $inst) { Write-WOJa 'Open-Shell já desinstalado'; (Get-WOContexto).Contadores.JaNoAlvo++ }
        # O 20 guarda o MSI numa pasta protegida como fonte de reparo (achado S1 de 08/10/2026). Ele só sai depois que o
        # Open-Shell não está mais instalado (nunca tirar a fonte de reparo de um programa instalado).
        if ($estado.Contains('openshell|msi')) {
            $vm = ConvertTo-WOHashtable $estado['openshell|msi']
            $aindaInst = $false
            foreach ($r2 in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*') {
                if (@(Get-ItemProperty $r2 -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'Open-Shell*' }).Count) { $aindaInst = $true }
            }
            $msiG = Join-Path $vm.Pasta 'OpenShellSetup64_4_4_198.msi'
            if ((Test-WOApply) -and $aindaInst) { Write-WOAviso "o Open-Shell continua instalado: o MSI de reparo em $($vm.Pasta) fica" }
            elseif (Test-Path -LiteralPath $msiG) {
                [void](Invoke-WOAcao -Descricao "apagar o MSI guardado como fonte de reparo ($msiG)" -Acao {
                    if (Test-WOTemReparse -Caminho $msiG) { throw "$msiG passa por junção/link: nada apagado" }
                    Remove-Item -LiteralPath $msiG -Force -ErrorAction Stop
                })
            } else { Write-WOJa 'MSI de reparo já ausente'; (Get-WOContexto).Contadores.JaNoAlvo++ }
            if (-not $vm.PastaExistia -and (Test-Path -LiteralPath $vm.Pasta) -and -not (Test-Path -LiteralPath $msiG)) {
                if (-not @(Get-ChildItem -LiteralPath $vm.Pasta -Force).Count) {
                    [void](Invoke-WOAcao -Descricao "tirar a pasta $($vm.Pasta) (criada pelo módulo, vazia)" -Acao { Remove-Item -LiteralPath $vm.Pasta -Force -ErrorAction Stop })
                } else { Write-WOAviso "a pasta $($vm.Pasta) tem outros arquivos — mantida" }
            }
        }
        if (-not $orig.ConfigExistia) {
            if (Test-Path -LiteralPath 'HKCU:\Software\OpenShell') {
                [void](Invoke-WOAcao -Descricao "apagar $chaveCfg (criada pelo módulo; não existia antes)" -Acao {
                    Invoke-RegExe -Argumentos 'delete', $chaveCfg, '/f'
                })
            } else { Write-WOJa "$chaveCfg já ausente"; (Get-WOContexto).Contadores.JaNoAlvo++ }
        } elseif ($estado.Contains('openshell|reg_antes')) {
            # A chave já existia (sobra de instalação antiga): devolver exatamente o ramo exportado antes do módulo
            $infoReg = ConvertTo-WOHashtable $estado['openshell|reg_antes']
            $regAntes = $infoReg.Arquivo
            if (-not (Test-Path -LiteralPath $regAntes)) { throw "cópia da configuração anterior não encontrada: $regAntes" }
            [void](Invoke-WOAcao -Descricao ("devolver {0} ao estado anterior (apagar e reimportar {1})" -f $chaveCfg, (Split-Path $regAntes -Leaf)) -Acao {
                # Revisão de segurança automática (08/10/2026, privilege-escalation, ALTA): este processo é ELEVADO e o
                # .reg fica numa pasta gravável pelo usuário comum — um processo comum poderia acrescentar chaves de HKLM
                # e o "reg import" elevado as gravaria. Por isso: (1) copia para a pasta só de administradores; (2) na
                # CÓPIA, confere o SHA-256 anotado na exportação (quando existe) e que TODAS as chaves são de
                # HKCU\Software\OpenShell — o que o próprio usuário já pode gravar, então nada sobe de privilégio;
                # (3) só então importa a cópia, que ninguém mais troca.
                $copia = Copy-WOVerificado -Origem $regAntes -Sha256 ([string]$infoReg.Sha256)
                try {
                    $cab = @(Select-String -LiteralPath $copia.Arquivo -Pattern '^\s*\[(-?)(.+)\]\s*$' | ForEach-Object { $_.Matches[0].Groups[2].Value })
                    if (-not $cab.Count) { throw 'o .reg não tem nenhuma chave: recusado' }
                    # Linha começando com "[" fora do formato estrito de cabeçalho: não sei como o reg import a trataria → recusa
                    $tortas = @(Select-String -LiteralPath $copia.Arquivo -Pattern '^\s*\[' | Where-Object { $_.Line -notmatch '^\s*\[(-?)(.+)\]\s*$' })
                    if ($tortas.Count) { throw ("o .reg tem linha de chave fora do formato (linha {0}): recusado, nada importado" -f $tortas[0].LineNumber) }
                    $fora = @($cab | Where-Object { $_ -notmatch '^HKEY_CURRENT_USER\\Software\\OpenShell(\\.*)?$' })
                    if ($fora.Count) { throw ("o .reg tem chave fora de HKCU\Software\OpenShell ({0}): recusado, nada importado" -f $fora[0]) }
                    if (Test-Path -LiteralPath 'HKCU:\Software\OpenShell') { Invoke-RegExe -Argumentos 'delete', $chaveCfg, '/f' }
                    Invoke-RegExe -Argumentos 'import', ('"{0}"' -f $copia.Arquivo)   # caminho com espaços: aspas explícitas
                } finally { Remove-WOVerificado -Copia $copia }
                if (-not (Test-Path -LiteralPath 'HKCU:\Software\OpenShell')) { throw 'a chave não voltou' }
            })
        }
        if ((Test-WOApply) -and (Get-WOContexto).Contadores.Erros -eq 0) { Move-WOEstadoRevertido -Modulo '20_OpenShell' }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
