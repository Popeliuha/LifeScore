#!/usr/bin/env python3
"""Checks LifeScore/Strings/*.json against the code.

- every tr("key") in the code exists in every language;
- every language has the same keys;
- format placeholders (%@, %lld, %1$@…) match between languages;
- keys that nothing uses are listed (a warning, not an error).

Run from the repo root: python3 scripts/check-strings.py
"""
import glob, json, re, sys

ROOT = "LifeScore"
tables = {path.split("/")[-1][:-5]: json.load(open(path, encoding="utf-8"))
          for path in sorted(glob.glob(f"{ROOT}/Strings/*.json"))}
code = "".join(open(p, encoding="utf-8").read() for p in glob.glob(f"{ROOT}/**/*.swift", recursive=True))

used = set(re.findall(r'\btr\(\s*"([^"]+)"', code))
# Keys picked at runtime (plurals): any "a.b" literal that is a known key counts as used.
literals = set(re.findall(r'"([a-zA-Z]+(?:\.[a-zA-Z]+)+)"', code))

errors = []
base = tables.get("uk", {})
for lang, table in tables.items():
    for key in sorted(used - table.keys()):
        errors.append(f"{lang}: missing key {key}")
    for key in sorted(base.keys() - table.keys()):
        errors.append(f"{lang}: missing key {key} (in uk.json)")
    for key in sorted(table.keys() - base.keys()):
        errors.append(f"{lang}: extra key {key} (not in uk.json)")

placeholder = re.compile(r"%(?:\d+\$)?(?:@|lld|ld|d)")
for key, text in base.items():
    for lang, table in tables.items():
        if key in table and sorted(placeholder.findall(text)) != sorted(placeholder.findall(table[key])):
            errors.append(f"{lang}: placeholders differ for {key}")

unused = sorted(base.keys() - used - literals)
for key in unused:
    print(f"warning: unused key {key}")
for line in errors:
    print(f"error: {line}")
print(f"{len(base)} keys, {len(tables)} languages, {len(errors)} errors")
sys.exit(1 if errors else 0)
