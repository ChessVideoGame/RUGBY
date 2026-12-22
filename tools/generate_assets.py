#!/usr/bin/env python3
"""Generate original transparent 2D sprites, UI, crests, and procedural WAV SFX."""

from __future__ import annotations

import math
import os
import struct
import wave
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"
UI = ROOT / "assets" / "ui"
AUDIO = ROOT / "assets" / "audio"
CRESTS = ROOT / "assets" / "crests"

for folder in (SPRITES, UI, AUDIO, CRESTS):
    folder.mkdir(parents=True, exist_ok=True)


def font(size: int) -> ImageFont.ImageFont:
    for candidate in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    ):
        if os.path.exists(candidate):
            return ImageFont.truetype(candidate, size)
    return ImageFont.load_default()


def new_canvas(w: int, h: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def save(img: Image.Image, path: Path) -> None:
    img.save(path, "PNG")
    print(f"wrote {path.relative_to(ROOT)}")


def draw_player(gender: str, pose: str, skin: tuple[int, int, int], hair: tuple[int, int, int]) -> Image.Image:
    img, d = new_canvas(96, 128)
    cx, cy = 48, 70

    # Ground shadow
    d.ellipse((22, 108, 74, 124), fill=(0, 0, 0, 70))

    female = gender == "female"
    body_w = 22 if female else 26
    hip_w = 20 if female else 22

    # Legs
    leg_spread = 10 if pose == "run" else 7
    if pose == "sprint":
        d.polygon([(cx - 8, 86), (cx - 18, 112), (cx - 10, 114), (cx - 2, 88)], fill=skin + (255,))
        d.polygon([(cx + 6, 86), (cx + 20, 108), (cx + 12, 114), (cx + 2, 88)], fill=skin + (255,))
    elif pose == "tackle":
        d.polygon([(cx - 6, 84), (cx - 22, 104), (cx - 14, 110), (cx, 90)], fill=skin + (255,))
        d.polygon([(cx + 4, 84), (cx + 24, 100), (cx + 16, 108), (cx + 2, 90)], fill=skin + (255,))
    else:
        d.rounded_rectangle((cx - leg_spread - 6, 86, cx - leg_spread + 4, 116), 4, fill=skin + (255,))
        d.rounded_rectangle((cx + leg_spread - 4, 86, cx + leg_spread + 6, 116), 4, fill=skin + (255,))

    # Boots
    boot = (28, 32, 40, 255)
    d.ellipse((cx - 22, 110, cx - 8, 120), fill=boot)
    d.ellipse((cx + 8, 110, cx + 24, 120), fill=boot)

    # Shorts (white base, tinted in-engine)
    d.rounded_rectangle((cx - hip_w, 78, cx + hip_w, 96), 6, fill=(236, 236, 240, 255))

    # Jersey torso (white base so team color can modulate)
    if pose == "tackle":
        d.polygon(
            [(cx - body_w - 4, 48), (cx + body_w + 10, 56), (cx + body_w, 86), (cx - body_w - 8, 80)],
            fill=(248, 248, 252, 255),
        )
    else:
        d.rounded_rectangle((cx - body_w, 46, cx + body_w, 86), 10, fill=(248, 248, 252, 255))

    # Jersey accent stripe
    d.rectangle((cx - body_w + 2, 62, cx + body_w - 2, 68), fill=(210, 214, 224, 255))

    # Arms
    arm = skin + (255,)
    if pose == "sprint":
        d.polygon([(cx - body_w, 52), (cx - body_w - 16, 40), (cx - body_w - 10, 36), (cx - body_w + 2, 50)], fill=arm)
        d.polygon([(cx + body_w, 54), (cx + body_w + 14, 72), (cx + body_w + 8, 76), (cx + body_w - 2, 58)], fill=arm)
    elif pose == "tackle":
        d.polygon([(cx - body_w, 54), (cx - body_w - 18, 70), (cx - body_w - 10, 76), (cx - body_w + 4, 60)], fill=arm)
        d.polygon([(cx + body_w, 52), (cx + body_w + 20, 44), (cx + body_w + 16, 38), (cx + body_w - 2, 50)], fill=arm)
    elif pose == "pass":
        d.polygon([(cx + body_w - 2, 54), (cx + body_w + 22, 48), (cx + body_w + 20, 42), (cx + body_w - 4, 50)], fill=arm)
        d.ellipse((cx + body_w + 16, 40, cx + body_w + 28, 52), fill=arm)
        d.polygon([(cx - body_w, 54), (cx - body_w - 12, 70), (cx - body_w - 6, 74), (cx - body_w + 4, 58)], fill=arm)
    else:
        d.rounded_rectangle((cx - body_w - 10, 50, cx - body_w + 2, 78), 5, fill=arm)
        d.rounded_rectangle((cx + body_w - 2, 50, cx + body_w + 10, 78), 5, fill=arm)

    # Neck + head
    d.rectangle((cx - 5, 40, cx + 5, 50), fill=skin + (255,))
    d.ellipse((cx - 14, 16, cx + 14, 46), fill=skin + (255,))

    # Hair silhouettes — distinct female / male reads
    if female:
        d.ellipse((cx - 16, 12, cx + 16, 36), fill=hair + (255,))
        d.pieslice((cx - 16, 18, cx + 16, 50), 200, 340, fill=skin + (255,))
        # Ponytail / bun options by pose hash
        if pose in ("run", "pass"):
            d.ellipse((cx + 8, 22, cx + 24, 48), fill=hair + (255,))
            d.ellipse((cx + 12, 40, cx + 22, 58), fill=hair + (255,))
        else:
            d.ellipse((cx - 8, 8, cx + 8, 22), fill=hair + (255,))
            d.polygon([(cx - 14, 28), (cx - 20, 50), (cx - 10, 46)], fill=hair + (255,))
            d.polygon([(cx + 14, 28), (cx + 20, 50), (cx + 10, 46)], fill=hair + (255,))
    else:
        d.ellipse((cx - 15, 12, cx + 15, 34), fill=hair + (255,))
        d.pieslice((cx - 15, 18, cx + 15, 48), 200, 340, fill=skin + (255,))
        d.rectangle((cx - 15, 22, cx + 15, 28), fill=hair + (255,))

    # Simple face marks
    d.ellipse((cx - 7, 28, cx - 3, 32), fill=(40, 32, 28, 255))
    d.ellipse((cx + 3, 28, cx + 7, 32), fill=(40, 32, 28, 255))

    return img.filter(ImageFilter.SMOOTH)


def draw_ball() -> Image.Image:
    img, d = new_canvas(48, 32)
    d.ellipse((2, 4, 46, 28), fill=(196, 92, 42, 255))
    d.ellipse((6, 7, 42, 25), fill=(214, 112, 52, 255))
    d.arc((10, 8, 38, 24), 200, 340, fill=(255, 230, 200, 255), width=2)
    d.line((24, 8, 24, 24), fill=(255, 236, 210, 255), width=2)
    d.line((18, 12, 30, 12), fill=(255, 236, 210, 255), width=1)
    d.line((18, 20, 30, 20), fill=(255, 236, 210, 255), width=1)
    return img


def draw_shadow() -> Image.Image:
    img, d = new_canvas(64, 24)
    d.ellipse((2, 4, 62, 20), fill=(0, 0, 0, 90))
    return img.filter(ImageFilter.GaussianBlur(1.2))


def draw_posts() -> Image.Image:
    img, d = new_canvas(64, 96)
    d.rectangle((10, 28, 16, 92), fill=(236, 236, 240, 255))
    d.rectangle((48, 28, 54, 92), fill=(236, 236, 240, 255))
    d.rectangle((10, 28, 54, 34), fill=(236, 236, 240, 255))
    d.rectangle((30, 34, 34, 92), fill=(220, 220, 226, 255))
    return img


def draw_icon() -> Image.Image:
    img, d = new_canvas(256, 256)
    d.rounded_rectangle((8, 8, 248, 248), 48, fill=(12, 78, 52, 255))
    d.rounded_rectangle((20, 20, 236, 236), 40, fill=(18, 112, 72, 255))
    d.ellipse((48, 88, 208, 168), fill=(196, 92, 42, 255))
    d.arc((70, 100, 186, 156), 200, 340, fill=(255, 230, 200, 255), width=6)
    d.line((128, 96, 128, 160), fill=(255, 236, 210, 255), width=5)
    d.text((128, 48), "RR", font=font(42), fill=(244, 244, 248, 255), anchor="mm")
    d.text((128, 204), "RIVALS", font=font(28), fill=(244, 244, 248, 255), anchor="mm")
    return img


def draw_panel() -> Image.Image:
    img, d = new_canvas(64, 64)
    d.rounded_rectangle((0, 0, 63, 63), 12, fill=(10, 18, 28, 220))
    d.rounded_rectangle((2, 2, 61, 61), 10, outline=(80, 200, 140, 180), width=2)
    return img


def draw_button() -> Image.Image:
    img, d = new_canvas(128, 48)
    d.rounded_rectangle((0, 0, 127, 47), 12, fill=(22, 140, 92, 255))
    d.rounded_rectangle((2, 2, 125, 36), 10, fill=(36, 168, 112, 255))
    return img


def draw_crest(style: str) -> Image.Image:
    img, d = new_canvas(128, 128)
    primary = (18, 112, 72, 255)
    secondary = (244, 244, 248, 255)
    accent = (232, 176, 64, 255)
    if style == "shield":
        d.polygon([(64, 8), (116, 28), (108, 88), (64, 120), (20, 88), (12, 28)], fill=primary)
        d.polygon([(64, 20), (102, 34), (96, 82), (64, 108), (32, 82), (26, 34)], fill=secondary)
        d.polygon([(64, 36), (86, 64), (64, 92), (42, 64)], fill=accent)
    elif style == "circle":
        d.ellipse((8, 8, 120, 120), fill=primary)
        d.ellipse((22, 22, 106, 106), fill=secondary)
        d.ellipse((44, 44, 84, 84), fill=accent)
    elif style == "chevron":
        d.rounded_rectangle((12, 12, 116, 116), 16, fill=primary)
        d.polygon([(24, 40), (64, 78), (104, 40), (104, 58), (64, 96), (24, 58)], fill=accent)
        d.polygon([(24, 64), (64, 102), (104, 64), (104, 78), (64, 116), (24, 78)], fill=secondary)
    else:
        d.ellipse((8, 8, 120, 120), fill=primary)
        pts = []
        for i in range(10):
            ang = math.radians(-90 + i * 36)
            r = 46 if i % 2 == 0 else 20
            pts.append((64 + r * math.cos(ang), 64 + r * math.sin(ang)))
        d.polygon(pts, fill=accent)
        d.ellipse((52, 52, 76, 76), fill=secondary)
    return img


def write_wav(path: Path, samples: list[float], rate: int = 22050) -> None:
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(rate)
        frames = b"".join(struct.pack("<h", max(-32767, min(32767, int(s * 32767)))) for s in samples)
        wf.writeframes(frames)
    print(f"wrote {path.relative_to(ROOT)}")


def env_tone(freq: float, dur: float, vol: float = 0.4, rate: int = 22050, decay: float = 4.0) -> list[float]:
    n = int(rate * dur)
    out = []
    for i in range(n):
        t = i / rate
        e = math.exp(-decay * t) * vol
        out.append(math.sin(2 * math.pi * freq * t) * e)
    return out


def noise_burst(dur: float, vol: float = 0.35, rate: int = 22050, decay: float = 8.0) -> list[float]:
    n = int(rate * dur)
    x = 1.0
    out = []
    for i in range(n):
        x = (x * 57.3 + 13.7) % 1.0
        t = i / rate
        out.append((x * 2 - 1) * vol * math.exp(-decay * t))
    return out


def mix(*tracks: list[float]) -> list[float]:
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    peak = max(0.001, max(abs(v) for v in out))
    if peak > 0.95:
        out = [v * 0.95 / peak for v in out]
    return out


def whistle() -> list[float]:
    a = env_tone(2100, 0.18, 0.35, decay=2.0)
    b = env_tone(2400, 0.22, 0.28, decay=2.4)
    return mix(a, [0.0] * 800 + b)


def tackle() -> list[float]:
    return mix(noise_burst(0.22, 0.5, decay=10), env_tone(90, 0.2, 0.45, decay=9))


def pass_whoosh() -> list[float]:
    n = int(22050 * 0.18)
    out = []
    x = 0.3
    for i in range(n):
        x = (x * 41.7 + 7.1) % 1.0
        t = i / n
        out.append((x * 2 - 1) * 0.28 * math.sin(math.pi * t))
    return out


def crowd() -> list[float]:
    n = int(22050 * 0.8)
    out = []
    x = 0.11
    for i in range(n):
        x = (x * 19.3 + 3.7) % 1.0
        t = i / 22050
        swell = math.sin(math.pi * min(1.0, t / 0.8))
        out.append((x * 2 - 1) * 0.18 * swell)
    return out


def try_horn() -> list[float]:
    return mix(
        env_tone(392, 0.45, 0.28, decay=1.6),
        env_tone(523, 0.45, 0.22, decay=1.6),
        env_tone(659, 0.5, 0.18, decay=1.4),
    )


def kick() -> list[float]:
    return mix(env_tone(140, 0.16, 0.5, decay=12), noise_burst(0.08, 0.25, decay=18))


def ruck() -> list[float]:
    return mix(noise_burst(0.12, 0.3, decay=14), env_tone(180, 0.1, 0.25, decay=16))


def penalty() -> list[float]:
    return mix(env_tone(880, 0.12, 0.3, decay=6), [0.0] * 1400 + env_tone(660, 0.16, 0.28, decay=6))


def main() -> None:
    skins = [(232, 196, 164), (196, 142, 98), (120, 78, 52), (244, 214, 186)]
    hairs_f = [(42, 28, 22), (92, 54, 28), (28, 28, 32), (168, 112, 48)]
    hairs_m = [(32, 24, 20), (70, 46, 28), (24, 24, 28), (140, 96, 40)]
    poses = ("idle", "run", "sprint", "pass", "tackle")

    for pose in poses:
        save(draw_player("female", pose, skins[0], hairs_f[0]), SPRITES / f"player_female_{pose}.png")
        save(draw_player("male", pose, skins[1], hairs_m[0]), SPRITES / f"player_male_{pose}.png")

    # Extra hair/skin variants for roster variety
    for i, (skin, hair) in enumerate(zip(skins, hairs_f)):
        save(draw_player("female", "run", skin, hair), SPRITES / f"player_female_var{i}.png")
    for i, (skin, hair) in enumerate(zip(skins, hairs_m)):
        save(draw_player("male", "run", skin, hair), SPRITES / f"player_male_var{i}.png")

    save(draw_ball(), SPRITES / "ball.png")
    save(draw_shadow(), SPRITES / "shadow.png")
    save(draw_posts(), SPRITES / "posts.png")
    store_master = ROOT / "assets" / "store" / "ios_app_store_icon_1024.png"
    if store_master.exists():
        Image.open(store_master).convert("RGBA").resize((256, 256), Image.Resampling.LANCZOS).save(UI / "icon.png", "PNG")
        print(f"wrote {UI.relative_to(ROOT) / 'icon.png'} from store master")
    else:
        save(draw_icon(), UI / "icon.png")
    save(draw_panel(), UI / "panel.png")
    save(draw_button(), UI / "button.png")
    for style in ("shield", "circle", "chevron", "star"):
        save(draw_crest(style), CRESTS / f"crest_{style}.png")

    write_wav(AUDIO / "whistle.wav", whistle())
    write_wav(AUDIO / "tackle.wav", tackle())
    write_wav(AUDIO / "pass.wav", pass_whoosh())
    write_wav(AUDIO / "crowd.wav", crowd())
    write_wav(AUDIO / "try_horn.wav", try_horn())
    write_wav(AUDIO / "kick.wav", kick())
    write_wav(AUDIO / "ruck.wav", ruck())
    write_wav(AUDIO / "penalty.wav", penalty())


if __name__ == "__main__":
    main()
