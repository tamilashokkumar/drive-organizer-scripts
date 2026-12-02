<#
.SYNOPSIS
    Handles remaining files with special characters in names
#>

$sourceDrive = "H:\"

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

$extToCategory = @{}
foreach ($cat in $categories.Keys) {
    foreach ($ext in $categories[$cat]) {
        $extToCategory[$ext.ToLower()] = $cat
    }
}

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

$foldersToScan = Get-ChildItem -Path $sourceDrive -Directory -ErrorAction SilentlyContinue |
    Where-Object { $skipFolders -notcontains $_.Name } |
    Select-Object -ExpandProperty FullName

Write-Host "Scanning folders: $($foldersToScan.Count) folders found" -ForegroundColor Cyan

$allFiles = @()
foreach ($folder in $foldersToScan) {
    $files = Get-ChildItem -Path $folder -Recurse -File -ErrorAction SilentlyContinue
    $allFiles += $files
}
Write-Host "Found $($allFiles.Count) files to process" -ForegroundColor Cyan

$stats = @{}
foreach ($cat in $categories.Keys) { $stats[$cat] = 0 }
$stats["Errors"] = 0

foreach ($file in $allFiles) {
    $ext = $file.Extension.ToLower()
    if ($extToCategory.ContainsKey($ext)) {
        $category = $extToCategory[$ext]
    } else {
        $category = "Other"
    }

    $targetDir = Join-Path $sourceDrive $category
    $targetPath = Join-Path $targetDir $file.Name

    # Handle duplicates with LiteralPath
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
        # Use LiteralPath for both source and destination to handle special chars
        Move-Item -LiteralPath $file.FullName -Destination $targetPath -Force -ErrorAction Stop
        $stats[$category]++
        Write-Host "  Moved: $($file.Name) -> $category" -ForegroundColor Green
    } catch {
        $stats["Errors"]++
        Write-Warning "Failed to move $($file.Name): $($_.Exception.Message)"
    }
}

# Clean up empty directories
foreach ($folder in $foldersToScan) {
    Get-ChildItem -Path $folder -Recurse -Directory -ErrorAction SilentlyContinue |
        Where-Object { (Get-ChildItem -Path $_.FullName -Force -ErrorAction SilentlyContinue).Count -eq 0 } |
        ForEach-Object {
            try {
                Remove-Item -Path $_.FullName -Force -ErrorAction Stop
            } catch { }
        }
}

foreach ($folder in $foldersToScan) {
    if ((Get-ChildItem -Path $folder -Force -ErrorAction SilentlyContinue).Count -eq 0) {
        try {
            Remove-Item -Path $folder -Force -ErrorAction Stop
            Write-Host "Removed empty folder: $folder" -ForegroundColor DarkGray
        } catch { }
    }
}

Write-Host "`n========== FINAL ORGANIZATION COMPLETE ==========" -ForegroundColor Green
Write-Host "Files processed: $($allFiles.Count)" -ForegroundColor Cyan
foreach ($cat in $categories.Keys) {
    if ($stats[$cat] -gt 0) {
        Write-Host "  ${cat}: $($stats[$cat]) files" -ForegroundColor Green
    }
}
if ($stats["Errors"] -gt 0) {
    Write-Host "  Errors: $($stats["Errors"])" -ForegroundColor Red
}
Write-Host "=================================================" -ForegroundColor Green