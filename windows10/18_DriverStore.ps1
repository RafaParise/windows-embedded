<#
MÓDULO   : 18_DriverStore
OBJETIVO : Tirar do repositório de drivers os pacotes da NVIDIA que nenhum dispositivo usa (a GPU é a Vega 7
           integrada; não existe placa NVIDIA), guardando antes uma cópia exportada e conferida por SHA-256.
RISCO    : BAIXO — o pnputil recusa apagar pacote em uso (sem /force); a cópia é conferida antes de apagar;
           qualquer etapa que falhar interrompe o módulo. Três catálogos (oem6/7/8, 2015) são assinados em SHA-1:
           provar a ida e a volta PRIMEIRO com um pacote pequeno (-Somente oem8.inf) antes de tirar o resto.
           Regra 8: não há .reg para voltar (o banco de drivers não se restaura por importação de Registro); a volta
           é a cópia exportada (RB_18) + o ponto "AUDITORIA-L04". A cópia em <Backup> precisa sobreviver: não
           formatar o SSD USB sem antes copiá-la (B-18/B-19).
REVERSÃO : RB_18_DriverStore.ps1 (devolve cada pacote ao repositório a partir da cópia)
IMPACTO  : ~327 MB a mais no C: (o pacote de vídeo de 2015 tem 320 MB). Nada para de funcionar: nenhum
           dispositivo, presente ou antigo, usa esses pacotes. Se um dia entrar uma placa NVIDIA, o driver certo
           vem da NVIDIA ou do Windows Update (estes são de 2015/2016, para placas antigas).
TESTE    : pnputil /enum-drivers sem pacotes da NVIDIA; a cópia em <Backup>\<data>\ tem os arquivos de cada pacote.
           Prova de reversão (auditoria, regra 7): -Somente oem8.inf → RB_18 → volta conferida pelo SHA-256 do INF
           e pela pasta do repositório → depois os outros → RB_18 → os 4 voltam (as mesmas 4 pastas
           "<inf>_amd64_<hash>") → aplicar de novo. O número oemNN muda ao reimportar: não serve de identidade.
PROVA    : Conferida a cada execução: nenhuma instância de driver em HKLM\SYSTEM\CurrentControlSet\Control\Class
           aponta para os pacotes (isso inclui dispositivos desconectados).
NOTA     : O pacote da Samsung (oem14.inf, sm733nw.inf) NÃO entra: é o do monitor SyncMaster 733NW, que está em
           uso (a Fase 0 o tinha classificado como sobra por engano; corrigido em 05/10/2026).
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    # A cópia vai para o SSD USB (onde já está o arquivo da B-11), para o espaço sair de fato do C:
    [string]$Backup = 'E:\_arquivo_WinOptimizador\drivers',
    [string]$RotuloBackup = 'KODAK SSD X120 PRO 1TB',
    # Limita a um pacote (ex.: oem8.inf) — para provar ida e volta com um pacote pequeno antes do resto
    [string]$Somente = ''
)

# Seção 12.4 — só Windows PowerShell 5.1
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '18_DriverStore' -Apply:$Apply
$ErrorActionPreference = 'Stop'

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE o módulo,
    # para nunca apagar um pacote sem a cópia conferida.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}
function Get-ArquivosPacote {
    # Arquivos do pacote no repositório, sem o .pnf (INF pré-compilado que o próprio Windows gera e que o
    # pnputil não exporta — testado em 05/10 com o oem20.inf: 4 de 4 arquivos iguais por SHA-256)
    param([string]$Pasta)
    return @(Get-ChildItem -LiteralPath $Pasta -Recurse -File -Force -ErrorAction Stop | Where-Object { $_.Extension -ne '.pnf' })
}

try {
    if (-not [Environment]::Is64BitProcess) { throw 'rode no PowerShell 5.1 de 64 bits (o de 32 bits enxerga outro system32)' }
    Write-WOEtapa 'Pacotes da NVIDIA no repositório e quem os usa'
    $drv = @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object { $_.ProviderName -match 'NVIDIA' })
    # Cada instância de driver (de dispositivo presente OU desconectado) guarda o INF que usa em InfPath
    $emUso = @{}
    foreach ($classe in @(Get-ChildItem -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Class' -ErrorAction Stop)) {
        foreach ($inst in @(Get-ChildItem -LiteralPath $classe.PSPath -ErrorAction SilentlyContinue)) {
            $inf = $inst.GetValue('InfPath')
            if ($inf) { $emUso[([string]$inf).ToLowerInvariant()] = $true }
        }
    }
    Write-WOInfo ("INFs diferentes usados por algum dispositivo (presente ou não): {0}" -f $emUso.Count)
    if ($emUso.Count -lt 20) { throw 'leitura das instâncias de driver suspeita (poucos INFs) — nada foi feito' }

    $alvos = @()
    foreach ($d in $drv) {
        $pasta = Split-Path $d.OriginalFileName -Parent
        $arqs = Get-ArquivosPacote -Pasta $pasta
        $bytes = [int64](($arqs | Measure-Object Length -Sum).Sum)
        $original = Split-Path $d.OriginalFileName -Leaf
        $info = "{0} ({1}, {2}, versão {3}, {4:dd/MM/yyyy}, {5:N1} MB)" -f $d.Driver, $original, $d.ClassName, $d.Version, $d.Date, ($bytes / 1MB)
        if ($emUso.ContainsKey($d.Driver.ToLowerInvariant())) { Write-WOAviso ("EM USO, fica: {0}" -f $info); continue }
        if ($Somente -and $d.Driver -ine $Somente) { Write-WOInfo ("fora desta execução (-Somente {0}): {1}" -f $Somente, $info); continue }
        Write-WOInfo ("sem dispositivo: {0}" -f $info)
        # Identidade do pacote (revisão RB18-1/R18-1): o oemNN é renumerado ao reimportar e dois pacotes podem ter o
        # mesmo INF+versão (nvstusb.inf 6.14.13.4050 de 2015 e de 2016); valem a pasta do repositório e o SHA-256 do INF
        $hashInf = (Get-FileHash -LiteralPath $d.OriginalFileName -Algorithm SHA256 -ErrorAction Stop).Hash
        if (-not $hashInf) { throw ("não consegui calcular o SHA-256 de {0}" -f $d.OriginalFileName) }
        $alvos += [pscustomobject]@{ Inf = $d.Driver; Original = $original; Provedor = $d.ProviderName; Classe = $d.ClassName
                                     Versao = $d.Version; Data = $d.Date.ToString('yyyy-MM-dd'); Pasta = $pasta; Bytes = $bytes; Arquivos = $arqs.Count
                                     Repositorio = (Split-Path $pasta -Leaf); HashInf = $hashInf }
    }

    if (-not $alvos.Count -and $Somente) { throw ("-Somente {0}: esse pacote não existe, não é da NVIDIA ou está em uso — nada foi feito" -f $Somente) }
    if (-not $alvos.Count) { Write-WOJa 'nenhum pacote da NVIDIA sem uso no repositório'; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        $total = [int64](($alvos | Measure-Object Bytes -Sum).Sum)
        Write-WOEtapa ("Cópia de segurança em {0} ({1:N1} MB)" -f $Backup, ($total / 1MB))
        $letra = $Backup.Substring(0, 1)
        $vol = Get-Volume -DriveLetter $letra -ErrorAction SilentlyContinue
        $problemaCopia = ''
        if (-not $vol) { $problemaCopia = ("a unidade {0}: da cópia não está conectada" -f $letra) }
        elseif ($RotuloBackup -and $vol.FileSystemLabel -ne $RotuloBackup) { $problemaCopia = ("a unidade {0}: é '{1}', não '{2}'" -f $letra, $vol.FileSystemLabel, $RotuloBackup) }
        elseif ($vol.SizeRemaining -lt ($total + 1GB)) { $problemaCopia = ("pouco espaço em {0}: ({1:N1} GB livres)" -f $letra, ($vol.SizeRemaining / 1GB)) }
        if ($problemaCopia) {
            # Revisão R18-2: em DryRun só avisa (a regressão roda todos os módulos em DryRun com o E: talvez fora)
            if (Test-WOApply) { throw ("{0} — nada foi feito" -f $problemaCopia) }
            Write-WOAviso ("{0}: no -Apply o módulo pararia aqui" -f $problemaCopia)
        }
        $dirLote = Join-Path $Backup (Get-Date -Format 'yyyyMMdd_HHmmss')

        # Estado ORIGINAL (write-once), com chave pela PASTA DO REPOSITÓRIO (única; o oemNN é reaproveitado).
        # Se uma execução anterior parou no meio, vale a pasta de cópia já gravada.
        foreach ($a in $alvos) {
            $pastaCopia = Join-Path $dirLote ("{0}_{1}" -f [IO.Path]::GetFileNameWithoutExtension($a.Inf), [IO.Path]::GetFileNameWithoutExtension($a.Original))
            Save-WOEstado -Chave ("drv|{0}" -f $a.Repositorio) -Valor ([ordered]@{ Inf = $a.Inf; Original = $a.Original; Provedor = $a.Provedor; Classe = $a.Classe
                                                                                  Versao = $a.Versao; Data = $a.Data; Bytes = $a.Bytes; Arquivos = $a.Arquivos
                                                                                  Repositorio = $a.Repositorio; HashInf = $a.HashInf; Backup = $pastaCopia })
            $gravado = Get-WOEstadoItem -Chave ("drv|{0}" -f $a.Repositorio)
            if ($gravado) { $pastaCopia = $gravado.Backup }
            $a | Add-Member -NotePropertyName Copia -NotePropertyValue $pastaCopia
        }
        # Regra 8 da auditoria: lote L04 — ponto de restauração VERIFICADO antes de mudar
        Invoke-Etapa "ponto de restauração 'AUDITORIA-L04' (regra 8, verificado)" { New-WOPontoRestauracao -Descricao 'AUDITORIA-L04' }

        foreach ($a in $alvos) {
            Write-WOEtapa ("{0} ({1})" -f $a.Inf, $a.Original)
            Invoke-Etapa ("exportar o pacote para {0}" -f $a.Copia) {
                New-Item -ItemType Directory -Force -Path $a.Copia | Out-Null   # o pnputil exige a pasta já criada
                $r = & pnputil.exe /export-driver $a.Inf $a.Copia 2>&1
                if ($LASTEXITCODE -ne 0) { throw ("pnputil /export-driver terminou com {0}: {1}" -f $LASTEXITCODE, ($r -join ' ')) }
            }
            Invoke-Etapa 'conferir a cópia arquivo por arquivo (SHA-256) e gravar o cache do disco da cópia' {
                foreach ($f in (Get-ArquivosPacote -Pasta $a.Pasta)) {
                    $rel = $f.FullName.Substring($a.Pasta.Length + 1)
                    $c = Join-Path $a.Copia $rel
                    if (-not (Test-Path -LiteralPath $c)) { throw ("falta na cópia: {0}" -f $rel) }
                    $h1 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
                    $h2 = (Get-FileHash -LiteralPath $c -Algorithm SHA256 -ErrorAction Stop).Hash
                    if (-not $h1 -or $h1 -ne $h2) { throw ("diferente na cópia: {0}" -f $rel) }
                }
                Write-VolumeCache -DriveLetter $letra -ErrorAction Stop
            }
            Invoke-Etapa 'tirar o pacote do repositório (sem /force: o pnputil recusa se algum dispositivo usar)' {
                $r = & pnputil.exe /delete-driver $a.Inf 2>&1
                if ($LASTEXITCODE -ne 0) { throw ("pnputil /delete-driver terminou com {0}: {1}" -f $LASTEXITCODE, ($r -join ' ')) }
                if (@(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object { (Split-Path (Split-Path $_.OriginalFileName -Parent) -Leaf) -ieq $a.Repositorio }).Count) { throw 'o pacote continua no repositório' }
            }
        }
        if (Test-WOApply) { Write-WOOk ("espaço liberado no C: (tamanho dos pacotes): {0:N1} MB" -f ($total / 1MB)) }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
