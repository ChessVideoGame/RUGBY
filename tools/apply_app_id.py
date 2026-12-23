#!/usr/bin/env python3
"""Write the provisional or final application id into export presets.

Swap the id in one step:

    echo com.example.finalid > branding/app_id.txt
    python3 tools/apply_app_id.py
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP_ID_FILE = ROOT / "branding" / "app_id.txt"
PRESETS = ROOT / "export_presets.cfg"
BRANDING_GD = ROOT / "scripts" / "branding.gd"


def main() -> int:
    app_id = APP_ID_FILE.read_text(encoding="utf-8").strip()
    if not re.fullmatch(r"[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+", app_id):
        print(f"invalid application id: {app_id!r}", file=sys.stderr)
        return 1

    presets = PRESETS.read_text(encoding="utf-8")
    presets, n_ios = re.subn(
        r'application/bundle_identifier="[^"]*"',
        f'application/bundle_identifier="{app_id}"',
        presets,
        count=1,
    )
    presets, n_android = re.subn(
        r'package/unique_name="[^"]*"',
        f'package/unique_name="{app_id}"',
        presets,
        count=1,
    )
    if n_ios != 1 or n_android != 1:
        print("could not update both iOS and Android ids in export_presets.cfg", file=sys.stderr)
        return 1
    PRESETS.write_text(presets, encoding="utf-8")

    branding = BRANDING_GD.read_text(encoding="utf-8")
    branding, n_gd = re.subn(
        r'const BUNDLE_ID := "[^"]*"',
        f'const BUNDLE_ID := "{app_id}"',
        branding,
        count=1,
    )
    if n_gd != 1:
        print("could not update BUNDLE_ID in scripts/branding.gd", file=sys.stderr)
        return 1
    BRANDING_GD.write_text(branding, encoding="utf-8")
    print(f"application id set to {app_id}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
