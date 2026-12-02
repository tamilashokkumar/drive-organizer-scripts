<#
.SYNOPSIS
    Comprehensive file organizer for drives F:, G:, H:
    Organizes by type with smart sub-categorization.
#>

param(
    [string[]]$Drives = @('F:','G:','H:'),
    [switch]$DryRun,
    [switch]$Verbose
)

# ─── CONFIG ──────────────────────────────────────────────────────────────
$TypeMap = @{
    'Images'   = @('jpg','jpeg','png','gif','bmp','tiff','tif','webp','heic','raw','cr2','nef','arw','dng','svg','ico')
    'Documents'= @('pdf')
    'Presentations' = @('ppt','pptx','pps','ppsx','odp')
    'Videos'   = @('mp4','mkv','avi','mov','wmv','flv','webm','m4v','3gp','mpeg','mpg','ts','mts','m2ts','vob')
    'Word'     = @('doc','docx','rtf','odt')
    'Excel'    = @('xls','xlsx','csv','ods','xlsb')
    'Archives' = @('zip','rar','7z','tar','gz','bz2','xz','iso')
    'Executables' = @('exe','msi','apk','appx','bat','cmd','ps1','sh')
    'Audio'    = @('mp3','wav','aac','flac','ogg','m4a','wma','opus','amr','3ga')
}

# Image source detection patterns
$ImageSources = @(
    @{ Name='WhatsApp';      Pattern='IMG-.*-WA\d+|VID-.*-WA\d+|WhatsApp Image|WhatsApp Video|WA\d+'; }
    @{ Name='Camera';        Pattern='^DSC_|^IMG_\d+|^DSC\d+|^P\d+|^IMG\d{8}_\d{6}|^_\w+\.(jpg|jpeg)$'; }
    @{ Name='Screenshot';    Pattern='Screenshot|Screen Shot|screen_|capture_|^Screenshot_'; }
    @{ Name='Facebook';      Pattern='FB_|FB_IMG_|facebook|fb_'; }
    @{ Name='Twitter';       Pattern='twitter|tweet|twimg|Twitter'; }
    @{ Name='Instagram';     Pattern='Instagram|IG_|img_\d+_\d+'; }
    @{ Name='Telegram';      Pattern='Telegram|tg_|photo_\d+_\d+'; }
    @{ Name='Signal';        Pattern='Signal|signal-'; }
    @{ Name='CameraRoll';    Pattern='^IMG_\d{8}_\d{6}$|^\d{8}_\d{6}\.(jpg|jpeg|png)$'; }
    @{ Name='Edited';        Pattern='edited|_edited|_mod|_v2|_copy'; }
)

# Video duration thresholds (seconds)
$VideoThresholds = @{
    'Short'  = 60      # < 1 minute
    'Medium' = 300     # 1-5 minutes
    'Long'   = 1800    # 5-30 minutes
    # 'Movies' = > 30 minutes
}

# ─── HELPERS ─────────────────────────────────────────────────────────────
function Write-Log {
    param([string]$Msg, [string]$Level='INFO')
    $prefix = switch($Level) { 'WARN' {'⚠ '} 'ERROR' {'❌ '} 'OK' {'✅ '} 'MOVE' {'📦 '} default {'ℹ '} }
    Write-Host "$prefix $Msg"
}

function Get-FileCategory {
    param([string]$Ext)
    $ext = $Ext.TrimStart('.').ToLower()
    foreach($cat in $TypeMap.Keys) {
        if ($TypeMap[$cat] -contains $ext) { return $cat }
    }
    return 'Other'
}

function Detect-ImageSource {
    param([string]$FileName)
    $name = $FileName.ToLower()
    foreach($src in $ImageSources) {
        if ($name -match $src.Pattern) { return $src.Name }
    }
    # Check parent folder name for clues
    return 'General'
}

function Get-VideoDuration {
    param([string]$FilePath)
    try {
        $shell = New-Object -ComObject Shell.Application
        $folder = $shell.NameSpace((Split-Path $FilePath))
        $file = $folder.ParseName((Split-Path $FilePath -Leaf))
        $durationStr = $folder.GetDetailsOf($file, 27) # Duration column
        if ($durationStr) {
            # Parse HH:MM:SS or MM:SS
            $parts = $durationStr -split ':'
            if ($parts.Count -eq 3) { return [int]$parts[0]*3600 + [int]$parts[1]*60 + [int]$parts[2] }
            if ($parts.Count -eq 2) { return [int]$parts[0]*60 + [int]$parts[1] }
        }
    } catch {}
    return $null
}

function Get-VideoCategory {
    param([int]$DurationSec)
    if ($DurationSec -lt $VideoThresholds.Short)     { return 'Short_Videos' }
    if ($DurationSec -lt $VideoThresholds.Medium)    { return 'Medium_Videos' }
    if ($DurationSec -lt $VideoThresholds.Long)      { return 'Long_Videos' }
    return 'Movies'
}

function Get-AudioCategory {
    param([string]$Ext, [string]$FileName)
    $ext = $Ext.TrimStart('.').ToLower()
    $name = $FileName.ToLower()

    if ($name -match 'recording|record|voice_|audio_|memo_|call_') { return 'Recordings' }
    switch($ext) {
        'mp3'  { return 'MP3' }
        'wav'  { return 'WAV' }
        'aac'  { return 'AAC' }
        'm4a'  { return 'AAC' }
        'flac' { return 'FLAC' }
        'ogg'  { return 'OGG' }
        'wma'  { return 'WMA' }
        'opus' { return 'OPUS' }
        'amr'  { return 'Recordings' }
        '3ga'  { return 'Recordings' }
        default { return 'Other_Audio' }
    }
}

function Ensure-Dir {
    param([string]$Path)
    if (-not (Test-Path $Path)) {
        if (-not $DryRun) { New-Item -ItemType Directory -Path $Path -Force | Out-Null }
        if ($Verbose) { Write-Log "Created directory: $Path" 'OK' }
    }
}

function Move-FileSafe {
    param([string]$Src, [string]$DestDir, [string]$FileName)
    $destPath = Join-Path $DestDir $FileName
    $counter = 1
    $originalName = $FileName
    while (Test-Path $destPath) {
        $name = [IO.Path]::GetFileNameWithoutExtension($originalName)
        $ext  = [IO.Path]::GetExtension($originalName)
        $FileName = "${name}_$counter$ext"
        $destPath = Join-Path $DestDir $FileName
        $counter++
    }
    if ($DryRun) {
        Write-Log "[DRY-RUN] Would move: $Src → $destPath" 'MOVE'
    } else {
        try {
            Move-Item -Path $Src -Destination $destPath -Force -ErrorAction Stop
            Write-Log "Moved: $FileName → $DestDir" 'MOVE'
        } catch {
            $errMsg = $_.Exception.Message
            Write-Log ("Failed to move {0}: {1}" -f $FileName, $errMsg) 'ERROR'
        }
    }
}

# ─── MAIN ────────────────────────────────────────────────────────────────
Write-Log "=== File Organizer Started ===" 'INFO'
Write-Log "Drives: $($Drives -join ', ')" 'INFO'
if ($DryRun) { Write-Log "DRY-RUN MODE - no files will be moved" 'WARN' }

$stats = @{}
$totalFiles = 0
$processed = 0

foreach($drive in $Drives) {
    if (-not (Test-Path $drive)) {
        Write-Log "Drive $drive not found, skipping" 'WARN'
        continue
    }

    Write-Log "Processing $drive..." 'INFO'

    # Get all files recursively (excluding already organized folders)
    $excludeDirs = @('Images','Documents','Presentations','Videos','Word','Excel','Archives','Executables','Audio','Other')
    $files = Get-ChildItem -Path $drive -Recurse -File -ErrorAction SilentlyContinue |
             Where-Object { $excludeDirs -notcontains $_.Directory.Name -and $_.DirectoryName -notmatch "\\$($excludeDirs -join '|')\\" }

    Write-Log "Found $($files.Count) files on $drive" 'INFO'
    $totalFiles += $files.Count

    foreach($file in $files) {
        $processed++
        if ($processed % 100 -eq 0) { Write-Log "Progress: $processed / $totalFiles" 'INFO' }

        $ext = $file.Extension
        $category = Get-FileCategory $ext
        $destRoot = Join-Path $drive $category

        try {
            switch($category) {
                'Images' {
                    $source = Detect-ImageSource $file.Name
                    $destDir = Join-Path $destRoot $source
                    Ensure-Dir $destDir
                    Move-FileSafe $file.FullName $destDir $file.Name
                    $stats["Images/$source"] = ($stats["Images/$source"] + 1)
                }

                'Audio' {
                    $audioCat = Get-AudioCategory $ext $file.Name
                    $destDir = Join-Path $destRoot $audioCat
                    Ensure-Dir $destDir
                    Move-FileSafe $file.FullName $destDir $file.Name
                    $stats["Audio/$audioCat"] = ($stats["Audio/$audioCat"] + 1)
                }

                'Videos' {
                    $duration = Get-VideoDuration $file.FullName
                    if ($duration -ne $null) {
                        $vidCat = Get-VideoCategory $duration
                        $destDir = Join-Path $destRoot $vidCat
                    } else {
                        $destDir = Join-Path $destRoot 'Unknown_Duration'
                    }
                    Ensure-Dir $destDir
                    Move-FileSafe $file.FullName $destDir $file.Name
                    $stats["Videos/$($destDir.Split('\')[-1])"] = ($stats["Videos/$($destDir.Split('\')[-1])"] + 1)
                }

                default {
                    Ensure-Dir $destRoot
                    Move-FileSafe $file.FullName $destRoot $file.Name
                    $stats[$category] = ($stats[$category] + 1)
                }
            }
        } catch {
            Write-Log "Error processing $($file.Name): $($_.Exception.Message)" 'ERROR'
        }
    }
}

# ─── SUMMARY ─────────────────────────────────────────────────────────────
Write-Log "=== Organization Complete ===" 'OK'
Write-Log "Total files processed: $processed" 'INFO'
Write-Log "" 'INFO'
Write-Log "Summary by category:" 'INFO'
$stats.GetEnumerator() | Sort-Object Name | ForEach-Object {
    Write-Log "  $($_.Name): $($_.Value)" 'INFO'
}

if ($DryRun) {
    Write-Log "" 'INFO'
    Write-Log "Run without -DryRun to perform actual moves" 'WARN'
}