# File Organization Prompt — Drives F:, G:, H:

## Goal
Organize all files on drives **F:**, **G:**, **H:** into a clean, hierarchical folder structure by file type with smart sub-categorization.

---

## Target Structure

### 1. Main Categories (by file extension)
```
F:/
├── Images/
├── Documents/          (PDF)
├── Presentations/      (PPT, PPTX)
├── Videos/
├── Word/               (DOC, DOCX)
├── Excel/              (XLS, XLSX, CSV)
├── Archives/           (ZIP, RAR, 7Z)
├── Executables/        (EXE, MSI, APK)
├── Audio/
└── Other/              (unrecognized extensions)
```

### 2. Images → Subfolders by Source (auto-detected)
```
Images/
├── WhatsApp/           (IMG-*-WA*, WhatsApp Image/Video)
├── Camera/             (DSC_*, IMG_*, P*_*, camera naming patterns)
├── Screenshots/        (Screenshot*, Screen Shot*, capture_*)
├── Facebook/           (FB_*, FB_IMG_*)
├── Twitter/            (twitter*, twimg*, tweet*)
├── Instagram/          (Instagram*, IG_*)
├── Telegram/           (Telegram*, tg_*)
├── Signal/             (Signal*, signal-*)
├── CameraRoll/         (YYYYMMDD_HHMMSS pattern)
├── Edited/             (*_edited, *_mod, *_copy)
└── General/            (everything else)
```

### 3. Audio → Subfolders by Format + Recordings
```
Audio/
├── MP3/
├── Recordings/         (voice memos, call recordings, audio memos, AMR, 3GA)
├── WAV/
├── AAC/                (.aac, .m4a)
├── FLAC/
├── OGG/
├── WMA/
├── OPUS/
└── Other_Audio/
```

### 4. Videos → Subfolders by Duration
```
Videos/
├── Short_Videos/       (< 1 minute)
├── Medium_Videos/      (1–5 minutes)
├── Long_Videos/        (5–30 minutes)
├── Movies/             (> 30 minutes)
└── Unknown_Duration/   (duration unreadable)
```

---

## Detection Logic

| Category | Method |
|----------|--------|
| **Image Source** | Filename regex patterns (WhatsApp `IMG-*-WA*`, Camera `DSC_*`, Screenshots `Screenshot*`, etc.) |
| **Audio Type** | Extension + filename keywords (`recording`, `voice_`, `call_`) |
| **Video Duration** | Windows Shell `System.Media.Duration` property (via COM) |

---

## Usage

### Dry Run (preview only — **recommended first**)
```powershell
powershell -ExecutionPolicy Bypass -File D:\root\Organize-Drives.ps1 -DryRun -Verbose
```
Or via batch:
```cmd
Run-Organize.bat --dry-run --verbose
```

### Actual Organization
```powershell
powershell -ExecutionPolicy Bypass -File D:\root\Organize-Drives.ps1 -Verbose
```
Or via batch:
```cmd
Run-Organize.bat --verbose
```

---

## Features
- ✅ **Non-destructive** — files are moved, not deleted
- ✅ **Collision-safe** — auto-renames duplicates (`photo.jpg` → `photo_1.jpg`)
- ✅ **Recursive** — scans all subfolders
- ✅ **Skips already-organized folders** — won't re-process `Images/`, `Videos/`, etc.
- ✅ **Progress logging** — shows every move, summary at end
- ✅ **Dry-run mode** — preview before committing

---

## Requirements
- Windows PowerShell 5.1+ (built into Windows 10/11)
- COM access for video duration (standard on Windows)
- Admin rights NOT required (unless files are in protected locations)

---

## Files Created
- `D:\root\Organize-Drives.ps1` — Main PowerShell script
- `D:\root\Run-Organize.bat` — Easy launcher with dry-run option
- `D:\root\ORGANIZATION_PROMPT.md` — This document