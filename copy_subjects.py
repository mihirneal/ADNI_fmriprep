#!/usr/bin/env python3
import json
import subprocess
from pathlib import Path

# Read the batch2.json file
json_path = Path("batch3.json")
with open(json_path, 'r') as f:
    data = json.load(f)

# Extract subject IDs
subjects = list(data["subjects"].keys())
print(f"Found {len(subjects)} subjects to copy")

# Define source and destination
source_base = Path("/teamspace/r2_connections/medarc/fmri-fm/datasets/ADNI_local")
dest_base = Path("/teamspace/studios/this_studio/ADNI_local")

# Create destination directory if it doesn't exist
dest_base.mkdir(parents=True, exist_ok=True)

# Copy each subject using rsync
copied = 0
missing = 0
skipped = 0

for subject in subjects:
    source_path = source_base / subject
    dest_path = dest_base / subject
    
    if not source_path.exists():
        print(f"Warning: {subject} not found in source directory")
        missing += 1
        continue
    
    if dest_path.exists():
        print(f"Skipping {subject} (already exists)")
        skipped += 1
        continue
    
    print(f"Copying {subject}...")
    print(f"  Source: {source_path}")
    print(f"  Destination: {dest_path}")
    try:
        # Use rsync with archive mode (preserves permissions, timestamps, etc.)
        # and verbose output with progress
        result = subprocess.run(
            ["rsync", "-avv", "--progress", "--human-readable", str(source_path) + "/", str(dest_path) + "/"],
            capture_output=False,  # Show output in real-time
            text=True,
            check=True
        )
        print(f"  ✓ Successfully copied {subject}")
        copied += 1
    except subprocess.CalledProcessError as e:
        print(f"Error copying {subject}: {e}")
        print(f"  stderr: {e.stderr}")
        missing += 1

print(f"\nSummary:")
print(f"  Successfully copied: {copied}")
print(f"  Already existed (skipped): {skipped}")
print(f"  Missing/Errors: {missing}")
print(f"  Total subjects: {len(subjects)}")

