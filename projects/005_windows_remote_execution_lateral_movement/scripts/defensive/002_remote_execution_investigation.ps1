# Project 005 - Windows Remote Execution Investigation
# Author: Blue Team Portfolio
# Purpose: Investigate remote WMI execution using Windows telemetry.

# Source IP of the Kali Linux machine
# IP de origen de la maquina Kali Linux.
$SourceIP = '192.168.56.126'

# Collect events from the last 24 hours.
# Recopilar eventos de las ultimas 24 horas.
$StartTime = (Get-Date).AddHours(-24)


# Collect successful logons and process creation events.
# Recopilar eventos de inicio de sesion y creacion de procesos.
$SecurityEvents = Get-WinEvent -FilterHashtable @{
        LogName = 'Security'
        ID = 4624, 4688
        StartTime = $StartTime
    } -ErrorAction SilentlyContinue


# Search for the Kali source IP and WMI-related processes.
    # Buscar la IP de Kali y procesos relacionados con WMI.

$SecurityFindings = $SecurityEvents | Where-Object {
        ($_.Id -eq 4624 -and $_.Message -match [regex]::Escape($SourceIP)) -or
        ($_.Id -eq 4688 -and $_.Message -match 'WmiPrvSE|whoami|WMI-Lab-Marker')
}

# Collect WMI operational events.
# Recopilar eventos operacionales de WMI.
$WMIEvents = Get-WinEvent -FilterHashtable @{
        LogName = 'Microsoft-Windows-WMI-Activity/Operational'
        ID = 5857, 5858, 5859, 5860, 5861
        StartTime = $StartTime
} -ErrorAction SilentlyContinue


# Combine the relevant evidence.
# Combinar las evidencias relevantes.
$AllFindings = @($SecurityFindings) + @($WMIEvents)

# Return structured evidence to the Windows 11 controller.
# Devolver evidencia estructurada al equipo controlador.
$AllFindings | Select-Object `
        @{Name='ComputerName'; Expression={$env:COMPUTERNAME}},
        TimeCreated,
        Id,
        ProviderName,
        Message

# Display the investigation results.
# Mostrar los resultados de la investigacion.
if ($AllFindings) {
Write-Host "`n[ALERT]: Relevant Remote Execution Events Found" -ForegroundColor Yellow
$AllFindings | Format-Table ComputerName, TimeCreated, Id, ProviderName -AutoSize
} else {
    Write-Host "`n[INFO]: No Matching Events Found" -ForegroundColor Green
}

# Export the collected evidence to CSV.
# Exportar la evidencia recopilada a CSV.
$AllFindings | Export-Csv `
    ".\002_remote_execution_findings.csv" `
    -NoTypeInformation `
    -Encoding UTF8 `
    -Force

Write-Host "`n[INFO]: Total Findings: $($AllFindings.Count)" -ForegroundColor Cyan

Write-Host "[INFO]: Investigation completed." -ForegroundColor Green
