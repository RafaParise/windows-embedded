<#
MÓDULO   : RB_33_Espaco
OBJETIVO : Par de reversão do 33_Espaco. O 33 só apaga o que é cópia ou refazível: este script NÃO devolve arquivos;
           mostra como refazer cada coisa.
RISCO    : BAIXO (não muda nada)
REVERSÃO : —
IMPACTO  : nenhum
TESTE    : —
#>
[CmdletBinding()]
param([switch]$Apply)
if ($PSVersionTable.PSVersion.Major -ge 6) { Write-Host 'ERRO: rode no Windows PowerShell 5.1.' -ForegroundColor Red; exit 2 }
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_33_Espaco' -Apply:$Apply
@(
    'Releases 2026.11.08, 11.09, 11.13.2, 11.14: GitHub Releases de RafaParise/arena-console (gh release download <tag>).',
    'Montagem dos alunos (ARENA-alunos): no arena-console, ferramentas\montar_versao_alunos.py.',
    'SDK, emulador (avd) e Java do Android: no arena-console, ferramentas\preparar_android.py (baixa em %LOCALAPPDATA%\ARENA-android).',
    'Navegadores de teste: testes\navegadores_de_teste.py baixa de novo em %LOCALAPPDATA%\ARENA-testes\navegadores.',
    'APKs antigos: GitHub Releases (os -teste não eram publicados).',
    'Chave de assinatura: continua em %LOCALAPPDATA%\ARENA-android\assinatura; cópia em D:\_cofre_ARENA\assinatura.',
    'WindowsApps.tmp: era cópia; os apps continuam em C:\Program Files\WindowsApps (nada a refazer).'
) | ForEach-Object { Write-WOInfo $_ }
exit (Complete-WinOpt)
