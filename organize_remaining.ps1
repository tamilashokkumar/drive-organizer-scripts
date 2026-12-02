<#
.SYNOPSIS
    Organizes remaining files in H: drive folders by type into categorized folders
.DESCRIPTION
    Scans remaining folders (excluding target category folders) and moves files
    into organized folders by type. Adds Audio, Font, and Other categories.
#>

# Target directory
$sourceDrive = "H:\"

# Define file type categories and their extensions (extended)
$categories = @{
    "Images" = @(".jpg", ".jpeg", ".png", ".gif", ".bmp", ".tiff", ".tif", ".webp", ".heic", ".heif", ".raw", ".cr2", ".nef", ".arw", ".dng", ".svg", ".ico", ".jfif", ".psd", ".ai", ".eps", "_512x512", "_128x128", "_32x32", "_temp", "jpg_512x512", "jpg_128x128", "jpg_32x32", "jpg_temp")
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
    "Other"  = @()  # Catch-all for truly unknown extensions
}

# Folders to skip (system folders + target folders + already organized)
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

# Create target directories for new categories
Write-Host "Creating additional target directories..." -ForegroundColor Cyan
foreach ($category in @("Audio", "Font", "Other")) {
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

# Folders to scan (excluding target folders and system folders)
$foldersToScan = Get-ChildItem -Path $sourceDrive -Directory -ErrorAction SilentlyContinue |
    Where-Object { $skipFolders -notcontains $_.Name } |
    Select-Object -ExpandProperty FullName

Write-Host "`nScanning folders: $($foldersToScan.Count) folders found" -ForegroundColor Cyan
$foldersToScan | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }

# Get all files in those folders
Write-Host "`nScanning for files..." -ForegroundColor Cyan
$allFiles = @()
foreach ($folder in $foldersToScan) {
    $files = Get-ChildItem -Path $folder -Recurse -File -ErrorAction SilentlyContinue
    $allFiles += $files
}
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
    $ext = $file.Extension.ToLower()

    # Determine category
    if ($extToCategory.ContainsKey($ext)) {
        $category = $extToCategory[$ext]
    } else {
        # No extension or unknown extension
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
        Move-Item -Path $file.FullName -Destination $targetPath -Force -ErrorAction Stop
        $stats[$category]++
    } catch {
        $stats["Errors"]++
        Write-Warning "Failed to move $($file.Name): $($_.Exception.Message)"
    }
}

# Clean up empty directories in scanned folders
Write-Host "`nCleaning up empty directories..." -ForegroundColor Cyan
foreach ($folder in $foldersToScan) {
    Get-ChildItem -Path $folder -Recurse -Directory -ErrorAction SilentlyContinue |
        Where-Object { (Get-ChildItem -Path $_.FullName -Force -ErrorAction SilentlyContinue).Count -eq 0 } |
        ForEach-Object {
            try {
                Remove-Item -Path $_.FullName -Force -ErrorAction Stop
                Write-Host "  Removed empty folder: $($_.FullName)" -ForegroundColor DarkGray
            } catch { }
        }
}

# Remove top-level scanned folders if empty
foreach ($folder in $foldersToScan) {
    if ((Get-ChildItem -Path $folder -Force -ErrorAction SilentlyContinue).Count -eq 0) {
        try {
            Remove-Item -Path $folder -Force -ErrorAction Stop
            Write-Host "  Removed empty folder: $folder" -ForegroundColor DarkGray
        } catch { }
    }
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