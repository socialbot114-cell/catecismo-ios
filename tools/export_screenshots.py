#!/usr/bin/env python3
"""Exports the screenshots of an .xcresult bundle using the names given by the UI tests."""
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

result, destination = Path(sys.argv[1]), Path(sys.argv[2])
destination.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory() as folder:
    root = Path(folder)
    subprocess.run(["xcrun", "xcresulttool", "export", "attachments", "--path", str(result), "--output-path", folder], check=True)
    for test in json.loads((root / "manifest.json").read_text(encoding="utf-8")):
        for attachment in test.get("attachments", []):
            source = root / attachment["exportedFileName"]
            stem = Path(attachment.get("suggestedHumanReadableName", source.name)).stem
            stem = re.sub(r"_\d+_[0-9A-Fa-f-]+$", "", stem)
            # Screenshots, plus the element trees kept when a UI test fails (Xcode adds other text files).
            suffix = source.suffix.lower()
            if suffix != ".png" and not (suffix == ".txt" and stem.startswith("failure-")):
                continue
            # Artifact uploads reject quotes and other punctuation in file names.
            stem = re.sub(r"[^\w.-]+", "-", stem)
            shutil.copy2(source, destination / f"{stem}{source.suffix}")
print(f"{len(list(destination.glob('*.png')))} screenshots in {destination}")
