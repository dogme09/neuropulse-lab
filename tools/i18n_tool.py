#!/usr/bin/env python3
"""
NeuroPulse Lab (Kuralgames) — Extensible Localization Utility.

Usage:
  python3 tools/i18n_tool.py check
      Validates every assets/i18n/*.json against assets/i18n/en.json
      (key parity + {placeholder} token parity).

  python3 tools/i18n_tool.py scaffold <iso_code>
      Scaffolds assets/i18n/<iso_code>.json from en.json for fast translation.
"""

import json
import re
import sys
from pathlib import Path

I18N_DIR = Path(__file__).resolve().parent.parent / "assets" / "i18n"
BASE_FILE = I18N_DIR / "en.json"
PLACEHOLDER_RE = re.compile(r"\{[a-zA-Z0-9_]+\}")


def load_json(path: Path) -> dict[str, str]:
    with path.open("r", encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict):
        raise ValueError(f"{path.name} must be a flat JSON object.")
    return {str(k): str(v) for k, v in data.items()}


def cmd_check() -> int:
    base = load_json(BASE_FILE)
    base_keys = set(base.keys())
    errors = 0

    for path in sorted(I18N_DIR.glob("*.json")):
        if path == BASE_FILE:
            continue
        loc = load_json(path)
        loc_keys = set(loc.keys())
        missing = sorted(base_keys - loc_keys)
        extra = sorted(loc_keys - base_keys)

        if missing:
            errors += len(missing)
            print(f"[ERROR] {path.name}: {len(missing)} missing key(s): {missing[:10]}")
        if extra:
            errors += len(extra)
            print(f"[ERROR] {path.name}: {len(extra)} extra key(s): {extra[:10]}")

        for key in sorted(base_keys & loc_keys):
            base_tokens = set(PLACEHOLDER_RE.findall(base[key]))
            loc_tokens = set(PLACEHOLDER_RE.findall(loc[key]))
            if base_tokens != loc_tokens:
                errors += 1
                print(
                    f"[ERROR] {path.name} key '{key}': placeholder mismatch "
                    f"(en={sorted(base_tokens)} vs {path.stem}={sorted(loc_tokens)})"
                )

        if not missing and not extra:
            print(f"[OK] {path.name}: {len(loc)} keys verified against en.json.")

    if errors == 0:
        print(f"All localization files passed ({len(base)} canonical English keys).")
        return 0
    print(f"Found {errors} localization issue(s).")
    return 1


def cmd_scaffold(code: str) -> int:
    code = code.strip().lower()
    if not re.fullmatch(r"[a-z]{2,3}", code):
        print("Error: language code must be a 2-3 letter ISO code (e.g. de, es, fr, ar).")
        return 1
    target = I18N_DIR / f"{code}.json"
    if target.exists():
        print(f"Error: {target} already exists.")
        return 1
    base = load_json(BASE_FILE)
    with target.open("w", encoding="utf-8") as f:
        json.dump(base, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Created {target} ({len(base)} keys copied from English base).")
    print("Next step: register it in lib/l10n/app_localizations.dart inside SupportedLanguage.all:")
    print(f"  SupportedLanguage(code: '{code}', nativeName: '<Native Name>', flagLabel: '{code.upper()}'),")
    return 0


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    cmd = sys.argv[1]
    if cmd == "check":
        return cmd_check()
    if cmd == "scaffold" and len(sys.argv) == 3:
        return cmd_scaffold(sys.argv[2])
    print(__doc__)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
