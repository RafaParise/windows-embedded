<#
MÓDULO   : RB_28_Kodak_Restaurador
OBJETIVO : Tirar do instalador H: (W10ASUS) a opção "Restaurar a copia deste PC" e a pasta \restaurar.
RISCO    : BAIXO (o W10ASUS volta a ser só o instalador do notebook)
REVERSÃO : 28_Kodak_Restaurador.ps1 -Apply
IMPACTO  : o menu de boot do H: volta a ter só "Windows Setup".
TESTE    : bcdedit /store H:\EFI\Microsoft\Boot\BCD /enum osloader sem a entrada "Restaurar".
USO      : .\RB_28_Kodak_Restaurador.ps1 [-Apply]
#>
[CmdletBinding()]
param([switch]$Apply)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_28_Kodak_Restaurador' -Apply $Apply.IsPresent
$DESCRICAO = 'Restaurar a copia deste PC'
try {
    $v = @(Get-Volume | Where-Object { $_.FileSystemLabel -eq 'W10ASUS' -and $_.DriveLetter })
    if ($v.Count -ne 1) { throw "não achei UM volume W10ASUS com letra" }
    $H = "$($v[0].DriveLetter):"
    foreach ($bcd in @("$H\EFI\Microsoft\Boot\BCD", "$H\boot\BCD")) {
        if (-not (Test-Path -LiteralPath $bcd)) { continue }
        $txt = & bcdedit.exe /store $bcd /enum osloader /v | Out-String
        foreach ($bloco in ($txt -split "(\r?\n){2,}")) {
            if ($bloco -match [regex]::Escape($DESCRICAO) -and $bloco -match '\{[0-9a-fA-F-]{36}\}') {
                $id = $Matches[0]
                Invoke-WOAcao -Descricao "tirar a entrada $id de $bcd" -Acao { $null = & bcdedit.exe /store $bcd /delete $id; if ($LASTEXITCODE -ne 0) { throw "bcdedit /delete saiu com $LASTEXITCODE" } } | Out-Null
            }
        }
    }
    $pasta = Join-Path $H 'restaurar'
    if (Test-Path -LiteralPath $pasta) {
        Invoke-WOAcao -Descricao "apagar $pasta" -Acao { Remove-Item -LiteralPath $pasta -Recurse -Force } | Out-Null
    } else { Write-WOJa "$pasta não existe" }
} catch {
    Write-WOErro $_.Exception.Message
    (Get-WOContexto).Contadores.Erros++
}
exit (Complete-WinOpt)
