# Optimized User Files Scanning Script

# This PowerShell script enhances user file scanning by implementing progress tracking, configurable depth limits, folder skipping, and cancellation options.

param(
    [int]$depthLimit = 3,  # Configurable depth limit for scanning
    [switch]$skipSystemFolders = $true,  # Flag to skip system folders
    [switch]$cancelOperation = $false  # Flag to cancel operation
)

function Scan-Files {
    param(
        [string]$path,
        [int]$currentDepth = 0
    )

    if ($cancelOperation) {
        Write-Host "Operation cancelled by user." -ForegroundColor Red
        return
    }

    # Check if current depth exceeds the limit
    if ($currentDepth -ge $depthLimit) {
        return
    }

    # Get all files and folders in the current path
    $items = Get-ChildItem -Path $path -ErrorAction SilentlyContinue
    $totalItems = $items.Count
    $currentItem = 0

    foreach ($item in $items) {
        # Update progress
        $currentItem++
        Write-Progress -PercentComplete (($currentItem / $totalItems) * 100) -Status "Scanning" -CurrentOperation "Processing: $($item.FullName)"

        # Skip system folders if flagged
        if ($skipSystemFolders -and ($item.Attributes -band [System.IO.FileAttributes]::System)) {
            continue
        }

        if ($item.PSIsContainer) {
            # Recursive call for subfolders
            Scan-Files -path $item.FullName -currentDepth ($currentDepth + 1)
        } else {
            # Process files (e.g., log file paths)
            Write-Output $item.FullName
        }
    }
}

# Main script execution starts here
$startPath = [Environment]::GetFolderPath('UserProfile') # Start scanning from the user profile
Scan-Files -path $startPath
