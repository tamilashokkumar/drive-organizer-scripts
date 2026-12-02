<#
.SYNOPSIS
    Organizes files in H: drive by type into categorized folders
.DESCRIPTION
    Scans all files in H: drive (excluding system folders) and moves them into
    organized folders by type: Images, PDF, PPT, Video, Word, Excel, Zip, RAR, EXE
#>

# Target directory
$sourceDrive = "H:\"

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
}

# Folders to skip (system folders)
$skipFolders = @(
    "$RECYCLE.BIN",
    "System Volume Information",
    "Images",
    "PDF",
    "PPT",
    "Video",
    "Word",
    "Excel",
    "Zip",
    "RAR",
    "EXE"
)

# Create target directories
Write-Host "Creating target directories..." -ForegroundColor Cyan
foreach ($category in $categories.Keys) {
    $targetPath = Join-Path $sourceDrive $category
    if (-not (Test-Path $targetPath)) {
        New-Item -ItemType Directory -Path $targetPath -Force | Out-Null
        Write-Host "  Created: $category" -ForegroundColor Green
    } else {
        Write-Host "  Exists:  $category" -ForegroundColor Yellow
    }
}

# Collect all files (excluding system folders and target folders)
Write-Host "`nScanning for files..." -ForegroundColor Cyan
$allFiles = @()
Get-ChildItem -Path $sourceDrive -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
    $fullPath = $_.FullName
    $parentFolder = Split-Path $fullPath -Parent

    # Skip if in a system/target folder
    $skip = $false
    foreach ($skipFolder in $skipFolders) {
        if ($fullPath -like "*\$skipFolder\*" -or $fullPath -like "*\$skipFolder") {
            $skip = $true
            break
        }
    }

    if (-not $skip) {
        $allFiles += $_
    }
}

Write-Host "Found $($allFiles.Count) files to organize" -ForegroundColor Cyan

# Statistics
$stats = @{}
foreach ($cat in $categories.Keys) { $stats[$cat] = 0 }
$stats["Other"] = 0
$stats["Skipped"] = 0
$stats["Errors"] = 0

# Process each file
$processed = 0
foreach ($file in $allFiles) {
    $processed++
    if ($processed % 100 -eq 0) {
        Write-Host "  Progress: $processed / $($allFiles.Count)" -ForegroundColor Gray
    }

    $ext = $file.Extension.ToLower()
    $moved = $false

    foreach ($category in $categories.Keys) {
        if ($categories[$category] -contains $ext) {
            $targetDir = Join-Path $sourceDrive $category
            $targetPath = Join-Path $targetDir $file.Name

            # Handle duplicates
            if (Test-Path $targetPath) {
                $baseName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
                $extension = $file.Extension
                $counter = 1
                do {
                    $newName = "$baseName ($counter)$extension"
                    $targetPath = Join-Path $targetDir $newName
                    $counter++
                } while (Test-Path $targetPath)
            }

            try {
                Move-Item -Path $file.FullName -Destination $targetPath -Force -ErrorAction Stop
                $stats[$category]++
                $moved = $true
            } catch {
                $stats["Errors"]++
                Write-Warning "Failed to move $($file.Name): $($_.Exception.Message)"
            }
            break
        }
    }

    if (-not $moved) {
        $stats["Other"]++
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
        } catch {
            # Ignore errors on folder removal
        }
    }

# Print summary
Write-Host "`n========== ORGANIZATION COMPLETE ==========" -ForegroundColor Green
Write-Host "Files processed: $processed" -ForegroundColor Cyan
foreach ($categoryName in $categories.Keys) {
    if ($stats[$categoryName] -gt 0) {
        Write-Host "  ${categoryName}: $($stats[$categoryName]) files" -ForegroundColor Green
    }
}
if ($stats["Other"] -gt 0) {
    Write-Host "  Other/Uncategorized: $($stats["Other"]) files (left in place)" -ForegroundColor Yellow
}
if ($stats["Errors"] -gt 0) {
    Write-Host "  Errors: $($stats["Errors"])" -ForegroundColor Red
}
Write-Host "===========================================" -ForegroundColor Green