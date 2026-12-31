#!/usr/bin/env python3
"""Checks the store texts against the length limits written in their headings, and the pictures against the store rules."""
import re
import struct
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
store = root / "docs/store"
errors = []

for title, limit, body in re.findall(r"### ([^\n]+?) \((\d+)[^)]*\)\n```text\n(.*?)\n```", (store / "store-metadata.md").read_text("utf-8"), re.S):
    print(f"{len(body):5}/{limit:<5} {title}")
    if len(body) > int(limit):
        errors.append(f"{title}: {len(body)} characters, limit {limit}")

SIZES = {"app-store/iphone-6.3": (1206, 2622), "app-store/iphone-6.9": (1320, 2868), "app-store/ipad-13": (2064, 2752), "play/phone": (1080, 1920), "play/tablet": (1600, 2560)}
for folder, size in SIZES.items():
    for lang in ("tr", "en"):
        files = sorted((store / "screenshots" / folder / lang).glob("*.png"))
        if not 2 <= len(files) <= 8:
            errors.append(f"{folder}/{lang}: {len(files)} pictures")
        for file in files:
            head = file.read_bytes()[:26]
            if struct.unpack(">II", head[16:24]) != size or head[25] in (4, 6):
                errors.append(f"{file.relative_to(root)}: wrong size or has alpha")

print("\n".join(errors) or "Store texts and pictures fit the limits")
sys.exit(bool(errors))
