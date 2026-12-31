#!/usr/bin/env python3
"""Fails when Swift code uses a string that does not exist, or a string is used nowhere."""
import glob, json, pathlib, re, sys

root = pathlib.Path(__file__).resolve().parent.parent
keys = {re.sub(r'_([a-z0-9])', lambda m: m[1].upper(), k): k for k in json.load(open(root / 'shared/strings/tr.json')) if not k.startswith('infoplist_')}
swift = ''.join(pathlib.Path(f).read_text() for f in glob.glob(f'{root}/apps/ios/**/*.swift', recursive=True) if not f.endswith('/L.swift') and '/.build/' not in f)
kotlin = ''.join(pathlib.Path(f).read_text() for f in glob.glob(f'{root}/apps/android/**/src/**/*.kt', recursive=True))
used = set(re.findall(r'(?<![A-Za-z0-9_])L\.([a-z][A-Za-z0-9]*)', swift))
missing = sorted(used - set(keys))
unused = sorted(k for c, k in keys.items() if c not in used and not re.search(rf'R\.string\.{k}\b', kotlin))
if missing or unused:
    sys.exit(f'Missing: {missing}\nUnused: {unused}')
print(f'{len(keys)} strings, all used')
