# Collect-UserFiles-DisasterRecovery.ps1

# This script collects user files for disaster recovery, excluding OneDrive files.

# Define variables
$userProfile = [Environment]::GetFolderPath('UserProfile')
$excludedFolders = @('OneDrive')

# Get all user files excluding OneDrive
$files = Get-ChildItem -Path $userProfile -Recurse -Force | Where-Object { 
    $excluded = $false
    foreach ($folder in $excludedFolders) {
        if ($_.FullName -like "*\\$folder\\*") {
            $excluded = $true
            break
        }
    }
    return -not $excluded
}

# Fix duration formatting error
foreach ($file in $files) {
    if ($file.LastWriteTime) {
        $duration = (Get-Date) - $file.LastWriteTime
        Write-Host "File: $($file.FullName) - Last Modified: $($file.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')) - Duration Since Last Modified: $([math]::Round($duration.TotalDays, 2)) days"
    }
}