<#
MÓDULO   : RB_01_Appx
OBJETIVO : Reverter 01_Appx — reinstala o que foi removido (a partir do PackageFullName/local gravado)
           e tira do usuário o que o módulo registrou.
RISCO    : BAIXO
REVERSÃO : rodar 01_Appx.ps1 -Apply de novo
IMPACTO  : - Pacote removido do usuário: re-registrado a partir de InstallLocation, se os arquivos ainda
             existirem no disco (existem enquanto o pacote estiver provisionado ou instalado para outra conta).
             Se não existirem, o script avisa e mostra como reinstalar pela Store (não há fonte offline).
           - Provisão removida: não volta offline (o pacote-fonte some); o script orienta a reinstalação.
           - Store/StorePurchaseApp registrados pelo módulo: removidos de novo do usuário (estado original).
TESTE    : Get-AppxPackage mostra os pacotes como antes do 01_Appx (_baseline\appx_usuario.csv).
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_01_Appx' -Apply:$Apply
try {
    $errosAntes = (Get-WOContexto).Contadores.Erros
    $estado = Read-WOEstado -Modulo '01_Appx'
    $itens = Restore-WOEstadoCompleto -Modulo '01_Appx'
    foreach ($i in $itens) {
        $v = ConvertTo-WOHashtable $i.Valor
        if ($i.Chave -like 'appx_reg|*') {
            Write-WOEtapa "Desfazer registro de $($v.Nome)"
            $p = Get-AppxPackage -Name $v.Nome -ErrorAction SilentlyContinue
            if ($p) {
                [void](Invoke-WOAcao -Descricao "remover do usuário (não estava registrado antes): $($p.PackageFullName)" -Acao { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop })
            } else { Write-WOJa "$($v.Nome) já não está registrado para o usuário (original)" }
        } elseif ($i.Chave -like 'appx_user|*') {
            Write-WOEtapa "Reinstalar $($v.Nome) para o usuário"
            if (Get-AppxPackage -Name $v.Nome -ErrorAction SilentlyContinue) { Write-WOJa "$($v.Nome) já instalado"; continue }
            $man = Join-Path $v.InstallLocation 'AppxManifest.xml'
            if ($v.InstallLocation -and (Test-Path -LiteralPath $man)) {
                [void](Invoke-WOAcao -Descricao "re-registrar $($v.PackageFullName) a partir de $man" -Acao { Add-AppxPackage -DisableDevelopmentMode -Register $man -ErrorAction Stop })
            } else {
                Write-WOErro "arquivos de $($v.PackageFullName) não existem mais no disco — reinstale pela Microsoft Store (pesquise '$($v.Nome)')."
                (Get-WOContexto).Contadores.Erros++
            }
        } elseif ($i.Chave -like 'appx_prov|*') {
            Write-WOAviso "provisão de $($v.PackageName) não volta offline: reinstale o app pela Store se um NOVO usuário precisar dele."
        } else { Write-WOAviso "item não reconhecido no estado: $($i.Chave)" }
    }
    if ((Test-WOApply) -and $null -ne $estado -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) { Move-WOEstadoRevertido -Modulo '01_Appx' }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
