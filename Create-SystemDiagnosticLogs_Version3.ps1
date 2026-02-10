# PowerShell Script to Create Logs Folder and Collect Diagnostic Information
# This script creates a folder structure and gathers system information

# Define the base log directory
$LogsPath = "C:\Logs" This can be customized as desired
$DiagnosticInfoFile = "$LogsPath\System_Diagnostic_Info_$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss').txt"

# Create the Logs folder if it doesn't exist
if (-not (Test-Path -Path $LogsPath)) {
    New-Item -ItemType Directory -Path $LogsPath -Force | Out-Null
    Write-Host "Created directory: $LogsPath" -ForegroundColor Green
} else {
    Write-Host "Directory already exists: $LogsPath" -ForegroundColor Yellow
}

# Function to safely copy files
function Copy-DiagnosticFiles {
    param (
        [string]$SourcePattern,
        [string]$FileType
    )
    
    try {
        $files = Get-ChildItem -Path $SourcePattern -ErrorAction SilentlyContinue
        if ($files.Count -gt 0) {
            foreach ($file in $files) {
                Copy-Item -Path $file.FullName -Destination $LogsPath -Force -ErrorAction SilentlyContinue
                Write-Host "Copied $FileType : $($file.Name)" -ForegroundColor Cyan
            }
        } else {
            Write-Host "No $FileType files found" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "Error copying $FileType files: $_" -ForegroundColor Red
    }
}

# Copy DMP files (crash dumps)
Write-Host "`nCollecting DMP files..." -ForegroundColor Red
Copy-DiagnosticFiles -SourcePattern "C:\Windows\Minidump\*.dmp" -FileType "DMP"

# Copy Windows Error Reports
Write-Host "`nCollecting error logs..." -ForegroundColor Red
Copy-DiagnosticFiles -SourcePattern "C:\ProgramData\Microsoft\Windows\WER\ReportArchive\*" -FileType "Error Reports"

# Copy Event Logs
Write-Host "`nCollecting Event Logs..." -ForegroundColor Red
$EventLogPath = "$LogsPath\EventLogs_$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')"
New-Item -ItemType Directory -Path $EventLogPath -Force | Out-Null

try {
    # Export System event log
    wevtutil epl System "$EventLogPath\System.evtx" 2>$null
    Write-Host "Exported System Event Log" -ForegroundColor Cyan
    
    # Export Application event log
    wevtutil epl Application "$EventLogPath\Application.evtx" 2>$null
    Write-Host "Exported Application Event Log" -ForegroundColor Cyan
    
    # Export Security event log (requires admin)
    wevtutil epl Security "$EventLogPath\Security.evtx" 2>$null
    Write-Host "Exported Security Event Log" -ForegroundColor Cyan
} catch {
    Write-Host "Error exporting event logs: $_" -ForegroundColor Red
}

# Gather System Information
Write-Host "`nGathering system information..." -ForegroundColor Red

try {
    # Get system information
    $SystemInfo = systeminfo
    $OSInfo = Get-WmiObject -Class Win32_OperatingSystem
    $ComputerInfo = Get-WmiObject -Class Win32_ComputerSystem
    $ProcessorInfo = Get-WmiObject -Class Win32_Processor
    $DiskInfo = Get-WmiObject -Class Win32_LogicalDisk -Filter "DriveType=3"
    
    # Get recent updates
    $Updates = Get-HotFix | Sort-Object -Property InstalledOn -Descending | Select-Object -First 20
    
    # Get uptime
    $Uptime = (Get-Date) - ([System.Management.ManagementDateTimeConverter]::ToDateTime($OSInfo.LastBootUpTime))
    
    # Get memory information from Win32_OperatingSystem instead
    $TotalMemoryGB = [math]::Round($ComputerInfo.TotalPhysicalMemory / 1GB, 2)
    $FreeMemoryMB = [math]::Round($OSInfo.FreePhysicalMemory / 1MB, 2)
    
    # Create diagnostic report
    $Report = @"
========================================
SYSTEM DIAGNOSTIC INFORMATION
Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
========================================

=== OPERATING SYSTEM INFORMATION ===
OS Name: $($OSInfo.Caption)
OS Version: $($OSInfo.Version)
OS Build: $($OSInfo.BuildNumber)
System Uptime: $($Uptime.Days) days, $($Uptime.Hours) hours, $($Uptime.Minutes) minutes
Last Boot Time: $($OSInfo.LastBootUpTime)
Locale: $($OSInfo.Locale)
CodeSet: $($OSInfo.CodeSet)

=== COMPUTER INFORMATION ===
Computer Name: $($ComputerInfo.Name)
Domain: $($ComputerInfo.Domain)
Manufacturer: $($ComputerInfo.Manufacturer)
Model: $($ComputerInfo.Model)
System Type: $($ComputerInfo.SystemType)
Total Physical Memory: $TotalMemoryGB GB

=== PROCESSOR INFORMATION ===
Processor Name: $($ProcessorInfo.Name)
Processor Cores: $($ProcessorInfo.NumberOfCores)
Processor Logical Processors: $($ProcessorInfo.NumberOfLogicalProcessors)
Processor Speed: $($ProcessorInfo.MaxClockSpeed) MHz

=== MEMORY INFORMATION ===
Total Physical Memory: $TotalMemoryGB GB
Available Physical Memory: $FreeMemoryMB MB

=== DISK INFORMATION ===
"@

    foreach ($disk in $DiskInfo) {
        $DiskUsage = [math]::Round(($disk.Size - $disk.FreeSpace) / $disk.Size * 100, 2)
        $Report += "`nDrive: $($disk.Name)"
        $Report += "`n  Total Size: $([math]::Round($disk.Size / 1GB, 2)) GB"
        $Report += "`n  Free Space: $([math]::Round($disk.FreeSpace / 1GB, 2)) GB"
        $Report += "`n  Usage: $DiskUsage%"
    }

    $Report += "`n`n=== RECENT WINDOWS UPDATES (Last 20) ===`n"
    foreach ($update in $Updates) {
        $Report += "$($update.HotFixID) - Installed: $(if ($update.InstalledOn) { $update.InstalledOn } else { 'N/A' })`n"
    }

    # Save report to file
    $Report | Out-File -FilePath $DiagnosticInfoFile -Encoding UTF8 -Force
    Write-Host "System diagnostic information saved to: $DiagnosticInfoFile" -ForegroundColor Green

} catch {
    Write-Host "Error gathering system information: $_" -ForegroundColor Red
}

# Summary
Write-Host "`n========================================" -ForegroundColor Green
Write-Host "Diagnostic collection completed!" -ForegroundColor Green
Write-Host "Location: $LogsPath" -ForegroundColor Green
Write-Host "========================================`n" -ForegroundColor Green

# Display contents of logs folder
Write-Host "Contents of $LogsPath" -ForegroundColor Cyan
Get-ChildItem -Path $LogsPath -Recurse | Select-Object -Property FullName | ForEach-Object { Write-Host $_.FullName }