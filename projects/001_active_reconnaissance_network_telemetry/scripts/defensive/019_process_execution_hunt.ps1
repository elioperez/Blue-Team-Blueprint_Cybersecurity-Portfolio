
# =============================================================
# PROJECT 019 - REMOTE PROCESS EXECUTION HUNT; ACCROSS THE NETWORK
# Windows Event ID 4688 and 4104
# =============================================================

# -------------------------------------------------------------
# 1. REMOTE INVESTIGATION
# 1. INVESTIGACION REMOTA
# -------------------------------------------------------------


$Session = Get-PSSession |
Where-Object {
    $_.ComputerName -eq "192.168.56.125" -and
    $_.State -eq "Opened"
}

$Findings = Invoke-Command `
-Session $Session `
-ScriptBlock {

    # 1. DEFINE SUSPICIOUS INDICATORS

    $Patterns = @(
        'powershell',
        'pwsh',
        'cmd\.exe',
        'mshta',
        'rundll32',
        'regsvr32',
        'certutil',
        'bitsadmin',
        'wmic',
        'whoami',
        'net\.exe',
        'net1\.exe',
        '-enc',
        '-encodedcommand',
        '-executionpolicy\s+bypass',
        '-windowstyle\s+hidden',
        'downloadstring',
        'invoke-expression',
        '\biex\b'
    )

    $SuspiciousPatterns = $Patterns -join '|'

    # 2. PROCESS EXECUTION - EVENT ID 4688

    Write-Host "=============================================================" -ForegroundColor Cyan
    Write-Host "[RUNNING]: PROCESS EXECUTION HUNT - $env:COMPUTERNAME" -ForegroundColor Cyan

    $ProcessFindings = Get-WinEvent -FilterHashtable @{
        LogName   = 'Security'
        ID        = 4688
        StartTime = (Get-Date).AddHours(-24)
    } -ErrorAction SilentlyContinue | Where-Object {
        $_.Message -match $SuspiciousPatterns
    }

    if ($ProcessFindings) {
        Write-Warning "[ALERT]: Suspicious Process Activity Found"
    }
    else {
        Write-Host "[OK]: No Matching Process Indicators" -ForegroundColor Green
    }

    # 3. POWERSHELL SCRIPT ACTIVITY - EVENT ID 4104

    Write-Host "=============================================================" -ForegroundColor Cyan
    Write-Host "[RUNNING]: POWERSHELL SCRIPT HUNT - $env:COMPUTERNAME" -ForegroundColor Cyan

    $ScriptFindings = Get-WinEvent -FilterHashtable @{
        LogName   = 'Microsoft-Windows-PowerShell/Operational'
        ID        = 4104
        StartTime = (Get-Date).AddHours(-24)
    } -ErrorAction SilentlyContinue | Where-Object {
        $_.Message -match $SuspiciousPatterns
    }

    if ($ScriptFindings) {
        Write-Warning "[ALERT]: Suspicious PowerShell Activity Found"
    }
    else {
        Write-Host "[OK]: No Matching PowerShell Indicators" -ForegroundColor Green
    }

    # 4. RETURN CENTRALIZED RESULTS

    $Findings = @($ProcessFindings) + @($ScriptFindings)

    $Findings | Select-Object `
        TimeCreated,
        Id,
        MachineName,
        Message
}

$Findings.Count

Write-Host "====================== CENTRALIZE REPORT ========================="
$Findings |  Select-Object TimeCreated,Id,Message | Export-Csv `
-Path "C:\019_process_execution_hunt.csv" `
-NoTypeInformation `
-Encoding utf8 `
-Delimiter ';' `
-Append `
-Verbose

# REMOVING SESSION ON TARGET
Get-PSSession
Get-PSSession | Remove-PSSession -Verbose
