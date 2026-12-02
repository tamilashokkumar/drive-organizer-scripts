<#
.SYNOPSIS
    Organizes Images folder into subcategories based on filename patterns (I: drive)
.DESCRIPTION
    Scans Images folder and moves files into subfolders: WhatsApp, Camera, Screenshot, Facebook, Twitter, Instagram, Telegram, ShareMe, Download, Other
#>

$sourceDrive = "I:\"
$imagesDir = Join-Path $sourceDrive "Images"

# Define subcategories with filename patterns
$subCategories = @{
    "WhatsApp" = @("*whatsapp*", "*WA*", "*WhatsApp*", "*WhatsApp Image*", "*WhatsApp Video*")
    "Camera"   = @("*IMG_*", "*DSC_*", "*DCIM*", "*Camera*", "*photo_*", "*image_*")
    "Screenshot" = @("*Screenshot*", "*screen*", "*Screencap*", "*capture*", "*screen_shot*")
    "Facebook" = @("*facebook*", "*FB_*", "*fb_*", "*Facebook*")
    "Twitter"  = @("*twitter*", "*TW_*", "*tw_*", "*Twitter*")
    "Instagram" = @("*instagram*", "*IG_*", "*ig_*", "*Instagram*")
    "Telegram" = @("*telegram*", "*TG_*", "*tg_*", "*Telegram*")
    "ShareMe"  = @("*shareme*", "*ShareMe*", "*SHAREit*", "*shareit*")
    "Download" = @("*download*", "*Download*", "*saved*")
    "Other"    = @()
}

# Create subdirectories
Write-Host "Creating image subdirectories on $sourceDrive..." -ForegroundColor Cyan
foreach ($subCat in $subCategories.Keys) {
    $targetPath = Join-Path $imagesDir $subCat
    if (-not (Test-Path $targetPath)) {
        New-Item -ItemType Directory -Path $targetPath -Force | Out-Null
        Write-Host "  Created: $subCat" -ForegroundColor Green
    }
}

# Statistics
$stats = @{}
foreach ($cat in $subCategories.Keys) { $stats[$cat] = 0 }
$stats["Errors"] = 0

# Get all files in Images folder (not in subfolders)
Write-Host "`nScanning for image files..." -ForegroundColor Cyan
$allFiles = Get-ChildItem -Path $imagesDir -File -ErrorAction SilentlyContinue
Write-Host "Found $($allFiles.Count) files to process" -ForegroundColor Cyan

$processed = 0
$batchSize = 1000

foreach ($file in $allFiles) {
    $processed++
    if ($processed % $batchSize -eq 0) {
        Write-Host "  Progress: $processed / $($allFiles.Count)" -ForegroundColor Gray
    }

    $fileName = $file.Name.ToLower()
    $category = "Other"

    # Determine category based on filename patterns
    foreach ($subCat in $subCategories.Keys) {
        if ($subCat -eq "Other") { continue }
        foreach ($pattern in $subCategories[$subCat]) {
            if ($fileName -like $pattern.ToLower()) {
                $category = $subCat
                break
            }
        }
        if ($category -ne "Other") { break }
    }

    $targetDir = Join-Path $imagesDir $category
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

Write-Host "`n========== IMAGE SUBCATEGORIZATION COMPLETE (I:) ==========" -ForegroundColor Green
Write-Host "Files processed: $processed" -ForegroundColor Cyan
foreach ($cat in $subCategories.Keys) {
    if ($stats[$cat] -gt 0) {
        Write-Host "  ${cat}: $($stats[$cat]) files" -ForegroundColor Green
    }
}
if ($stats["Errors"] -gt 0) {
    Write-Host "  Errors: $($stats["Errors"])" -ForegroundColor Red
}
Write-Host "=====================================================" -ForegroundColor Green