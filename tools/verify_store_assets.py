#!/usr/bin/env python3
"""Verify export icon paths exist, match expected sizes, and App Store icon is RGB."""

from __future__ import annotations

import re
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]

EXPECTED = {
    "res://assets/ui/icon.png": ((256, 256), None),
    "res://assets/store/ios_app_store_icon_1024.png": ((1024, 1024), "RGB"),
    "res://assets/store/ios/icon_1024x1024.png": ((1024, 1024), "RGB"),
    "res://assets/store/ios/app_store_1024x1024.png": ((1024, 1024), "RGB"),
    "res://assets/store/ios/iphone_180x180.png": ((180, 180), "RGB"),
    "res://assets/store/ios/iphone_120x120.png": ((120, 120), "RGB"),
    "res://assets/store/ios/ipad_167x167.png": ((167, 167), "RGB"),
    "res://assets/store/ios/ipad_152x152.png": ((152, 152), "RGB"),
    "res://assets/store/ios/ios_128x128.png": ((128, 128), "RGB"),
    "res://assets/store/ios/ios_136x136.png": ((136, 136), "RGB"),
    "res://assets/store/ios/ios_192x192.png": ((192, 192), "RGB"),
    "res://assets/store/ios/settings_58x58.png": ((58, 58), "RGB"),
    "res://assets/store/ios/settings_87x87.png": ((87, 87), "RGB"),
    "res://assets/store/ios/notification_40x40.png": ((40, 40), "RGB"),
    "res://assets/store/ios/notification_60x60.png": ((60, 60), "RGB"),
    "res://assets/store/ios/notification_76x76.png": ((76, 76), "RGB"),
    "res://assets/store/ios/notification_114x114.png": ((114, 114), "RGB"),
    "res://assets/store/ios/spotlight_80x80.png": ((80, 80), "RGB"),
    "res://assets/store/ios/spotlight_120x120.png": ((120, 120), "RGB"),
    "res://assets/store/android_play_icon_512.png": ((512, 512), None),
    "res://assets/store/android/launcher_192.png": ((192, 192), None),
    "res://assets/store/android_adaptive_foreground.png": ((432, 432), "RGBA"),
    "res://assets/store/android_adaptive_background.png": ((432, 432), "RGB"),
    "res://assets/store/android/adaptive_monochrome_432.png": ((432, 432), "RGBA"),
    "res://assets/store/google_play_feature_graphic_1024x500.png": ((1024, 500), "RGB"),
}


def res_to_path(res_path: str) -> Path:
    if not res_path.startswith("res://"):
        raise ValueError(res_path)
    return ROOT / res_path[len("res://") :]


def collect_preset_paths() -> list[str]:
    text = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    found = re.findall(r'=\s*"(res://[^"]+\.png)"', text)
    project = (ROOT / "project.godot").read_text(encoding="utf-8")
    found += re.findall(r'config/icon="(res://[^"]+)"', project)
    return found


def main() -> int:
    errors: list[str] = []
    paths = collect_preset_paths()
    if not paths:
        errors.append("no icon paths found in export_presets.cfg / project.godot")

    for res_path in paths:
        disk = res_to_path(res_path)
        if not disk.is_file():
            errors.append(f"missing {res_path}")
            continue
        with Image.open(disk) as im:
            expected = EXPECTED.get(res_path)
            if expected:
                size, mode = expected
                if im.size != size:
                    errors.append(f"{res_path} size {im.size} != {size}")
                if mode and im.mode != mode:
                    errors.append(f"{res_path} mode {im.mode} != {mode}")
            print(f"OK  {res_path}  {im.size}  {im.mode}")

    for res_path, (size, mode) in EXPECTED.items():
        disk = res_to_path(res_path)
        if not disk.is_file():
            errors.append(f"missing required {res_path}")
            continue
        with Image.open(disk) as im:
            if im.size != size:
                errors.append(f"{res_path} size {im.size} != {size}")
            if mode and im.mode != mode:
                errors.append(f"{res_path} mode {im.mode} != {mode}")

    master = ROOT / "assets" / "store" / "ios_app_store_icon_1024.png"
    with Image.open(master) as im:
        if im.mode != "RGB":
            errors.append(f"App Store icon mode is {im.mode}, expected RGB with no alpha")
        if "A" in im.mode:
            errors.append("App Store icon has an alpha channel")
        if im.size != (1024, 1024):
            errors.append(f"App Store icon size {im.size}")
        print(f"OK  App Store master  {im.size}  {im.mode}")

    feature = ROOT / "assets" / "store" / "google_play_feature_graphic_1024x500.png"
    with Image.open(feature) as im:
        if im.size != (1024, 500) or im.mode != "RGB":
            errors.append(f"feature graphic {im.size} {im.mode}")
        print(f"OK  feature graphic  {im.size}  {im.mode}")

    if errors:
        print("FAILED")
        for err in errors:
            print(" ", err)
        return 1
    print("All store icon checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
