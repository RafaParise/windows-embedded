<#
MÓDULO   : 07_Integridade
OBJETIVO : Verificar e reparar a imagem do Windows com fonte OFFLINE (a fonte online está desligada pelo módulo 05).
RISCO    : BAIXO (repara a partir de fonte oficial; não muda configuração)
REVERSÃO : não se aplica — este módulo repara, não altera configuração (por isso não há RB_07).
IMPACTO  : Ordem OBRIGATÓRIA e não negociável:
             1. DISM /Online /Cleanup-Image /ScanHealth
             2. DISM /Online /Cleanup-Image /RestoreHealth /Source:WIM:<ISO>\sources\install.wim:<índice> /LimitAccess
             3. sfc /scannow
             4. chkdsk C: /scan   (só varredura online — sem /f, sem agendar reinício)
           POR QUE ESSA ORDEM: o SFC conserta arquivos de sistema copiando-os da STORE de componentes (WinSxS).
           Se a store estiver corrompida, o SFC falha ou "conserta" com arquivo ruim. Então primeiro o DISM
           diagnostica e conserta a store (usando a ISO como fonte, porque o Windows Update está sob controle
           manual), depois o SFC usa a store sã, e por último o chkdsk confere o sistema de arquivos.
           -Iso é OBRIGATÓRIO para reparar. Sem ele o script para com mensagem clara.
           -SomenteVerificar: modo só-leitura (ScanHealth + sfc /verifyonly + chkdsk /scan), não exige ISO.
TESTE    : nenhum portão. Rodar mensalmente e depois de qualquer módulo que dê problema.
USO      : .\07_Integridade.ps1 -Iso 'D:\ISOs\Win11_25H2_x64.iso' -Apply
           .\07_Integridade.ps1 -SomenteVerificar -Apply
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [string]$Iso = '',
    [switch]$SomenteVerificar
)

# Seção 12.4 — só Windows PowerShell 5.1 (cmdlets de DISM nativos)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '07_Integridade' -Apply:$Apply

$DISM = "$env:SystemRoot\System32\Dism.exe"
$resumo = [ordered]@{}
$montadaAqui = $null

function Invoke-Etapa {
    param([string]$Nome, [string]$Arquivo, [string[]]$Argumentos, [switch]$Unicode)
    if (-not (Test-WOApply)) { Write-WOPlano "$Nome :: $Arquivo $($Argumentos -join ' ')"; $resumo[$Nome] = 'planejado'; return 0 }
    Write-WOInfo "executando: $Arquivo $($Argumentos -join ' ')"
    $enc = [Console]::OutputEncoding
    if ($Unicode) { [Console]::OutputEncoding = [Text.Encoding]::Unicode }   # o sfc escreve UTF-16
    try { $saida = & $Arquivo @Argumentos 2>&1; $codigo = $LASTEXITCODE } finally { [Console]::OutputEncoding = $enc }
    # a saída completa vai para o transcript em _logs\ (sem as barras de progresso)
    $texto = ($saida | ForEach-Object { "$_" }) -join "`n"
    $saida | ForEach-Object { "$_" } | Where-Object { $_.Trim() -and $_ -notmatch '^\s*\[=*\s*\d' -and $_ -notmatch '^\s*Verifica\S+ \d+% conclu' } | ForEach-Object { Write-WOInfo $_ }
    # O código de saída NÃO basta (o sfc sai com 0 mesmo achando violação): lê o texto, em pt-BR e inglês.
    $veredito = "código $codigo"
    if ($texto -match 'encontrou viola\S+ de integridade|found integrity violations|encontrou arquivos corrompidos|found corrupt files') { $veredito = 'VIOLAÇÕES DE INTEGRIDADE encontradas' }
    elseif ($texto -match 'n\S+o encontrou nenhuma viola|did not find any integrity violations') { $veredito = 'sem violações' }
    elseif ($texto -match 'Nenhuma corrup\S+ de reposit|No component store corruption') { $veredito = 'store sem corrupção' }
    elseif ($texto -match 'reposit\S+ de componentes \S+ repar|component store is repairable') { $veredito = 'STORE REPARÁVEL (corrompida)' }
    elseif ($texto -match 'n\S+o encontrou problemas|N\S+o h\S+ problemas no sistema de arquivos|Nenhuma a\S+o necess\S+ria|found no problems|No further action is required') { $veredito = 'sistema de arquivos sem problemas' }
    $resumo[$Nome] = "$veredito (código $codigo)"
    $script:ultimoTexto = $texto
    return $codigo
}

# Lista os arquivos que o SFC apontou, lendo o CBS.log a partir do início da etapa
function Get-ArquivosSfc {
    param([datetime]$Desde)
    $cbs = Join-Path $env:windir 'Logs\CBS\CBS.log'
    if (-not (Test-Path -LiteralPath $cbs)) { return @() }
    $marca = $Desde.ToString('yyyy-MM-dd HH:mm')
    Get-Content -LiteralPath $cbs -Tail 200000 | Where-Object {
        $_ -match '^(\d{4}-\d{2}-\d{2} \d{2}:\d{2})' -and $Matches[1] -ge $marca -and $_ -match '\[SR\] (Repairing file|Cannot repair member file|Could not reproject corrupted file)'
    } | ForEach-Object { ($_ -replace '^.*\[SR\]\s*', '').Trim() } | Select-Object -Unique
}

try {
    if (-not $SomenteVerificar -and -not $Iso) {
        Write-WOAdiado -Oque 'Reparo offline da imagem (DISM RestoreHealth com /Source da ISO + sfc /scannow)' `
            -PorQue 'Não há ISO do Windows 11 25H2 (build 26200) na máquina — a única ISO (C:\WRB\iso\Win10_22H2...) é de outra versão e não serve de fonte. O ScanHealth do baseline não encontrou corrupção, então o reparo não é necessário agora.' `
            -ComoManual 'Baixe a ISO oficial do Windows 11 25H2 (mesma edição Enterprise) e rode: .\07_Integridade.ps1 -Iso "<caminho>.iso" -Apply. Verificação sem ISO a qualquer momento: .\07_Integridade.ps1 -SomenteVerificar -Apply.'
        throw ('-Iso é obrigatório para reparar. A fonte online está desligada pela política do módulo 05 ' +
               '(NoAutoUpdate/TargetReleaseVersion e DisableWindowsUpdateAccess). Informe a ISO do MESMO Windows ' +
               'instalado (Windows 11 25H2, build 26200). Para só verificar sem ISO: -SomenteVerificar.')
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa '1) DISM ScanHealth — a store de componentes está íntegra?'
    $c1 = Invoke-Etapa -Nome 'DISM ScanHealth' -Arquivo $DISM -Argumentos @('/Online', '/Cleanup-Image', '/ScanHealth', '/NoRestart')

    if ($SomenteVerificar) {
        Write-WOEtapa '3) sfc /verifyonly — só verifica (não repara)'
        $inicioSfc = Get-Date
        [void](Invoke-Etapa -Nome 'SFC verifyonly' -Arquivo "$env:SystemRoot\System32\sfc.exe" -Argumentos @('/verifyonly') -Unicode)
        if ($resumo['SFC verifyonly'] -like 'VIOLA*') {
            $arqs = @(Get-ArquivosSfc -Desde $inicioSfc.AddMinutes(-1))
            foreach ($a in $arqs) { Write-WOAviso "SFC: $a" }
            $storeOk = "$($resumo['DISM ScanHealth'])" -like 'store sem corrup*'
            Write-WOAdiado -Oque ("Reparar {0} arquivo(s) de sistema apontado(s) pelo SFC: {1}" -f $arqs.Count, (($arqs | ForEach-Object { ($_ -replace '^(Repairing file|Cannot repair member file)\s*', '') -replace ' from store$', '' }) -join '; ')) `
                -PorQue ("Modo somente-verificação: reparar altera arquivos em C:\Windows\System32 e o fluxo do 07 exige a ordem completa (DISM com ISO → SFC). A store de componentes {0}." -f $(if ($storeOk) { 'está ÍNTEGRA (DISM ScanHealth), então o SFC consegue reparar sozinho a partir dela' } else { 'NÃO foi confirmada íntegra — reparar primeiro com DISM + ISO' })) `
                -ComoManual 'Se a store está íntegra: PowerShell elevado → sfc /scannow → reiniciar → .\07_Integridade.ps1 -SomenteVerificar -Apply. Se o MESMO arquivo voltar a aparecer a cada verificação, é o tipo de falso positivo recorrente de servicing já visto no 24H2 (ex.: WebView2) — não afeta jogos/gravação. Fluxo completo com ISO: .\07_Integridade.ps1 -Iso "<arquivo>.iso" -Apply.'
        }
    } else {
        # --------------------------------------------------------------------
        Write-WOEtapa '2) DISM RestoreHealth com a ISO como fonte (/LimitAccess = não consulta o Windows Update)'
        if (-not (Test-Path -LiteralPath $Iso)) { throw "ISO não encontrada: $Iso" }
        $raizIso = $Iso
        if ($Iso -match '\.iso$') {
            $img = Get-DiskImage -ImagePath $Iso
            if (-not $img.Attached) { if (Test-WOApply) { $img = Mount-DiskImage -ImagePath $Iso -PassThru; $montadaAqui = $Iso } }
            $letra = ($img | Get-Volume -ErrorAction SilentlyContinue).DriveLetter
            if ($letra) { $raizIso = "$($letra):\" } elseif (Test-WOApply) { throw 'não consegui obter a letra da ISO montada' }
        }
        $wim = Join-Path $raizIso 'sources\install.wim'; $tipo = 'WIM'
        if (-not (Test-Path -LiteralPath $wim)) { $wim = Join-Path $raizIso 'sources\install.esd'; $tipo = 'ESD' }
        $indice = 1
        if (Test-Path -LiteralPath $wim) {
            # Índice certo = edição instalada (Enterprise). Fallback = 1, como no prompt original.
            $edicao = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID
            $imgs = Get-WindowsImage -ImagePath $wim
            $alvo = $imgs | Where-Object { $_.ImageName -match "\b$edicao\b" -and $_.ImageName -notmatch '\bN\b' } | Select-Object -First 1
            if ($alvo) { $indice = $alvo.ImageIndex }
            $info = Get-WindowsImage -ImagePath $wim -Index $indice
            $buildAtual = [Environment]::OSVersion.Version.Build
            Write-WOInfo ("fonte: {0} índice {1} = {2} (versão {3}) | Windows instalado: build {4}" -f $wim, $indice, $info.ImageName, $info.Version, $buildAtual)
            if ("$($info.Version)" -notmatch "\.$buildAtual\.") { Write-WOAviso 'A build da ISO é diferente da instalada: o reparo pode falhar ou não achar os componentes.' }
        } elseif (Test-WOApply) { throw "nem install.wim nem install.esd em $raizIso\sources" }
        $c2 = Invoke-Etapa -Nome 'DISM RestoreHealth' -Arquivo $DISM -Argumentos @('/Online', '/Cleanup-Image', '/RestoreHealth', "/Source:$($tipo):$($wim):$indice", '/NoRestart', '/LimitAccess')

        # --------------------------------------------------------------------
        Write-WOEtapa '3) sfc /scannow — repara arquivos de sistema a partir da store já sã'
        [void](Invoke-Etapa -Nome 'SFC scannow' -Arquivo "$env:SystemRoot\System32\sfc.exe" -Argumentos @('/scannow') -Unicode)
    }

    # ------------------------------------------------------------------------
    Write-WOEtapa '4) chkdsk C: /scan — varredura online, sem /f, sem reinício'
    [void](Invoke-Etapa -Nome 'chkdsk C: /scan' -Arquivo "$env:SystemRoot\System32\chkdsk.exe" -Argumentos @('C:', '/scan'))
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    if ($montadaAqui) { try { Dismount-DiskImage -ImagePath $montadaAqui | Out-Null; Write-WOInfo 'ISO desmontada' } catch { } }
    if ($resumo.Count -gt 0) {
        Write-WOEtapa 'Resumo'
        foreach ($k in $resumo.Keys) { Write-WOInfo ("{0,-22} {1}" -f $k, $resumo[$k]) }
        Write-WOInfo 'Detalhes: transcript em _logs\ e %windir%\Logs\CBS\CBS.log / %windir%\Logs\DISM\dism.log'
    }
    $codigo = Complete-WinOpt
}
exit $codigo
