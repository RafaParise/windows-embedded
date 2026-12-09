<#
MÓDULO   : RB_09_Disco
OBJETIVO : Reverter o que é reversível no 09_Disco: cota da Restauração do Sistema, indexação dos volumes,
           agendamento do "Otimizar Unidades" e — se o 09 os mudou — Reserved Storage e hibernação.
RISCO    : BAIXO
REVERSÃO : rodar 09_Disco.ps1 -Apply de novo
IMPACTO  : Volta cada item ao valor ORIGINAL gravado em _baseline\estado\09_Disco.json.
           NÃO VOLTA (irreversível por natureza): cache de download do Windows Update apagado e cache do
           Delivery Optimization apagado (o Windows baixa de novo se precisar). Capabilities e recursos
           opcionais não foram removidos pelo 09, então não há o que reverter neles.
           ATENÇÃO: voltar o agendamento ao original o deixa DESABILITADO — o que viola a seção 11.2 (o TRIM
           agendado do NVMe para). Só reverta isso se tiver um motivo.
TESTE    : vssadmin list shadowstorage; Propriedades dos discos (indexação); Otimizar Unidades.
#>
[CmdletBinding()]
param([switch]$Apply)

if ($PSVersionTable.PSVersion.Major -ge 6) {
    Write-Host "ERRO: rode no Windows PowerShell 5.1 (powershell.exe), não no PowerShell $($PSVersionTable.PSVersion)." -ForegroundColor Red
    exit 2
}
Import-Module (Join-Path $PSScriptRoot '_lib\WinOpt.psm1') -Force -DisableNameChecking
Initialize-WinOpt -Modulo 'RB_09_Disco' -Apply:$Apply
try {
    $errosAntes = (Get-WOContexto).Contadores.Erros
    $estado = Read-WOEstado -Modulo '09_Disco'
    $itens = Restore-WOEstadoCompleto -Modulo '09_Disco'
    foreach ($i in $itens) {
        $v = ConvertTo-WOHashtable $i.Valor
        switch -Wildcard ($i.Chave) {
            'vss|*' {
                Write-WOEtapa 'Cota da Restauração do Sistema (C:)'
                $mb = [math]::Floor([int64]$v.MaxSpaceBytes / 1MB)
                [void](Invoke-WOAcao -Descricao "vssadmin resize shadowstorage /For=C: /On=C: /MaxSize=${mb}MB (original)" -Acao {
                    [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\vssadmin.exe" -Argumentos @('resize', 'shadowstorage', '/For=C:', '/On=C:', "/MaxSize=${mb}MB"))
                })
            }
            'idx|*' {
                Write-WOEtapa "Indexação do volume $($v.Letra)"
                $vol = Get-CimInstance Win32_Volume -Filter "DriveLetter='$($v.Letra)'"
                if (-not $vol) { Write-WOAviso "volume $($v.Letra) não encontrado (desconectado?)"; continue }
                if ([bool]$vol.IndexingEnabled -eq [bool]$v.IndexingEnabled) { Write-WOJa "$($v.Letra) IndexingEnabled = $($v.IndexingEnabled) (original)"; continue }
                [void](Invoke-WOAcao -Descricao "$($v.Letra): IndexingEnabled -> $($v.IndexingEnabled) (original)" -Acao {
                    Set-CimInstance -InputObject $vol -Property @{ IndexingEnabled = [bool]$v.IndexingEnabled } -ErrorAction Stop
                })
            }
            'defrag|*' {
                Write-WOEtapa 'Agendamento do "Otimizar Unidades" (ScheduledDefrag)'
                Write-WOAviso 'Voltar ao original deixa a tarefa DESABILITADA (viola a seção 11.2: sem TRIM agendado no NVMe).'
                [void](Invoke-WOAcao -Descricao "ScheduledDefrag: argumentos '$($v.Arguments)', habilitada=$($v.Habilitada) (original)" -Acao {
                    $acao = New-ScheduledTaskAction -Execute $v.Execute -Argument $v.Arguments
                    Set-ScheduledTask -TaskPath '\Microsoft\Windows\Defrag\' -TaskName 'ScheduledDefrag' -Action $acao -ErrorAction Stop | Out-Null
                    if ($v.Habilitada) { Enable-ScheduledTask -TaskPath '\Microsoft\Windows\Defrag\' -TaskName 'ScheduledDefrag' -ErrorAction Stop | Out-Null }
                    else { Disable-ScheduledTask -TaskPath '\Microsoft\Windows\Defrag\' -TaskName 'ScheduledDefrag' -ErrorAction Stop | Out-Null }
                })
            }
            'rs|*' {
                Write-WOEtapa 'Reserved Storage'
                if ("$($v.Estado)" -eq 'Enabled') {
                    [void](Invoke-WOAcao -Descricao 'Set-WindowsReservedStorageState -State Enabled (original)' -Acao { Set-WindowsReservedStorageState -State Enabled -ErrorAction Stop | Out-Null })
                } else { Write-WOJa "Reserved Storage original = $($v.Estado)" }
            }
            'hib|*' {
                Write-WOEtapa 'Hibernação'
                if ("$($v.HibernateEnabled)" -eq '1') {
                    [void](Invoke-WOAcao -Descricao 'powercfg -h on (original)' -Acao { [void](Invoke-WONativo -Arquivo "$env:SystemRoot\System32\powercfg.exe" -Argumentos @('-h', 'on')) })
                } else { Write-WOJa "hibernação original = $($v.HibernateEnabled)" }
            }
            default { Write-WOAviso "item não reconhecido no estado: $($i.Chave)" }
        }
    }
    if ((Test-WOApply) -and $null -ne $estado -and (Get-WOContexto).Contadores.Erros -eq $errosAntes) { Move-WOEstadoRevertido -Modulo '09_Disco' }
} finally {
    $codigo = Complete-WinOpt
}
exit $codigo
