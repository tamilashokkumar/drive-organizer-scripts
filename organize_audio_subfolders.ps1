<#
.SYNOPSIS
    Organizes Audio folder into subcategories based on filename patterns and extensions
.DESCRIPTION
    Scans Audio folder and moves files into subfolders: MP3, Recordings, WAV, AAC, Other
#>

param(
    [string]$DriveLetter = "H:"
)

$sourceDrive = $DriveLetter
$audioDir = Join-Path $sourceDrive "Audio"

# Define subcategories with filename patterns and extensions
$subCategories = @{
    "MP3"       = @{ Extensions = @(".mp3"); Patterns = @("*mp3*") }
    "Recordings" = @{ Extensions = @(".m4a", ".aac", ".wav", ".opus", ".ogg", ".flac", ".amr", ".3gp");
                     Patterns = @("*recording*", "*voice*", "*memo*", "*call*", "*audio_*", "*record*", "*voice_memo*") }
    "WAV"       = @{ Extensions = @(".wav"); Patterns = @("*wav*") }
    "AAC"       = @{ Extensions = @(".aac", ".m4a"); Patterns = @("*aac*", "*m4a*") }
    "Other"     = @{ Extensions = @(".flac", ".ogg", ".opus", ".wma", ".amr", ".mid", ".midi", ".3gp"); Patterns = @() }
}

# Create subdirectories
Write-Host "Creating audio subdirectories on $sourceDrive..." -ForegroundColor Cyan
foreach ($subCat in $subCategories.Keys) {
    $targetPath = Join-Path $audioDir $subCat
    if (-not (Test-Path $targetPath)) {
        New-Item -ItemType Directory -Path $targetPath -Force | Out-Null
        Write-Host "  Created: $subCat" -ForegroundColor Green
    }
}

# Statistics
$stats = @{}
foreach ($cat in $subCategories.Keys) { $stats[$cat] = 0 }
$stats["Errors"] = 0

# Get all files in Audio folder (not in subfolders)
Write-Host "`nScanning for audio files..." -ForegroundColor Cyan
$allFiles = Get-ChildItem -Path $audioDir -File -ErrorAction SilentlyContinue
Write-Host "Found $($allFiles.Count) files to process" -ForegroundColor Cyan

$processed = 0
$batchSize = 500

foreach ($file in $allFiles) {
    $processed++
    if ($processed % $batchSize -eq 0) {
        Write-Host "  Progress: $processed / $($allFiles.Count)" -ForegroundColor Gray
    }

    $fileName = $file.Name.ToLower()
    $ext = $file.Extension.ToLower()
    $category = "Other"

    # Determine category based on extension first (more reliable)
    foreach ($subCat in $subCategories.Keys) {
        if ($subCat -eq "Other") { continue }
        if ($subCategories[$subCat].Extensions -contains $ext) {
            # Check if there's a more specific pattern match
            $category = $subCat
        }
    }

    # Then refine by filename patterns (for Recordings specifically)
    if ($category -eq "Recordings" -or $category -eq "Other") {
        foreach ($pattern in $subCategories["Recordings"].Patterns) {
            if ($fileName -like $pattern.ToLower()) {
                $category = "Recordings"
                break
            }
        }
    }

    # WAV and AAC take precedence for their extensions
    if ($ext -eq ".wav" -and $category -ne "Recordings") {
        $category = "WAV"
    } elseif (($ext -eq ".aac" -or $ext -eq ".m4a") -and $category -ne "Recordings") {
        $category = "AAC"
    } elseif ($ext -eq ".mp3") {
        $category = "MP3"
    }

    $targetDir = Join-Path $audioDir $category
    $targetPath = Join-Path $targetDir $file.Name

    # Handle duplicates
    if (Test-Path -LiteralPath $targetPath) {
        $baseName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
        $extension = $file.Extension
        $counter = 1
        do {
            $newName = "$baseName ($counter)$extension"
            $targetPath = Join-Path $targetDir $newName
            $counter++
        } while (Test-Path -LiteralPath $targetPath)
    }

    try {
        Move-Item -LiteralPath $file.FullName -Destination $targetPath -Force -ErrorAction Stop
        $stats[$category]++
    } catch {
        $stats["Errors"]++
    }
}

Write-Host "`n========== AUDIO SUBCATEGORIZATION COMPLETE ($sourceDrive) ==========" -ForegroundColor Green
Write-Host "Files processed: $processed" -ForegroundColor Cyan
foreach ($cat in $subCategories.Keys) {
    if ($stats[$cat] -gt 0) {
        Write-Host "  ${cat}: $($stats[$cat]) files" -ForegroundColor Green
    }
}
if ($stats["Errors"] -gt 0) {
    Write-Host "  Errors: $($stats["Errors"])" -ForegroundColor Red
}
Write-Host "=========================================================" -ForegroundColor Green