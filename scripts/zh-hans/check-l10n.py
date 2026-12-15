#!/usr/bin/env python3
"""Validate Compositor's Simplified Chinese (zh-Hans) String Catalogs and detect newly added untranslated strings.

Usage:
  python3 scripts/zh-hans/check-l10n.py
  python3 scripts/zh-hans/check-l10n.py --stringsdata-dir path/to/Objects-normal/arm64
"""

import argparse
import glob
import json
import os
import re
import sys

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CATALOG_PATH = os.path.join(REPO_ROOT, "Compositor", "Localizable.xcstrings")
INFOPLIST_CATALOG_PATH = os.path.join(REPO_ROOT, "Compositor", "InfoPlist.xcstrings")
SOURCE_ROOT = os.path.join(REPO_ROOT, "Compositor")

SPEC_RE = re.compile(r"%(?:\d+\$)?(?:lld|ld|lu|llu|d|i|u|f|g|@|%)")
NON_TRANSLATABLE_RE = re.compile(
    r"^(\s*|%|×|·|°|#|—|\.\.\.|%\d*\$?[d@]|%lld|%@|%lld%%|%lld × %lld px|%lld°  %lld|"
    r"px|in|cm|mm|ms|s|R|G|B|X|Y|W|H|RGB|CMYK|HSL|sRGB|PNG|JPEG|WebP|TIFF|PDF|GIF|EXR|PSD|"
    r"ASCII|ChatGPT|Claude|Claude Code|Compositor|100%)$"
)


def normalize_specs(text: str) -> list[str]:
    raw = SPEC_RE.findall(text)
    return sorted(re.sub(r"%\d+\$", "%", item) for item in raw)


def validate_catalog(path: str) -> dict[str, str]:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)

    strings = data.get("strings", {})
    errors = []
    zh_map: dict[str, str] = {}

    for key, entry in strings.items():
        zh = entry.get("localizations", {}).get("zh-Hans", {}).get("stringUnit", {}).get("value")
        if not isinstance(zh, str) or not zh.strip():
            errors.append(f"Empty or missing zh-Hans translation for key: {key!r}")
            continue
        ks = normalize_specs(key)
        vs = normalize_specs(zh)
        if ks != vs:
            errors.append(f"Format specifier mismatch for {key!r} -> {zh!r} ({ks} vs {vs})")
        if ("\n" in key) != ("\n" in zh):
            errors.append(f"Newline mismatch for {key!r} -> {zh!r}")
        zh_map[key] = zh

    if errors:
        print(f"ERROR in {os.path.relpath(path, REPO_ROOT)} ({len(errors)} issues):", file=sys.stderr)
        for err in errors[:30]:
            print(f"  - {err}", file=sys.stderr)
        sys.exit(1)

    print(f"OK {os.path.relpath(path, REPO_ROOT)}: {len(zh_map)} zh-Hans entries validated.")
    return zh_map


def scan_source_l_calls() -> set[str]:
    found = set()
    for path in sorted(glob.glob(os.path.join(SOURCE_ROOT, "**", "*.swift"), recursive=True)):
        with open(path, encoding="utf-8") as f:
            text = f.read()
        for m in re.finditer(r'\bL\(\s*"([^"\\\n]*(?:\\.[^"\\\n]*)*)"', text):
            key = m.group(1).replace('\\"', '"').replace("\\n", "\n")
            if "\\(" not in key and not NON_TRANSLATABLE_RE.match(key):
                found.add(key)
    return found


def scan_stringsdata(stringsdata_dir: str) -> set[str]:
    found = set()
    for path in sorted(glob.glob(os.path.join(stringsdata_dir, "*.stringsdata"))):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        for _, entries in data.get("tables", {}).items():
            for entry in entries:
                key = entry.get("key")
                if key and not NON_TRANSLATABLE_RE.match(key):
                    found.add(key)
    return found


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate zh-Hans localization for Compositor.")
    parser.add_argument(
        "--stringsdata-dir",
        help="Optional Objects-normal/arm64 directory to check compiler-extracted SwiftUI keys.",
    )
    parser.add_argument(
        "--warn-only",
        action="store_true",
        help="Report missing keys as warnings instead of failing with exit code 1.",
    )
    args = parser.parse_args()

    zh_map = validate_catalog(CATALOG_PATH)
    validate_catalog(INFOPLIST_CATALOG_PATH)

    missing_l = sorted(k for k in scan_source_l_calls() if k not in zh_map)
    missing_swiftui = []
    if args.stringsdata_dir:
        missing_swiftui = sorted(k for k in scan_stringsdata(args.stringsdata_dir) if k not in zh_map)

    if missing_l:
        print(f"\nMissing L(...) keys in Localizable.xcstrings ({len(missing_l)}):")
        for k in missing_l:
            print(f"  - {k!r}")

    if missing_swiftui:
        print(f"\nMissing SwiftUI .stringsdata keys in Localizable.xcstrings ({len(missing_swiftui)}):")
        for k in missing_swiftui:
            print(f"  - {k!r}")

    if (missing_l or missing_swiftui) and not args.warn_only:
        return 1

    print("All localization checks passed (0 missing keys).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
