import os
import shutil
from pathlib import Path
from collections import defaultdict

downloads = Path(os.path.expanduser("~/Downloads"))

# Define the organization structure
folders = {
    "01-Active-Work/FBDP-KDI-Projects": [],
    "01-Active-Work/Election-Training": [],
    "01-Active-Work/Minister-Collector": [],
    "02-Software-Installers/Windows-Apps": [],
    "02-Software-Installers/Android-Tools": [],
    "02-Software-Installers/Archives": [],
    "03-Media/Photos": [],
    "03-Media/WhatsApp-Exports": [],
    "03-Media/AI-Generated": [],
    "04-Archive/Extracted-Projects": [],
    "04-Archive/Old-Versions": [],
    "05-Code-Scripts": [],
    "06-To-Review": [],
}

# Categorization rules
def categorize_file(filepath):
    name = filepath.name.lower()
    ext = filepath.suffix.lower()

    # Government/Official - FBDP, KDI, Tiruvarur, etc.
    gov_keywords = ['fbdp', 'kdi', 'tiruvarur', 'kottur', 'thiruthuraipoondi', 'utuo', 'csr',
                    'mgnregs', 'panchayat', 'collector', 'minister', 'sector', 'grievance',
                    'audit', 'reconciliation', 'cfs', 'dpo', 'handbook', 'vision_2030',
                    'bap', 'pai', 'rd projects', 'focus block', 'rectification']

    # Election/Training videos
    election_keywords = ['polling', 'presiding', 'mockpoll', 'seal', 'form17c', 'diary',
                         'cast_postal', 'election', '720p', '1080p', '480p', 'mock poll',
                         'seal_control', 'paper_seal', 'zonal_officer']

    # Installers
    if ext in ['.exe', '.msi', '.bat', '.msixbundle']:
        if any(kw in name for kw in ['miflash', 'mi_phone', 'android', 'adb', 'unlock']):
            return "02-Software-Installers/Android-Tools"
        return "02-Software-Installers/Windows-Apps"

    # Archives
    if ext in ['.zip']:
        if any(kw in name for kw in ['miflash', 'mi_phone', 'android', 'adb', 'unlock']):
            return "02-Software-Installers/Archives"
        return "04-Archive/Extracted-Projects"

    # Election/Training
    if any(kw in name for kw in election_keywords):
        return "01-Active-Work/Election-Training"

    # Government docs
    if any(kw in name for kw in gov_keywords):
        if any(kw in name for kw in ['minister', 'collector', 'meeting', 'conference', 'review']):
            return "01-Active-Work/Minister-Collector"
        return "01-Active-Work/FBDP-KDI-Projects"

    # WhatsApp
    if 'whatsapp' in name:
        return "03-Media/WhatsApp-Exports"

    # AI Generated
    if any(kw in name for kw in ['gemini', 'chatgpt', 'cyberpunk', 'ai-ppt', 'ai generated']):
        return "03-Media/AI-Generated"

    # Images/Photos
    if ext in ['.jpg', '.jpeg', '.png', '.svg']:
        return "03-Media/Photos"

    # Code/Scripts
    if ext in ['.py', '.tsx', '.html', '.md', '.txt', '.js', '.json']:
        return "05-Code-Scripts"

    # Default to review
    return "06-To-Review"

# Get all files (not directories)
files = [f for f in downloads.iterdir() if f.is_file()]

# Categorize
categorized = defaultdict(list)
for f in files:
    cat = categorize_file(f)
    categorized[cat].append(f)

# Print plan
print("=== ORGANIZATION PLAN ===")
total_moves = 0
for cat, file_list in categorized.items():
    if file_list:
        size_mb = sum(f.stat().st_size for f in file_list) / (1024*1024)
        print(f"\n{cat}/ ({len(file_list)} files, {size_mb:.1f} MB)")
        for f in file_list[:5]:
            print(f"  -> {f.name}")
        if len(file_list) > 5:
            print(f"  ... and {len(file_list) - 5} more")
        total_moves += len(file_list)

print(f"\nTotal files to move: {total_moves}")

# Create directories
print("\n=== CREATING DIRECTORIES ===")
for folder in folders.keys():
    folder_path = downloads / folder
    folder_path.mkdir(parents=True, exist_ok=True)
    print(f"Created: {folder}")

# Move files
print("\n=== MOVING FILES ===")
moved = 0
errors = []
for cat, file_list in categorized.items():
    dest = downloads / cat
    for f in file_list:
        try:
            dest_path = dest / f.name
            # Handle name conflicts
            counter = 1
            original_dest = dest_path
            while dest_path.exists():
                stem = original_dest.stem
                suffix = original_dest.suffix
                dest_path = dest / f"{stem}_{counter}{suffix}"
                counter += 1
            shutil.move(str(f), str(dest_path))
            moved += 1
            if moved % 20 == 0:
                print(f"  Moved {moved} files...")
        except Exception as e:
            errors.append((f.name, str(e)))

print(f"\n=== COMPLETE ===")
print(f"Successfully moved: {moved} files")
if errors:
    print(f"Errors ({len(errors)}):")
    for name, err in errors:
        print(f"  {name}: {err}")

# Show final structure
print("\n=== FINAL STRUCTURE ===")
for folder in sorted(folders.keys()):
    folder_path = downloads / folder
    if folder_path.exists():
        count = len([f for f in folder_path.iterdir() if f.is_file()])
        if count > 0:
            print(f"  {folder}/: {count} files")

# Check for remaining files in root
remaining = [f for f in downloads.iterdir() if f.is_file()]
if remaining:
    print(f"\nRemaining in root: {len(remaining)} files")
    for f in remaining[:10]:
        print(f"  {f.name}")
    if len(remaining) > 10:
        print(f"  ... and {len(remaining) - 10} more")