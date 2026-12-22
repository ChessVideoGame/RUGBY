#!/usr/bin/env python3
"""Generate Rugby Rivals store icons from the 1024×1024 master.

Default workflow (owner edits the master, then regenerates every size):

    python3 tools/generate_icons.py

Redraw the original procedural master, then regenerate sizes:

    python3 tools/generate_icons.py --redraw-master
"""

from __future__ import annotations

import argparse
import math
import os
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
STORE = ROOT / "assets" / "store"
UI = ROOT / "assets" / "ui"
IOS_DIR = STORE / "ios"
ANDROID_DIR = STORE / "android"

MASTER = STORE / "ios_app_store_icon_1024.png"
FEATURE = STORE / "google_play_feature_graphic_1024x500.png"
PLAY_ICON = STORE / "android_play_icon_512.png"
ADAPTIVE_FG = STORE / "android_adaptive_foreground.png"
ADAPTIVE_BG = STORE / "android_adaptive_background.png"
ADAPTIVE_MONO = ANDROID_DIR / "adaptive_monochrome_432.png"
LAUNCHER_192 = ANDROID_DIR / "launcher_192.png"
PROJECT_ICON = UI / "icon.png"

BG = (10, 74, 48)
BG_DEEP = (6, 42, 30)
PITCH = (18, 112, 72)
GOLD = (232, 184, 72)
CREAM = (255, 236, 210)
BALL = (196, 92, 42)
BALL_DARK = (148, 62, 28)
WHITE = (244, 246, 248)

IOS_SIZES = {
    "icon_1024x1024": 1024,
    "app_store_1024x1024": 1024,
    "iphone_180x180": 180,
    "iphone_120x120": 120,
    "ipad_167x167": 167,
    "ipad_152x152": 152,
    "ios_128x128": 128,
    "ios_136x136": 136,
    "ios_192x192": 192,
    "settings_58x58": 58,
    "settings_87x87": 87,
    "notification_40x40": 40,
    "notification_60x60": 60,
    "notification_76x76": 76,
    "notification_114x114": 114,
    "spotlight_80x80": 80,
    "spotlight_120x120": 120,
}


def font(size: int) -> ImageFont.ImageFont:
    for candidate in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
        "/Library/Fonts/Arial Bold.ttf",
    ):
        if os.path.exists(candidate):
            return ImageFont.truetype(candidate, size)
    return ImageFont.load_default()


def lerp(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))  # type: ignore[return-value]


def draw_master(size: int = 1024) -> Image.Image:
    """Original full-bleed Rugby Rivals icon. RGB, no alpha."""
    img = Image.new("RGB", (size, size), BG_DEEP)
    px = img.load()
    cx = cy = size / 2
    max_r = math.hypot(cx, cy)
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - cx, y - cy) / max_r
            px[x, y] = lerp(PITCH, BG_DEEP, min(1.0, d * 1.05))

    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    # Pitch hashes — original geometric marks, not a real crest.
    line = (255, 255, 255, 28)
    for i, yy in enumerate((0.18, 0.34, 0.50, 0.66, 0.82)):
        y = int(size * yy)
        width = 6 if i == 2 else 3
        d.line((int(size * 0.08), y, int(size * 0.92), y), fill=line, width=width)
    d.ellipse(
        (int(size * 0.38), int(size * 0.38), int(size * 0.62), int(size * 0.62)),
        outline=(255, 255, 255, 36),
        width=4,
    )

    # Gold ring
    ring_outer = int(size * 0.08)
    d.ellipse(
        (ring_outer, ring_outer, size - ring_outer, size - ring_outer),
        outline=GOLD + (230,),
        width=max(10, size // 64),
    )

    # Rugby ball
    ball_box = (
        int(size * 0.18),
        int(size * 0.30),
        int(size * 0.82),
        int(size * 0.70),
    )
    d.ellipse(ball_box, fill=BALL_DARK + (255,))
    inset = int(size * 0.018)
    d.ellipse(
        (ball_box[0] + inset, ball_box[1] + inset, ball_box[2] - inset, ball_box[3] - inset),
        fill=BALL + (255,),
    )
    # Highlight
    d.ellipse(
        (
            int(size * 0.28),
            int(size * 0.34),
            int(size * 0.52),
            int(size * 0.48),
        ),
        fill=(232, 140, 78, 90),
    )
    # Laces
    lace = CREAM + (255,)
    mid_y = size // 2
    d.arc(
        (int(size * 0.30), int(size * 0.40), int(size * 0.70), int(size * 0.60)),
        200,
        340,
        fill=lace,
        width=max(8, size // 80),
    )
    d.line((size // 2, int(size * 0.38), size // 2, int(size * 0.62)), fill=lace, width=max(8, size // 90))
    for t in (-0.10, -0.05, 0.0, 0.05, 0.10):
        x = int(size * (0.50 + t))
        d.line((x, mid_y - int(size * 0.035), x, mid_y + int(size * 0.035)), fill=lace, width=max(5, size // 140))

    img = Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")
    draw = ImageDraw.Draw(img)
    rr_font = font(int(size * 0.16))
    title_font = font(int(size * 0.075))
    draw.text((size // 2, int(size * 0.18)), "RR", font=rr_font, fill=WHITE, anchor="mm")
    draw.text((size // 2, int(size * 0.84)), "RIVALS", font=title_font, fill=GOLD, anchor="mm")
    return img


def save_rgb(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    rgb = img.convert("RGB")
    rgb.save(path, "PNG")
    print(f"wrote {path.relative_to(ROOT)} {rgb.size} {rgb.mode}")


def save_rgba(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    rgba = img.convert("RGBA")
    rgba.save(path, "PNG")
    print(f"wrote {path.relative_to(ROOT)} {rgba.size} {rgba.mode}")


def resize_rgb(master: Image.Image, size: int) -> Image.Image:
    return master.convert("RGB").resize((size, size), Image.Resampling.LANCZOS)


def make_adaptive_background(master: Image.Image) -> Image.Image:
    sample = master.convert("RGB").resize((1, 1), Image.Resampling.BOX).getpixel((0, 0))
    # Prefer the deep brand green sampled from the master corners.
    corner = master.convert("RGB").getpixel((8, 8))
    color = corner if isinstance(corner, tuple) else sample
    img = Image.new("RGB", (432, 432), color[:3])
    return img


def make_adaptive_foreground(master: Image.Image) -> Image.Image:
    """Place the master art inside Android's 66% safe zone on a 432 canvas."""
    canvas = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    safe = 288  # 66% of 432
    art = master.convert("RGBA").resize((safe, safe), Image.Resampling.LANCZOS)
    # Knock out near-background so the adaptive background shows through corners.
    pixels = art.load()
    bg = master.convert("RGB").getpixel((8, 8))
    for y in range(safe):
        for x in range(safe):
            r, g, b, a = pixels[x, y]
            dist = abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2])
            # Keep ball, type, and gold ring; fade the outer pitch fill.
            nx = (x / (safe - 1) - 0.5) * 2
            ny = (y / (safe - 1) - 0.5) * 2
            radial = math.hypot(nx, ny)
            if radial > 0.92 and dist < 70:
                pixels[x, y] = (r, g, b, 0)
            elif radial > 0.80 and dist < 48:
                fade = int(255 * max(0.0, (0.92 - radial) / 0.12))
                pixels[x, y] = (r, g, b, min(a, fade))
    offset = (432 - safe) // 2
    canvas.paste(art, (offset, offset), art)
    return canvas


def make_monochrome(foreground: Image.Image, bg: tuple[int, int, int]) -> Image.Image:
    fg = foreground.convert("RGBA")
    mono = Image.new("RGBA", fg.size, (0, 0, 0, 0))
    src = fg.load()
    dst = mono.load()
    for y in range(fg.size[1]):
        for x in range(fg.size[0]):
            r, g, b, a = src[x, y]
            if a < 16:
                continue
            dist = abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2])
            # Drop pitch fill so the themed icon keeps ball, ring, and type.
            if dist < 90 and g > r and g > b:
                continue
            dst[x, y] = (255, 255, 255, a)
    return mono.filter(ImageFilter.SMOOTH)


def draw_feature_graphic(master: Image.Image) -> Image.Image:
    w, h = 1024, 500
    img = Image.new("RGB", (w, h), BG_DEEP)
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        color = lerp(PITCH, BG_DEEP, t * 0.85)
        for x in range(w):
            px[x, y] = color
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    for i, yy in enumerate((70, 160, 250, 340, 430)):
        d.line((40, yy, 984, yy), fill=(255, 255, 255, 30 if i != 2 else 50), width=3 if i != 2 else 5)
    d.ellipse((392, 130, 632, 370), outline=(255, 255, 255, 40), width=4)
    img = Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")

    icon = master.convert("RGB").resize((320, 320), Image.Resampling.LANCZOS)
    plate = Image.new("RGB", (336, 336), GOLD)
    img.paste(plate, (48, 82))
    img.paste(icon, (56, 90))

    draw = ImageDraw.Draw(img)
    draw.text((420, 168), "RUGBY RIVALS", font=font(58), fill=WHITE, anchor="lm")
    draw.text((420, 248), "Women's  ·  Men's  ·  Mixed", font=font(30), fill=GOLD, anchor="lm")
    draw.text((420, 314), "Call the play. Win the ruck. Score.", font=font(26), fill=CREAM, anchor="lm")
    return img


def generate_from_master(master: Image.Image, rebuild_feature: bool) -> None:
    STORE.mkdir(parents=True, exist_ok=True)
    IOS_DIR.mkdir(parents=True, exist_ok=True)
    ANDROID_DIR.mkdir(parents=True, exist_ok=True)
    UI.mkdir(parents=True, exist_ok=True)

    save_rgb(master, MASTER)
    for name, size in IOS_SIZES.items():
        save_rgb(resize_rgb(master, size), IOS_DIR / f"{name}.png")

    save_rgb(resize_rgb(master, 512), PLAY_ICON)
    save_rgb(resize_rgb(master, 192), LAUNCHER_192)
    save_rgb(resize_rgb(master, 256), PROJECT_ICON)
    save_rgb(make_adaptive_background(master), ADAPTIVE_BG)

    foreground = make_adaptive_foreground(master)
    save_rgba(foreground, ADAPTIVE_FG)
    bg = master.convert("RGB").getpixel((master.size[0] // 2, 24))
    save_rgba(make_monochrome(foreground, bg[:3]), ADAPTIVE_MONO)

    if rebuild_feature or not FEATURE.exists():
        save_rgb(draw_feature_graphic(master), FEATURE)


def main() -> None:
    parser = argparse.ArgumentParser(description="Regenerate Rugby Rivals store icons.")
    parser.add_argument(
        "--redraw-master",
        action="store_true",
        help="Redraw the original 1024×1024 master before regenerating sizes.",
    )
    parser.add_argument(
        "--keep-feature",
        action="store_true",
        help="Do not rebuild the Google Play feature graphic.",
    )
    args = parser.parse_args()

    STORE.mkdir(parents=True, exist_ok=True)
    if args.redraw_master or not MASTER.exists():
        master = draw_master(1024)
        save_rgb(master, MASTER)
    else:
        master = Image.open(MASTER)
        if master.size != (1024, 1024):
            raise SystemExit(f"{MASTER} must be 1024×1024, got {master.size}")
        master = master.convert("RGB")
        save_rgb(master, MASTER)

    generate_from_master(master, rebuild_feature=not args.keep_feature)


if __name__ == "__main__":
    main()
