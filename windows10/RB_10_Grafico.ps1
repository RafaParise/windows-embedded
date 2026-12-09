<#
MÓDULO   : RB_10_Grafico
OBJETIVO : Reverter 10_Grafico ITEM A ITEM (ou tudo), com os valores lidos antes da alteração.
RISCO    : MÉDIO (-VBS religa o hipervisor via bcdedit hypervisorlaunchtype — única exceção autorizada)
REVERSÃO : rodar 10_Grafico.ps1 com o mesmo switch e -Apply
IMPACTO  : Cada item volta exatamente ao valor original gravado em _baseline\estado\10_Grafico.json.
           Sem switch = reverte todos os itens que o módulo chegou a tocar.
TESTE    : Reiniciar e repetir a medição do item revertido.
USO      : .\RB_10_Grafico.ps1 -HAGS -Apply      (só o HAGS)
           .\RB_10_Grafico.ps1 -Apply            (todos)
#>
[CmdletBinding()]
param([switch]$Apply, [switch]$MPO, [switch]$HAGS, [switch]$GameDVR, [switch]$VBS, [switch]$NTFS, [switch]$JanelaOtimizada)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_10_Grafico' -Apply:$Apply

# Quais chaves do estado pertencem a cada item (mesma tabela do 10_Grafico.ps1)
$mapa = [ordered]@{
    MPO             = @('reg|HKLM:\SOFTWARE\Microsoft\Windows\Dwm|OverlayTestMode')
    HAGS            = @('reg|HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers|HwSchMode')
    GameDVR         = @('reg|HKCU:\System\GameConfigStore|GameDVR_Enabled',
                        'reg|HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR|AppCaptureEnabled',
                        'reg|HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR|HistoricalCaptureEnabled',
                        'reg|HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR|AllowGameDVR')
    VBS             = @('reg|HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard|EnableVirtualizationBasedSecurity',
                        'reg|HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity|Enabled',
                        'reg|HKLM:\SYSTEM\CurrentControlSet\Control\Lsa|LsaCfgFlags',
                        'bcd|hypervisorlaunchtype')
    NTFS            = @('ntfs|disablelastaccess')
    JanelaOtimizada = @('reg|HKCU:\Software\Microsoft\DirectX\UserGpuPreferences|DirectXUserGlobalSettings')
}

try {
    $estado = Read-WOEstado -Modulo '10_Grafico'
    if ($null -eq $estado -or $estado.Count -eq 0) {
        Write-WOAviso 'Nenhum estado gravado pelo 10_Grafico — nada a reverter.'
    } else {
        $pedidos = @($mapa.Keys | Where-Object { (Get-Variable -Name $_ -ValueOnly).IsPresent })
        if ($pedidos.Count -eq 0) { $pedidos = @($mapa.Keys) }
        foreach ($item in $pedidos) {
            Write-WOEtapa "Revertendo item: $item"
            foreach ($ch in $mapa[$item]) {
                if (-not $estado.Contains($ch)) { Write-WOInfo "sem registro original para $ch (o item não foi aplicado)"; continue }
                $v = ConvertTo-WOHashtable $estado[$ch]
                if ($ch -like 'reg|*') { Restore-WOReg -Registro $v }
                elseif ($ch -eq 'bcd|hypervisorlaunchtype') {
                    $agora = Get-WOBcdValor -Nome 'hypervisorlaunchtype'
                    if ($agora -eq $v.Valor) { Write-WOJa "hypervisorlaunchtype = $agora (original)" }
                    elseif ([string]::IsNullOrEmpty($v.Valor)) { [void](Invoke-WOBcdedit -Argumentos @('/deletevalue', 'hypervisorlaunchtype') -Descricao 'bcdedit /deletevalue hypervisorlaunchtype (não existia antes)') }
                    else { [void](Invoke-WOBcdedit -Argumentos @('/set', 'hypervisorlaunchtype', $v.Valor) -Descricao "bcdedit /set hypervisorlaunchtype $($v.Valor) (original)") }
                }
                elseif ($ch -eq 'ntfs|disablelastaccess') {
                    $o = (& "$env:SystemRoot\System32\fsutil.exe" behavior query disablelastaccess 2>&1) | Out-String
                    $agora = $null; if ($o -match '=\s*(\d)') { $agora = [int]$Matches[1] }
                    if ($agora -eq [int]$v.Valor) { Write-WOJa "disablelastaccess = $agora (original)" }
                    else {
                        $orig = [string]$v.Valor
                        [void](Invoke-WOAcao -Descricao "fsutil behavior set disablelastaccess $orig (original)" -Acao {
                            [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\fsutil.exe" -Argumentos @('behavior', 'set', 'disablelastaccess', $orig))
                        })
                    }
                }
            }
        }
        Write-WOAviso 'Reinicie para o item revertido valer.'
    }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
