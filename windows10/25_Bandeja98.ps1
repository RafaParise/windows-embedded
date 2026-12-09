<#
MÓDULO   : 25_Bandeja98
OBJETIVO : Bandeja (área de notificação) do Windows 98 — o ícone de rede com os dois computadores de monitor de tubo
           que piscam ao enviar/receber e o alto-falante amarelo com o controle de volume clássico — usando os ícones do
           Rafael; esconde os ícones de rede e volume do Windows 11 por política oficial (pedido de 08/10/2026).
RISCO    : BAIXO — 1 processo pequeno SEM elevação (WinForms do .NET Framework 4.8 que já vem no Windows, compilado
           aqui a partir de Win97\bandeja\Bandeja98.cs), 2 políticas oficiais de usuário e 1 tarefa de logon.
REVERSÃO : RB_25_Bandeja98.ps1 (fecha o programa, apaga a tarefa, devolve as políticas e tira o programa)
IMPACTO  : Na bandeja entram os dois monitores (piscam ao navegar; X vermelho sem rede) e o alto-falante (clique: volume
           clássico com barra vertical e "Mudo"; duplo clique: mixer). Os ícones de rede e volume do Windows 11 somem da
           bandeja (no RetroBar e na barra do Windows) a partir do próximo início deles. Win+A (painel moderno) continua.
TESTE    : Os dois ícones aparecem; o da rede pisca ao abrir um site; clique no alto-falante abre o volume clássico e
           muda o volume de verdade; custo (RAM/CPU/handles) medido; nenhuma conexão de rede do Bandeja98.exe.
FONTE    : Políticas: Taskbar.admx desta máquina — HideSCANetwork e HideSCAVolume em
           HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer (o RetroBar honra essas políticas desde a
           versão 1.2.15, notas da versão). APIs do programa: System.Net.NetworkInformation e Core Audio
           (IMMDeviceEnumerator/IAudioEndpointVolume, learn.microsoft.com/windows/win32/coreaudio). Ícones: os do Rafael em
           C:\Windows\Win98Icons\ico (conn_pcs_* e loudspeaker_*, decisão B-15).
#>
[CmdletBinding()]
param([switch]$Apply)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
# APOSENTADO em 29/11/2026 (CLAUDE.md 13.2): a imitação do Windows 97 foi revogada pelo Rafael. Sem -Apply o
# script ainda mostra o que faria; com -Apply ele recusa. Para TIRAR o que restou, use o RB_ deste módulo.
if ($Apply) { Write-Host '[X] Módulo visual aposentado (CLAUDE.md 13.2, 29/11/2026): nada foi alterado. Para desfazer o que restou use o RB_.' -ForegroundColor Red; exit 3 }
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '25_Bandeja98' -Apply:$Apply -RegistroProibido @('HKLM:\', 'HKCU:\Software\Policies')
$ErrorActionPreference = 'Stop'

$fonte = Join-Path $PSScriptRoot 'Win97\bandeja\Bandeja98.cs'
$csc = Join-Path $env:SystemRoot 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$pastaProg = Join-Path $env:ProgramData 'WinOptimizador\bandeja'     # só administradores gravam (Initialize-WOPastaProtegida)
$exe = Join-Path $pastaProg 'Bandeja98.exe'
$arqHash = Join-Path $pastaProg 'Bandeja98.fonte.sha256'               # SHA-256 do código que gerou o .exe (idempotência)
$pastaIcones = Join-Path $env:SystemRoot 'Win98Icons\ico'
$icones = 'conn_pcs_off_off', 'conn_pcs_on_off', 'conn_pcs_off_on', 'conn_pcs_on_on', 'conn_pcs_no_network', 'loudspeaker_rays', 'loudspeaker_muted'
$POL = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer'
$tarefaCaminho = '\WinOptimizador\'; $tarefaNome = 'Bandeja 98'

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE o módulo.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}

try {
    Write-WOEtapa 'Pré-requisitos (compilador do Windows, código e os seus ícones do 98)'
    foreach ($f in @($csc, $fonte) + @($icones | ForEach-Object { Join-Path $pastaIcones "$_.ico" })) {
        if (-not (Test-Path -LiteralPath $f)) { throw "não encontrado: $f" }
    }
    $hFonte = (Get-FileHash -LiteralPath $fonte -Algorithm SHA256).Hash.ToLowerInvariant()
    Write-WOInfo ("código: {0} (SHA-256 {1})" -f $fonte, $hFonte)

    Write-WOEtapa 'Programa compilado na pasta protegida'
    $hAtual = if ((Test-Path -LiteralPath $exe) -and (Test-Path -LiteralPath $arqHash)) { ([IO.File]::ReadAllText($arqHash)).Trim() } else { '' }
    if ($hAtual -eq $hFonte) { Write-WOJa "$exe compilado deste código"; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        Invoke-Etapa ("compilar {0} → {1} (csc.exe do .NET Framework 4.8)" -f (Split-Path $fonte -Leaf), $exe) {
            Save-WOEstado -Chave 'bandeja|programa' -Valor ([ordered]@{ Pasta = $pastaProg; PastaExistia = [bool](Test-Path -LiteralPath $pastaProg) })
            [void](Initialize-WOPastaProtegida -Caminho (Split-Path $pastaProg -Parent))
            [void](Initialize-WOPastaProtegida -Caminho $pastaProg)
            # um .exe em uso não pode ser trocado: fecha a versão antiga (é o próprio programa do módulo)
            Get-Process Bandeja98 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction Stop
            # compila a partir de uma CÓPIA na pasta protegida (o código no projeto é gravável pelo usuário comum)
            $copia = Copy-WOVerificado -Origem $fonte -Sha256 $hFonte -Pasta $pastaProg
            try {
                $saida = & $csc /nologo /target:winexe /optimize+ /platform:anycpu "/out:$exe" /r:System.Windows.Forms.dll /r:System.Drawing.dll $copia.Arquivo 2>&1
                if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $exe)) { throw ("csc terminou com {0}: {1}" -f $LASTEXITCODE, ($saida -join ' ')) }
            } finally { Remove-WOVerificado -Copia $copia }
            [IO.File]::WriteAllText($arqHash, $hFonte)
        }
    }

    Write-WOEtapa 'Esconder os ícones de rede e volume do Windows 11 (políticas oficiais, Taskbar.admx)'
    [void](Set-WOReg -Caminho $POL -Nome 'HideSCANetwork' -Tipo DWord -Valor 1 -Motivo 'o ícone de rede do 98 (dois monitores) entra no lugar')
    [void](Set-WOReg -Caminho $POL -Nome 'HideSCAVolume' -Tipo DWord -Valor 1 -Motivo 'o alto-falante do 98 entra no lugar')

    Write-WOEtapa 'Início no logon (tarefa sem elevação, 20 s depois — depois da barra RetroBar)'
    $tk = Get-ScheduledTask -TaskPath $tarefaCaminho -TaskName $tarefaNome -ErrorAction SilentlyContinue
    if ($tk -and ($tk.Actions | Select-Object -First 1).Execute -eq $exe -and "$($tk.Principal.RunLevel)" -eq 'Limited') { Write-WOJa "tarefa $tarefaCaminho$tarefaNome"; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        Invoke-Etapa "criar tarefa $tarefaCaminho$tarefaNome (logon de $env:USERDOMAIN\$env:USERNAME, sem elevação, atraso de 20 s)" {
            Save-WOEstado -Chave "tarefa_criada|$tarefaCaminho|$tarefaNome" -Valor ([ordered]@{ Caminho = $tarefaCaminho; Nome = $tarefaNome; Existia = [bool]$tk })
            $usuario = "$env:USERDOMAIN\$env:USERNAME"
            $acao = New-ScheduledTaskAction -Execute $exe
            $gatilho = New-ScheduledTaskTrigger -AtLogOn -User $usuario; $gatilho.Delay = 'PT20S'
            $quem = New-ScheduledTaskPrincipal -UserId $usuario -LogonType Interactive -RunLevel Limited
            $conf = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew
            Register-ScheduledTask -TaskPath $tarefaCaminho -TaskName $tarefaNome -Action $acao -Trigger $gatilho -Principal $quem -Settings $conf -Force `
                -Description 'WinOptimizador módulo 25 (Fase 5): ícones de rede e volume do Windows 98 na bandeja, sem elevação.' -ErrorAction Stop | Out-Null
        }
    }

    Write-WOEtapa 'Bandeja 98 em execução nesta sessão'
    if (@(Get-Process Bandeja98 -ErrorAction SilentlyContinue).Count) { Write-WOJa 'Bandeja98 rodando'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    elseif (Test-WOApply) {
        Invoke-Etapa 'iniciar a Bandeja 98 pela tarefa (sem elevação)' {
            Start-ScheduledTask -TaskPath $tarefaCaminho -TaskName $tarefaNome -ErrorAction Stop
            $ok = $false; for ($i = 0; $i -lt 15 -and -not $ok; $i++) { Start-Sleep -Seconds 1; $ok = [bool]@(Get-Process Bandeja98 -ErrorAction SilentlyContinue).Count }
            if (-not $ok) { throw 'a Bandeja98 não subiu em 15 s' }
        }
    } else { Write-WOPlano 'iniciar a Bandeja 98 pela tarefa (sem elevação)'; (Get-WOContexto).Contadores.Planejadas++ }
    if (Test-WOApply) { Write-WOAviso 'Os ícones de rede/volume do Windows 11 saem da bandeja no próximo início do RetroBar ou do Explorer (ex.: sair e entrar).' }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
