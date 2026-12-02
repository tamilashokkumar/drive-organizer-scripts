<#
.SYNOPSIS
    Organizes files in I: drive by type into categorized folders
.DESCRIPTION
    Scans all files in I: drive (excluding system folders) and moves them into
    organized folders by type: Images, PDF, PPT, Video, Word, Excel, Zip, RAR, EXE, Audio, Font, Other
#>

# Target directory
$sourceDrive = "I:\"

# Define file type categories and their extensions
$categories = @{
    "Images" = @(".jpg", ".jpeg", ".png", ".gif", ".bmp", ".tiff", ".tif", ".webp", ".heic", ".heif", ".raw", ".cr2", ".nef", ".arw", ".dng", ".svg", ".ico", ".jfif", ".psd", ".ai", ".eps")
    "PDF"    = @(".pdf")
    "PPT"    = @(".ppt", ".pptx", ".pps", ".ppsx", ".pot", ".potx", ".odp")
    "Video"  = @(".mp4", ".mkv", ".avi", ".mov", ".wmv", ".flv", ".webm", ".m4v", ".3gp", ".mpg", ".mpeg", ".m2ts", ".ts", ".vob", ".ogv", ".rm", ".rmvb", ".asf", ".divx", ".xvid")
    "Word"   = @(".doc", ".docx", ".docm", ".dot", ".dotx", ".dotm", ".rtf", ".odt", ".txt", ".md")
    "Excel"  = @(".xls", ".xlsx", ".xlsm", ".xlsb", ".xlt", ".xltx", ".xltm", ".csv", ".ods", ".xlam")
    "Zip"    = @(".zip", ".7z", ".tar", ".gz", ".bz2", ".xz", ".tgz", ".tbz2", ".txz")
    "RAR"    = @(".rar")
    "EXE"    = @(".exe", ".msi", ".apk", ".app", ".bat", ".cmd", ".com", ".scr", ".vbs", ".ps1", ".jar")
    "Audio"  = @(".mp3", ".opus", ".aac", ".wav", ".flac", ".ogg", ".m4a", ".wma", ".amr", ".mid", ".midi")
    "Font"   = @(".ttf", ".otf", ".woff", ".woff2", ".eot", ".fon", ".pfb", ".pfm")
    "Other"  = @()
}

# Folders to skip (system folders + target folders)
$skipFolders = @(
    "\$RECYCLE.BIN",
    "System Volume Information",
    "Images",
    "PDF",
    "PPT",
    "Video",
    "Word",
    "Excel",
    "Zip",
    "RAR",
    "EXE",
    "Audio",
    "Font",
    "Other"
)

# Build extension to category map for fast lookup
$extToCategory = @{}
foreach ($cat in $categories.Keys) {
    foreach ($ext in $categories[$cat]) {
        $extToCategory[$ext.ToLower()] = $cat
    }
}

# Create target directories
Write-Host "Creating target directories..." -ForegroundColor Cyan
foreach ($category in $categories.Keys) {
    $targetPath = Join-Path $sourceDrive $category
    if (-not (Test-Path $targetPath)) {
        New-Item -ItemType Directory -Path $targetPath -Force | Out-Null
        Write-Host "  Created: $category" -ForegroundColor Green
    }
}

# Statistics
$stats = @{}
foreach ($cat in $categories.Keys) { $stats[$cat] = 0 }
$stats["Errors"] = 0

# Get all files in one go
Write-Host "`nScanning for files..." -ForegroundColor Cyan
$allFiles = Get-ChildItem -Path $sourceDrive -Recurse -File -ErrorAction SilentlyContinue
Write-Host "Found $($allFiles.Count) files to process" -ForegroundColor Cyan

$processed = 0
$batchSize = 500

# Process files
foreach ($file in $allFiles) {
    $processed++
    if ($processed % $batchSize -eq 0) {
        Write-Host "  Progress: $processed / $($allFiles.Count)" -ForegroundColor Gray
    }

    $fullPath = $file.FullName

    # Skip if in a system/target folder
    $skip = $false
    foreach ($skipFolder in $skipFolders) {
        if ($fullPath -like "*\$skipFolder\*" -or $fullPath -eq "I:\$skipFolder") {
            $skip = $true
            break
        }
    }
    if ($skip) { continue }

    $ext = $file.Extension.ToLower()

    if ($extToCategory.ContainsKey($ext)) {
        $category = $extToCategory[$ext]
    } else {
        $category = "Other"
    }

    $targetDir = Join-Path $sourceDrive $category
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

# Clean up empty directories (optional - only in non-system folders)
Write-Host "`nCleaning up empty directories..." -ForegroundColor Cyan
Get-ChildItem -Path $sourceDrive -Recurse -Directory -ErrorAction SilentlyContinue |
    Where-Object {
        $_.Name -notin $skipFolders -and
        (Get-ChildItem -Path $_.FullName -Force -ErrorAction SilentlyContinue).Count -eq 0
    } |
    ForEach-Object {
        try {
            Remove-Item -Path $_.FullName -Force -ErrorAction Stop
            Write-Host "  Removed empty folder: $($_.FullName)" -ForegroundColor DarkGray
        } catch { }
    }

# Print summary
Write-Host "`n========== ORGANIZATION COMPLETE ==========" -ForegroundColor Green
Write-Host "Files processed: $processed" -ForegroundColor Cyan
foreach ($cat in $categories.Keys) {
    if ($stats[$cat] -gt 0) {
        Write-Host "  ${cat}: $($stats[$cat]) files" -ForegroundColor Green
    }
}
if ($stats["Errors"] -gt 0) {
    Write-Host "  Errors: $($stats["Errors"])" -ForegroundColor Red
}
Write-Host "===========================================" -ForegroundColor Green