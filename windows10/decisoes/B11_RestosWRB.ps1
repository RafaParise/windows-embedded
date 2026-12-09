<#
MÓDULO   : B11_RestosWRB (decisão Classe B-11, aprovada pelo Rafael em 05/10/2026: "Faça todas as opções citadas acima: B-09, B-11, B-14, B-18")
OBJETIVO : Liberar o SSD do sistema: desmontar a imagem WIM esquecida em C:\WRB\mount_ro e MOVER C:\WRB (restos da
           montagem de ISO da sessão anterior) para o SSD USB, conferindo cada arquivo por SHA-256.
RISCO    : MÉDIO — mover = copiar e depois apagar a origem. A origem só é apagada depois que a cópia confere (tamanho e
           SHA-256 de cada arquivo) e o cache do disco de destino foi gravado; e só os arquivos do manifesto são
           apagados. Qualquer etapa que falhar INTERROMPE o script. O ponto de restauração NÃO protege estes arquivos (a
           Restauração do Sistema não devolve dados de pasta): a proteção é a cópia conferida. Escolha "mover" e não
           "apagar": a regra 2 da auditoria proíbe apagar ISOs e drivers do fabricante, e a pasta tem os dois.
REVERSÃO : decisoes\RB_B11_RestosWRB.ps1 (traz tudo de volta para C:\WRB e remonta a imagem só leitura, como estava)
IMPACTO  : C:\WRB deixa de existir no C: (~19,2 GB de dados reais; a pasta mount_ro era a visão virtual da imagem
           montada). Tudo fica em <Destino> (padrão E:\_arquivo_WRB) com o manifesto _manifesto_B11.json. Nenhum programa
           usa essa pasta (inventário da Fase 0). Efeito colateral conhecido: quando o espaço liberado for reutilizado, a
           Restauração do Sistema guarda os blocos antigos (até ~19 GB da cota de 23,8 GB) e pode apagar antes do normal
           os pontos mais antigos — o backup de imagem do Rafael continua sendo a proteção principal.
TESTE    : C:\WRB ausente; dism /Get-MountedWimInfo sem imagem; <Destino>\_manifesto_B11.json confere; C: com mais espaço.
RETOMADA : se for interrompido no meio, rodar de novo com o MESMO -Destino retoma (arquivo-marca _B11_em_andamento.json);
           ou rodar o RB_ para voltar (ele também trata a ida interrompida).
USO      : powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\decisoes\B11_RestosWRB.ps1 [-Apply] [-Origem C:\WRB] [-Destino E:\_arquivo_WRB]
#>
[CmdletBinding()]
param(
    [switch]$Apply,
    [string]$Origem = 'C:\WRB',
    [string]$Destino = 'E:\_arquivo_WRB',
    [string]$PontoRestauracao = 'AUDITORIA-L02'
)
if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
$Raiz = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $Raiz '_lib\WinOpt.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'B11_Comum.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'B11_RestosWRB' -Apply:$Apply
$ErrorActionPreference = 'Stop'

function Invoke-Etapa {
    # Invoke-WOAcao engole o erro e devolve $false: aqui qualquer etapa que falhe INTERROMPE tudo,
    # para nunca tirar a origem sem uma cópia conferida.
    param([string]$Descricao, [scriptblock]$Acao)
    if (-not (Invoke-WOAcao -Descricao $Descricao -Acao $Acao)) { throw ("etapa falhou, nada mais foi feito depois dela: {0}" -f $Descricao) }
}

$Origem = $Origem.TrimEnd('\'); $Destino = $Destino.TrimEnd('\')
$marca = Join-Path $Destino '_B11_em_andamento.json'
$manDestino = Join-Path $Destino '_manifesto_B11.json'
try {
    Write-WOEtapa ("B-11: {0} → {1}" -f $Origem, $Destino)
    $fazer = $true
    if (-not (Test-Path -LiteralPath $Origem)) {
        $fazer = $false
        if (Test-Path -LiteralPath $manDestino) { Write-WOJa ("{0} já foi movida para {1}" -f $Origem, $Destino); (Get-WOContexto).Contadores.JaNoAlvo++ }
        else { Write-WOAviso ("{0} não existe e {1} não tem manifesto — nada a fazer" -f $Origem, $manDestino) }
    }
    if ($fazer) {
        # Estado anterior com OUTRO destino: o RB procuraria no destino antigo (achado B5) — não seguir
        $estado = Read-WOEstado -Modulo 'B11_RestosWRB'
        if ($estado) {
            foreach ($k in @($estado.Keys)) {
                $e = $estado[$k]
                if ($e.Origem -ieq $Origem -and ($e.Destino.TrimEnd('\') -ine $Destino)) { throw ("já existe estado do B11 com o destino {0}: use o mesmo -Destino ou rode o RB_ antes" -f $e.Destino) }
            }
        }
        $montagens = @(Get-B11Montagens | Where-Object { $_.MountDir -and (Test-B11Dentro -Caminho $_.MountDir -Base $Origem) })
        foreach ($mt in $montagens) {
            Write-WOInfo ("imagem montada: {0} (índice {1}, leitura/gravação={2}, estado={3}) em {4}" -f $mt.ImageFile, $mt.Index, $mt.ReadWrite, $mt.Status, $mt.MountDir)
            # /Discard numa montagem de leitura/gravação perderia alterações (achado B7)
            if ($mt.ReadWrite -ne 'No') { throw ("a montagem em {0} é de leitura/gravação: resolver à mão (/Commit ou /Discard)" -f $mt.MountDir) }
        }
        $excluir = @($montagens | ForEach-Object { $_.MountDir })
        $reparse = @(Get-B11PontosDeReparse -Base $Origem -Excluir $excluir)
        if ($reparse.Count) { throw ("há junções/links em {0} (ex.: {1}) — não movo pasta com ponto de reparse" -f $Origem, $reparse[0].FullName) }
        $arquivos = @(Get-B11ArquivosReais -Base $Origem -Excluir $excluir)
        $bytes = [int64](($arquivos | Measure-Object Length -Sum).Sum)
        Write-WOInfo ("dados reais a mover: {0} arquivos, {1:N2} GB (pastas de montagem fora da conta)" -f $arquivos.Count, ($bytes / 1GB))

        $unidade = Get-PSDrive -Name ($Destino.Substring(0, 1)) -ErrorAction SilentlyContinue
        if (-not $unidade) { throw ("a unidade de destino {0} não está conectada" -f $Destino.Substring(0, 2)) }
        $retomar = $false; $jaNoDestino = [int64]0
        if ((Test-Path -LiteralPath $Destino) -and @(Get-ChildItem -LiteralPath $Destino -Force).Count) {
            if (-not (Test-Path -LiteralPath $marca)) { throw ("o destino {0} já existe e não tem a marca do B11 — não misturo arquivos" -f $Destino) }
            $m = [IO.File]::ReadAllText($marca) | ConvertFrom-Json
            if ($m.Origem -ine $Origem) { throw ("o destino {0} está em uso por outra origem ({1})" -f $Destino, $m.Origem) }
            $retomar = $true
            $jaNoDestino = [int64]((Get-ChildItem -LiteralPath $Destino -Recurse -File -Force | Measure-Object Length -Sum).Sum)
            Write-WOAviso ("retomando uma ida interrompida: {0:N2} GB já estão em {1}" -f ($jaNoDestino / 1GB), $Destino)
        }
        if (($unidade.Free + $jaNoDestino) -lt ($bytes + 2GB)) { throw ("espaço insuficiente em {0}: livre {1:N1} GB, precisa {2:N1} GB + 2 GB de folga" -f $Destino.Substring(0, 2), ($unidade.Free / 1GB), ($bytes / 1GB)) }
        $livreAntes = (Get-PSDrive -Name ($Origem.Substring(0, 1))).Free

        Save-WOEstado -Chave ("pasta_movida|{0}" -f $Origem) -Valor ([ordered]@{ Origem = $Origem; Destino = $Destino; Bytes = $bytes; Arquivos = $arquivos.Count; Montagens = $montagens })
        Invoke-Etapa ("ponto de restauração '{0}' (regra 8, verificado)" -f $PontoRestauracao) { New-WOPontoRestauracao -Descricao $PontoRestauracao }
        $script:manifesto = $null
        Invoke-Etapa 'manifesto da origem (tamanho e SHA-256 de cada arquivo)' { $script:manifesto = Get-B11Manifesto -Base $Origem -Excluir $excluir }
        Invoke-Etapa ("marcar a ida em andamento em {0}" -f $Destino) {
            New-Item -ItemType Directory -Force -Path $Destino | Out-Null
            $json = ConvertTo-Json -InputObject ([ordered]@{ Origem = $Origem; Destino = $Destino; inicio = (Get-Date).ToString('s') }) -Compress
            [IO.File]::WriteAllText($marca, $json, (New-Object Text.UTF8Encoding($false))) }
        foreach ($mt in $montagens) {
            $dir = $mt.MountDir
            Invoke-Etapa ("desmontar a imagem de {0} sem gravar nada nela (/Discard; montagem só leitura)" -f $dir) {
                $r = & dism.exe /Unmount-Image ("/MountDir:{0}" -f $dir) /Discard 2>&1
                if ($LASTEXITCODE -ne 0) { throw ("DISM /Unmount-Image falhou ({0}): {1}" -f $LASTEXITCODE, ($r -join ' ')) }
                if (@(Get-B11Montagens | Where-Object { $_.MountDir -ieq $dir }).Count) { throw 'a imagem continua montada' } }
        }
        $logRobo = Join-Path (Get-WOContexto).DirLogs ('B11_robocopy_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
        Invoke-Etapa ("copiar {0} → {1} (robocopy sem buffer e sem seguir junções; log {2})" -f $Origem, $Destino, (Split-Path $logRobo -Leaf)) {
            & robocopy.exe $Origem $Destino /E /COPY:DAT /DCOPY:DAT /J /XJ /R:2 /W:2 /NP /NFL /NDL ("/LOG:{0}" -f $logRobo) | Out-Null
            if ($LASTEXITCODE -ge 8) { throw ("robocopy falhou (código {0}): ver {1}" -f $LASTEXITCODE, $logRobo) } }
        Invoke-Etapa ("gravar o cache do disco de destino ({0})" -f $Destino.Substring(0, 2)) { Write-B11Cache -Caminho $Destino }
        Invoke-Etapa 'conferir a cópia arquivo por arquivo (tamanho e SHA-256) e gravar o manifesto no destino' {
            $dif = Compare-B11Manifesto -A $script:manifesto -B (Get-B11Manifesto -Base $Destino)
            if ($dif) { throw ("a cópia NÃO confere ({0}) — a origem foi mantida" -f $dif) }
            $json = ConvertTo-Json -InputObject @($script:manifesto) -Depth 3
            [IO.File]::WriteAllText($manDestino, $json, (New-Object Text.UTF8Encoding($true)))
            [IO.File]::WriteAllText((Join-Path $Raiz '_auditoria\trabalho\B11_manifesto.json'), $json, (New-Object Text.UTF8Encoding($true))) }
        Invoke-Etapa ("gravar o cache do disco de destino de novo, com o manifesto ({0})" -f $Destino.Substring(0, 2)) { Write-B11Cache -Caminho $Destino }
        Invoke-Etapa ("conferir que nenhuma imagem continua montada dentro de {0}" -f $Origem) {
            if (@(Get-B11Montagens | Where-Object { $_.MountDir -and (Test-B11Dentro -Caminho $_.MountDir -Base $Origem) }).Count) { throw 'ainda há imagem montada dentro da origem' } }
        Invoke-Etapa ("tirar {0} do C: — só os arquivos do manifesto e as pastas que ficarem vazias" -f $Origem) {
            Remove-B11PorManifesto -Base $Origem -Manifesto $script:manifesto
            if (Test-Path -LiteralPath $Origem) { throw ("{0} ainda existe" -f $Origem) } }
        Invoke-Etapa 'tirar a marca de ida em andamento' { Remove-Item -LiteralPath $marca -Force -ErrorAction Stop }
        if (Test-WOApply) {
            $ganho = ((Get-PSDrive -Name ($Origem.Substring(0, 1))).Free - $livreAntes) / 1GB
            Write-WOOk ("espaço liberado no {0} (medido): {1:N2} GB" -f $Origem.Substring(0, 2), $ganho)
        }
    }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
