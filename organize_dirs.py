import os
import shutil
from pathlib import Path

downloads = Path(os.path.expanduser("~/Downloads"))

# Directories to organize
dirs = [d for d in downloads.iterdir() if d.is_dir() and not d.name.startswith("0")]

print("=== REMAINING DIRECTORIES ===")
for d in dirs:
    size = sum(f.stat().st_size for f in d.rglob("*") if f.is_file()) / (1024*1024)
    print(f"  {d.name}/ ({size:.1f} MB)")

# Categorize directories
dir_categories = {
    "01-Active-Work/FBDP-KDI-Projects": [
        "2025-26 kdi", "FBDP_Format_V_14_Individual_Appraisals",
        "bill", "cfs kit details.xlsx", "fbdp new thiruthuraipoondi.xlsx",
        "fbdp rd projects.pdf", "focus block requirement 2026-27 thiruthiraipundi.xlsx",
        "village_tamil_files", "village_tamil.xls", "panchayat list.xls"
    ],
    "01-Active-Work/Election-Training": [
        "eci"
    ],
    "01-Active-Work/Minister-Collector": [
        "Collector Conference.pdf"
    ],
    "02-Software-Installers/Android-Tools": [
        "MiFlash20220507", "mi_phone_assistant_4.2.1028.10_setup",
        "miflash_pro-en-7.3.706.21", "miflash_unlock-en-6.5.224.28"
    ],
    "02-Software-Installers/Windows-Apps": [
        "Adobe Acrobat Pro Dc 2019", "Telegram Desktop", "FSViewerSetup83.exe",
        "GeminiSetup.exe", "Claude Setup.exe", "LlamaApp-v0.14.1.msixbundle",
        "open-design-0.10.0-win-x64-setup.exe", "td-setup-win-x64-7.4.4.exe",
        "winrar-x64-723.exe", "GoogleDriveSetup.exe"
    ],
    "03-Media/WhatsApp-Exports": [
        "WhatsApp Unknown 2026-06-18 at 1.22.54 PM"
    ],
    "03-Media/Photos": [
        "YouCam Perfect-20260419T075324Z-3-001", "merlin_in_global_images_V13.0.5.0.SJOINXM_20221216.0000.00_12.0_in_33e17bb5cc"
    ],
    "04-Archive/Extracted-Projects": [
        "ashok fellow-20260930T054058Z-1-001", "awesome-claude-skills-master",
        "cleanyourtv-main", "cyberpunk-ppt-maker-main", "library-20261120T111818Z-1-001",
        "csr-20261120T074333Z-1-001", "csr-20261123T050040Z-1-001"
    ],
    "04-Archive/Old-Versions": [
        "Azhagi++ v6", "Noto_Sans_Tamil", "Vision_2030_A4_Format_files",
        "Vision_2030_Document (1)_files"
    ],
    "05-Code-Scripts": [
        "files"
    ],
    "06-To-Review": [
        "merlin_in_global_images_V13.0.5.0.SJOINXM_20221216.0000.00_12.0_in_33e17bb5cc"
    ]
}

# Move directories
print("\n=== MOVING DIRECTORIES ===")
for category, dir_names in dir_categories.items():
    dest = downloads / category
    dest.mkdir(parents=True, exist_ok=True)
    for dir_name in dir_names:
        src = downloads / dir_name
        if src.exists() and src.is_dir():
            try:
                dest_path = dest / dir_name
                counter = 1
                while dest_path.exists():
                    dest_path = dest / f"{dir_name}_{counter}"
                    counter += 1
                shutil.move(str(src), str(dest_path))
                print(f"  Moved: {dir_name} -> {category}/")
            except Exception as e:
                print(f"  Error moving {dir_name}: {e}")

# Check remaining
remaining = [d for d in downloads.iterdir() if d.is_dir() and not d.name.startswith("0")]
print(f"\n=== REMAINING UNCATERGORIZED DIRECTORIES ===")
for d in remaining:
    print(f"  {d.name}/")

print("\n=== FINAL STRUCTURE ===")
for folder in sorted([f for f in downloads.iterdir() if f.is_dir()]):
    count = len([f for f in folder.rglob("*") if f.is_file()])
    print(f"  {folder.name}/: {count} files")