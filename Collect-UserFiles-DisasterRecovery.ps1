# PowerShell Script to Gather User Files for Disaster Recovery

# Function to display confirmation dialog
function Show-ConfirmationDialog {
    param(
        [string]$message,
        [string]$caption = "Confirmation"
    )
    [System.Windows.MessageBox]::Show($message, $caption, [System.Windows.MessageBoxButton]::YesNo) -eq [System.Windows.MessageBoxResult]::Yes
}

# Function to verify file existence and integrity
function Verify-File {
    param(
        [string]$filePath,
        [string]$expectedHash
    )
    if (Test-Path $filePath) {
        $actualHash = Get-FileHash -Path $filePath -Algorithm SHA256
        return $actualHash.Hash -eq $expectedHash
    }
    return $false
}

# Gather user files for disaster recovery
function Gather-UserFiles {
    $userProfile = [System.Environment]::GetFolderPath('UserProfile')
    $backupFolder = "$userProfile\DisasterRecoveryBackup"

    if (-not (Test-Path $backupFolder)) {
        New-Item -ItemType Directory -Path $backupFolder | Out-Null
    }

    $filesToBackup = @(
        "$userProfile\Documents\*",
        "$userProfile\Desktop\*",
        "$userProfile\Downloads\*"
    )

    foreach ($file in $filesToBackup) {
        $fileName = Split-Path -Path $file -Leaf
        $destinationPath = Join-Path -Path $backupFolder -ChildPath $fileName

        if (Show-ConfirmationDialog "Do you want to backup the file: $fileName?") {
            Copy-Item -Path $file -Destination $destinationPath -Recurse -Force
            Write-Host "Backed up: $fileName"
        } else {
            Write-Host "Skipped: $fileName"
        }
    }
    Write-Host "Backup completed successfully!"
}

# Invoke the user files gathering function
Gather-UserFiles