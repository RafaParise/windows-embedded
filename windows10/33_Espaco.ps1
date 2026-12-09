<#
MÓDULO   : 33_Espaco
OBJETIVO : Liberar espaço no C: antes da cópia do Kodak (pedido do Rafael, 29/11/2026: "se as cópias do ARENA e outros
           não forem mais úteis pode excluir; pegue apenas o que precisa"): só sai o que foi PROVADO cópia ou
           refazível — releases iguais às do GitHub, montagens antigas ("pode apagar" nos docs do ARENA), navegadores de
           teste (o teste baixa de novo), SDK/emulador/Java do Android (o preparar_android.py baixa de novo), APKs
           antigos e de teste (as versões publicadas estão no GitHub Releases) e a cópia WindowsApps.tmp de 30/10.
RISCO    : MÉDIO — apagar não tem volta. Travas: a CHAVE DE ASSINATURA do APK (sem ela nenhum celular de aluno atualiza
           o ARENA) é copiada para um cofre protegido no D: e conferida por SHA-256 ANTES; cada release só sai se os
           tamanhos baterem com o GitHub; nada que seja junção/link é seguido; WindowsApps.tmp só sai se todo pacote
           instalado dela existir na pasta verdadeira.
REVERSÃO : RB_33_Espaco.ps1 (não devolve arquivos: diz como refazer cada um)
IMPACTO  : Próximo build do APK baixa de novo o SDK (~6,5 GB) e o Java; o teste de navegadores baixa os navegadores;
           APKs antigos ficam só no GitHub Releases. Ficam no lugar: a chave, o RetroArch do Android já compilado, o
           APK 2026.11.14, os caches de LINUX da montagem (servem ao ARENA no Linux) e o perfil do navegador do ARENA.
TESTE    : C: com ~38 GB a mais; D:\_cofre_ARENA\assinatura com arena.jks; ferramentas\instalar_no_celular.py ainda
           acha o APK 2026.11.14.
#>
[CmdletBinding()]
param([switch]$Apply)
if ($PSVersionTable.PSVersion.Major -ge 6) { Write-Host 'ERRO: rode no Windows PowerShell 5.1.' -ForegroundColor Red; exit 2 }
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo '33_Espaco' -Apply:$Apply -RegistroProibido @('HKLM:\', 'HKCU:\')
$ErrorActionPreference = 'Stop'

$L = $env:LOCALAPPDATA
$AND = Join-Path $L 'ARENA-android'
$CHAVE = Join-Path $AND 'assinatura'
$COFRE = 'D:\_cofre_ARENA'
# Tamanhos dos arquivos no GitHub Releases (gh release view, conferido 29/11/2026 03:55)
$github = @{
    'ARENA-release-2026.11.14'    = @{ 'ARENA-2026.11.14-PC-atualizacao.zip' = 111094541; 'ARENA-2026.11.14-PC-windows-linux-chromebook.zip' = 1119858478; 'ARENA-2026.11.14-android-celular-arm64.apk' = 256690480; 'ARENA-2026.11.14-android-chromebook-intel-amd-x86_64.apk' = 245745473 }
    'ARENA-montagem-2026.11.13.2' = @{ 'ARENA-2026.11.13.2-PC-atualizacao.zip' = 111092063; 'ARENA-2026.11.13.2-PC-windows-linux-chromebook.zip' = 1119856000; 'ARENA-2026.11.13.2-android-celular-arm64.apk' = 256690480; 'ARENA-2026.11.13.2-android-chromebook-intel-amd-x86_64.apk' = 245745473 }
    'ARENA-montagem\release-2026.11.08' = @{ 'ARENA-2026.11.08-atualizacao.zip' = 110786272; 'ARENA-2026.11.08.zip' = 1119516212 }
    'ARENA-montagem\release-2026.11.09' = @{ 'ARENA-2026.11.09-PC-atualizacao.zip' = 110787715; 'ARENA-2026.11.09-PC-windows-linux-chromebook.zip' = 1119517743; 'ARENA-2026.11.09-android-celular-arm64.apk' = 256381787; 'ARENA-2026.11.09-android-chromebook-intel-amd-x86_64.apk' = 245436780 }
}
$APK_FICA = @('ARENA-2026.11.14-arm64-v8a.apk', 'ARENA-2026.11.14-arm64-v8a.apk.idsig', 'ARENA-2026.11.14-x86_64.apk', 'ARENA-2026.11.14-x86_64.apk.idsig')

function Get-Sha256 { param([string]$Arquivo)
    $h = [Security.Cryptography.SHA256]::Create(); $s = [IO.File]::OpenRead($Arquivo)
    try { return ([BitConverter]::ToString($h.ComputeHash($s)) -replace '-', '') } finally { $s.Dispose(); $h.Dispose() }
}
function Get-GB { param([string]$P) if (-not (Test-Path -LiteralPath $P)) { return 0 }; return [math]::Round(((Get-ChildItem -LiteralPath $P -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum) / 1GB, 2) }
# rd /s /q apaga a junção/link sem entrar nela (documentado); recusa se o próprio alvo (ou acima) for junção
function Remove-Arvore { param([string]$P, [string]$Motivo)
    if (-not (Test-Path -LiteralPath $P)) { Write-WOJa "$P ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; return }
    if (Test-WOTemReparse -Caminho $P) { Write-WOErro "$P passa por junção/link: não apago"; (Get-WOContexto).Contadores.Erros++; return }
    $gb = Get-GB $P
    [void](Invoke-WOAcao -Descricao ("APAGAR {0} ({1} GB) | {2}" -f $P, $gb, $Motivo) -Acao {
        if ((Get-Item -LiteralPath $P -Force).PSIsContainer) {
            $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            try { $null = & cmd.exe /d /c rd /s /q "$P" 2>&1 } finally { $ErrorActionPreference = $eap }
            if (Test-Path -LiteralPath $P) { throw "sobrou parte de $P (arquivo em uso?)" }
        } else { Remove-Item -LiteralPath $P -Force }
    })
}
function Test-IgualGitHub { param([string]$Rel)
    $pasta = Join-Path $L $Rel; $esperado = $github[$Rel]
    foreach ($nome in $esperado.Keys) {
        $f = Join-Path $pasta $nome
        if (-not (Test-Path -LiteralPath $f)) { continue }   # já não está aqui: nada a comparar
        if ((Get-Item -LiteralPath $f).Length -ne $esperado[$nome]) { return "tamanho de $nome difere do GitHub" }
    }
    $extras = @(Get-ChildItem -LiteralPath $pasta -File -Force | Where-Object { $_.Name -notin $esperado.Keys -and $_.Name -ne 'SHA256.txt' })
    if ($extras.Count) { return ("arquivos que não estão no GitHub: {0}" -f (($extras | ForEach-Object Name) -join ', ')) }
    return $null
}

try {
    $livreAntes = (Get-Volume -DriveLetter C).SizeRemaining
    Write-WOInfo ("C: livre antes: {0:N1} GB" -f ($livreAntes / 1GB))

    Write-WOEtapa '1) Chave de assinatura do APK: cópia conferida num cofre protegido (D:) ANTES de tudo'
    if (-not (Test-Path -LiteralPath (Join-Path $CHAVE 'arena.jks'))) { throw "a chave $CHAVE\arena.jks não está no lugar: PARO tudo (nada apagado)" }
    $destChave = Join-Path $COFRE 'assinatura'
    $faltam = @(Get-ChildItem -LiteralPath $CHAVE -File | Where-Object { -not (Test-Path -LiteralPath (Join-Path $destChave $_.Name)) -or (Get-Sha256 $_.FullName) -ne (Get-Sha256 (Join-Path $destChave $_.Name)) })
    if (-not $faltam.Count -and (Test-WOPastaProtegida -Caminho $COFRE)) { Write-WOJa "chave já no cofre $destChave (SHA-256 iguais)"; (Get-WOContexto).Contadores.JaNoAlvo++ }
    else {
        [void](Invoke-WOAcao -Descricao "copiar a chave de assinatura (arena.jks, segredo, LEIA) para $destChave, pasta só de administradores" -Acao {
            [void](Initialize-WOPastaProtegida -Caminho $COFRE -PodeCorrigir)
            New-Item -ItemType Directory -Path $destChave -Force | Out-Null
            foreach ($f in Get-ChildItem -LiteralPath $CHAVE -File) {
                Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $destChave $f.Name) -Force
                if ((Get-Sha256 $f.FullName) -ne (Get-Sha256 (Join-Path $destChave $f.Name))) { throw "cópia de $($f.Name) diferente" }
            }
            Set-Content -LiteralPath (Join-Path $COFRE 'LEIA.txt') -Encoding UTF8 -Value @(
                'Cópia da chave que assina o APK do ARENA (29/11/2026). Original: %LOCALAPPDATA%\ARENA-android\assinatura.',
                'Sem ela o Android não instala atualização por cima: o aluno teria de desinstalar e perderia jogos e saves.',
                'Guarde também fora deste PC (pen drive seu). NUNCA no GitHub: segredo.txt é a senha da chave.')
        })
    }
    if ((Test-WOApply) -and @(Get-ChildItem -LiteralPath $destChave -File -ErrorAction SilentlyContinue).Count -lt @(Get-ChildItem -LiteralPath $CHAVE -File).Count) { throw 'a chave não está completa no cofre: PARO (nada apagado)' }

    Write-WOEtapa '2) Releases e montagens já publicadas no GitHub'
    foreach ($rel in $github.Keys) {
        $p = Join-Path $L $rel
        if (-not (Test-Path -LiteralPath $p)) { Write-WOJa "$p ausente"; (Get-WOContexto).Contadores.JaNoAlvo++; continue }
        $dif = Test-IgualGitHub $rel
        if ($dif) { Write-WOAdiado -Oque "apagar $p" -PorQue $dif -ComoManual 'conferir à mão o que difere; se for só cópia, apagar'; continue }
        Remove-Arvore -P $p -Motivo 'mesmos arquivos (nome e tamanho) do GitHub Releases; a montagem ARENA-alunos se refaz com ferramentas\montar_versao_alunos.py'
    }
    foreach ($sub in 'android', 'android-nucleos', 'java') { Remove-Arvore -P (Join-Path $L "ARENA-montagem\$sub") -Motivo 'cache de montagem (Android/Java), o montar_versao_alunos baixa de novo; os caches de LINUX ficam' }

    Write-WOEtapa '3) Navegadores e dados de teste (testes\navegadores_de_teste.py baixa de novo)'
    Remove-Arvore -P (Join-Path $L 'ARENA-testes') -Motivo '8 navegadores de teste + dados do teste web'

    Write-WOEtapa '4) Ambiente de build do Android (o preparar_android.py baixa de novo; a chave e o RetroArch compilado ficam)'
    foreach ($sub in 'sdk', 'avd', 'jdk', 'cache') { Remove-Arvore -P (Join-Path $AND $sub) -Motivo "ARENA-android\$sub refazível" }
    $apk = Join-Path $AND 'apk'
    if (Test-Path -LiteralPath $apk) {
        foreach ($f in @(Get-ChildItem -LiteralPath $apk -File -Force | Where-Object { $_.Name -notin $APK_FICA })) {
            Remove-Arvore -P $f.FullName -Motivo 'APK antigo ou de teste (as versões publicadas estão no GitHub Releases)'
        }
        foreach ($d in @(Get-ChildItem -LiteralPath $apk -Directory -Force)) { Write-WOInfo ("mantida: {0} ({1} GB)" -f $d.FullName, (Get-GB $d.FullName)) }
    }

    Write-WOEtapa '5) WindowsApps.tmp (cópia da pasta de apps da Store, 30/10/2026)'
    $tmp = 'C:\Program Files\WindowsApps.tmp'
    if (Test-Path -LiteralPath $tmp) {
        $instalados = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | ForEach-Object { $_.PackageFullName })
        $semCopiaReal = @(Get-ChildItem -LiteralPath $tmp -Directory -Force | Where-Object { $instalados -contains $_.Name -and -not (Test-Path -LiteralPath (Join-Path 'C:\Program Files\WindowsApps' $_.Name)) })
        if ($semCopiaReal.Count) { Write-WOAdiado -Oque "apagar $tmp" -PorQue ("pacotes instalados que só existem nela: {0}" -f (($semCopiaReal | ForEach-Object Name) -join ', ')) -ComoManual 'não apagar' }
        else { Remove-Arvore -P $tmp -Motivo 'todo pacote instalado dela existe em C:\Program Files\WindowsApps; os 3 que só existem nela não estão instalados' }
    } else { Write-WOJa "$tmp ausente"; (Get-WOContexto).Contadores.JaNoAlvo++ }

    $livreDepois = (Get-Volume -DriveLetter C).SizeRemaining
    Write-WOInfo ("C: livre depois: {0:N1} GB (ganho {1:N1} GB)" -f ($livreDepois / 1GB), (($livreDepois - $livreAntes) / 1GB))
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
