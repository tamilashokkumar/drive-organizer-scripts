<#
.SYNOPSIS
    Organizes Video folder into subcategories based on video duration
.DESCRIPTION
    Scans Video folder and moves files into subfolders: Short (<1 min), Medium (1-20 min), Long (20-90 min), Movies (>90 min), Other
    Uses FFmpeg/ffprobe for accurate duration detection, falls back to Windows Shell
#>

param(
    [string]$DriveLetter = "H:"
)

$sourceDrive = $DriveLetter
$videoDir = Join-Path $sourceDrive "Video"

# Define subcategories with duration ranges (in seconds)
$subCategories = @{
    "Short"  = @{ Min = 0; Max = 60; Description = "Less than 1 minute" }
    "Medium" = @{ Min = 60; Max = 1200; Description = "1-20 minutes" }
    "Long"   = @{ Min = 1200; Max = 5400; Description = "20-90 minutes" }
    "Movies" = @{ Min = 5400; Max = [int]::MaxValue; Description = "More than 90 minutes" }
    "Other"  = @{ Min = -1; Max = -1; Description = "Unknown duration" }
}

# Create subdirectories
Write-Host "Creating video subdirectories on $sourceDrive..." -ForegroundColor Cyan
foreach ($subCat in $subCategories.Keys) {
    $targetPath = Join-Path $videoDir $subCat
    if (-not (Test-Path $targetPath)) {
        New-Item -ItemType Directory -Path $targetPath -Force | Out-Null
        Write-Host "  Created: $subCat ($($subCategories[$subCat].Description))" -ForegroundColor Green
    }
}

# Check for ffprobe availability
$ffprobePath = $null
$ffprobeCandidates = @(
    "ffprobe.exe",
    "$env:USERPROFILE\scoop\shims\ffprobe.exe",
    "$env:ProgramFiles\ffmpeg\bin\ffprobe.exe",
    "C:\ffmpeg\bin\ffprobe.exe",
    "C:\Tools\ffmpeg\bin\ffprobe.exe"
)
foreach ($candidate in $ffprobeCandidates) {
    if (Test-Path $candidate) {
        $ffprobePath = $candidate
        Write-Host "  Found ffprobe: $ffprobePath" -ForegroundColor Green
        break
    }
}
if (-not $ffprobePath) {
    Write-Host "  Warning: ffprobe not found, will use Windows Shell (less accurate)" -ForegroundColor Yellow
}

# Statistics
$stats = @{}
foreach ($cat in $subCategories.Keys) { $stats[$cat] = 0 }
$stats["Errors"] = 0

# Get all files in Video folder (not in subfolders)
Write-Host "`nScanning for video files..." -ForegroundColor Cyan
$allFiles = Get-ChildItem -Path $videoDir -File -ErrorAction SilentlyContinue
Write-Host "Found $($allFiles.Count) files to process" -ForegroundColor Cyan

$processed = 0
$batchSize = 100

function Get-VideoDuration {
    param([string]$FilePath)

    if ($ffprobePath) {
        try {
            $result = & $ffprobePath -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 $FilePath 2>$null
            if ($result) {
                return [double]$result.Trim()
            }
        } catch { }
    }

    # Fallback: Windows Shell
    try {
        $shell = New-Object -ComObject Shell.Application
        $folder = $shell.NameSpace([System.IO.Path]::GetDirectoryName($FilePath))
        $file = $folder.ParseName([System.IO.Path]::GetFileName($FilePath))
        $durationStr = $folder.GetDetailsOf($file, 27)  # Duration property
        if ($durationStr) {
            # Parse HH:MM:SS or MM:SS format
            $parts = $durationStr.Split(':')
            if ($parts.Count -eq 3) {
                return [int]$parts[0] * 3600 + [int]$parts[1] * 60 + [int]$parts[2]
            } elseif ($parts.Count -eq 2) {
                return [int]$parts[0] * 60 + [int]$parts[1]
            }
        }
    } catch { }

    return -1
}

foreach ($file in $allFiles) {
    $processed++
    if ($processed % $batchSize -eq 0) {
        Write-Host "  Progress: $processed / $($allFiles.Count)" -ForegroundColor Gray
    }

    $duration = Get-VideoDuration $file.FullName
    $category = "Other"

    if ($duration -ge 0) {
        foreach ($subCat in @("Short", "Medium", "Long", "Movies")) {
            if ($duration -ge $subCategories[$subCat].Min -and $duration -lt $subCategories[$subCat].Max) {
                $category = $subCat
                break
            }
        }
    }

    $targetDir = Join-Path $videoDir $category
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

Write-Host "`n========== VIDEO SUBCATEGORIZATION COMPLETE ($sourceDrive) ==========" -ForegroundColor Green
Write-Host "Files processed: $processed" -ForegroundColor Cyan
foreach ($cat in @("Short", "Medium", "Long", "Movies", "Other")) {
    if ($stats[$cat] -gt 0) {
        Write-Host "  ${cat}: $($stats[$cat]) files ($($subCategories[$cat].Description))" -ForegroundColor Green
    }
}
if ($stats["Errors"] -gt 0) {
    Write-Host "  Errors: $($stats["Errors"])" -ForegroundColor Red
}
Write-Host "=========================================================" -ForegroundColor Green