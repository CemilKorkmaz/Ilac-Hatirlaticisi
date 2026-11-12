#!/usr/bin/env python3
"""Turns the raw app renders into Play Store phone screenshots (1080 × 1920).

Each raw file from store/play/screenshots/raw/ (made by the "Store
screenshots" workflow) is placed in a simple phone frame under a caption.

Usage:
    pip install pillow
    python3 tool/screenshots/compose.py <folder with Inter_800ExtraBold.ttf>

The Inter font files ship in the npm package @expo-google-fonts/inter
(800ExtraBold/Inter_800ExtraBold.ttf).
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent.parent
RAW = ROOT / "store/play/screenshots/raw"
OUT = ROOT / "store/play/screenshots"

W, H = 1080, 1920
SCREEN_W, SCREEN_H = 760, 1480
BEZEL = 16
SCREEN_RADIUS = 52
SCREEN_X = (W - SCREEN_W) // 2
SCREEN_Y = H - SCREEN_H - 64
CAPTION_SIZE = 62
CAPTION_LINE = 78

BLUE = ((18, 142, 255), (4, 90, 212))
NIGHT = ((28, 36, 64), (8, 10, 22))

# (raw name, background, caption per language)
SHOTS = [
    ("today", BLUE, {
        "tr": "Bugünkü dozlarınız\ntek ekranda",
        "en": "Today's doses\nat a glance",
    }),
    ("meds", BLUE, {
        "tr": "Tüm ilaç ve vitaminleriniz\nbir arada",
        "en": "All your medicines\nand vitamins in one place",
    }),
    ("form", BLUE, {
        "tr": "Saatleri ve günleri\nsiz belirleyin",
        "en": "Set your own\ntimes and days",
    }),
    ("today_dark", NIGHT, {
        "tr": "Gece kullanımı için\nkoyu mod",
        "en": "Dark mode\nfor night-time use",
    }),
    ("settings", BLUE, {
        "tr": "Dil, tema ve saat biçimi\nsizin seçiminiz",
        "en": "Your language, theme\nand time format",
    }),
]


def background(colors: tuple[tuple[int, int, int], tuple[int, int, int]]) -> Image.Image:
    top, bottom = colors
    mid = tuple((a + b) // 2 for a, b in zip(top, bottom))
    small = Image.new("RGB", (2, 2))
    small.putpixel((0, 0), top)
    small.putpixel((1, 0), mid)
    small.putpixel((0, 1), mid)
    small.putpixel((1, 1), bottom)
    image = small.resize((W, H), Image.BICUBIC).convert("RGBA")
    deco = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(deco)
    draw.ellipse([520, -360, 1320, 440], fill=(255, 255, 255, 18))
    draw.ellipse([-380, 1180, 320, 1880], fill=(255, 255, 255, 12))
    return Image.alpha_composite(image, deco)


def phone(raw: Image.Image) -> Image.Image:
    """Raw screen with rounded corners inside a dark bezel (RGBA)."""
    scale = 3  # supersample the rounded shapes
    outer_w, outer_h = SCREEN_W + 2 * BEZEL, SCREEN_H + 2 * BEZEL
    body = Image.new("RGBA", (outer_w * scale, outer_h * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(body)
    radius = (SCREEN_RADIUS + BEZEL) * scale
    draw.rounded_rectangle(
        [0, 0, outer_w * scale - 1, outer_h * scale - 1],
        radius=radius, fill=(58, 62, 72, 255),
    )
    inset = 3 * scale
    draw.rounded_rectangle(
        [inset, inset, outer_w * scale - 1 - inset, outer_h * scale - 1 - inset],
        radius=radius - inset, fill=(14, 15, 19, 255),
    )
    body = body.resize((outer_w, outer_h), Image.LANCZOS)

    mask = Image.new("L", (SCREEN_W * scale, SCREEN_H * scale), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, SCREEN_W * scale - 1, SCREEN_H * scale - 1],
        radius=SCREEN_RADIUS * scale, fill=255,
    )
    mask = mask.resize((SCREEN_W, SCREEN_H), Image.LANCZOS)
    body.paste(raw.convert("RGB"), (BEZEL, BEZEL), mask)
    return body


def compose(raw_path: Path, colors, caption: str, font: ImageFont.FreeTypeFont) -> Image.Image:
    raw = Image.open(raw_path)
    if raw.size != (SCREEN_W, SCREEN_H):
        raise SystemExit(f"{raw_path.name}: expected {SCREEN_W}x{SCREEN_H}, got {raw.size}")
    image = background(colors)

    device = phone(raw)
    x, y = SCREEN_X - BEZEL, SCREEN_Y - BEZEL
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    alpha = device.split()[3].point(lambda a: a * 110 // 255)
    shadow.paste((0, 20, 60, 255), (x, y + 26), alpha)
    image = Image.alpha_composite(image, shadow.filter(ImageFilter.GaussianBlur(34)))
    image.alpha_composite(device, (x, y))

    draw = ImageDraw.Draw(image)
    lines = caption.split("\n")
    block = CAPTION_LINE * len(lines)
    top = (y - block) // 2 + 4
    for index, line in enumerate(lines):
        width = draw.textlength(line, font=font)
        if width > W - 96:
            raise SystemExit(f"caption too wide ({width:.0f}px): {line!r}")
        draw.text(((W - width) / 2, top + index * CAPTION_LINE), line, font=font, fill="white")
    return image.convert("RGB")


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 1
    font_file = next(Path(sys.argv[1]).rglob("Inter_800ExtraBold.ttf"), None)
    if font_file is None:
        print(f"Inter_800ExtraBold.ttf not found under {sys.argv[1]}")
        return 1
    font = ImageFont.truetype(str(font_file), CAPTION_SIZE)

    for lang in ("tr", "en"):
        for number, (name, colors, captions) in enumerate(SHOTS, start=1):
            out = OUT / f"{lang}-{number}-{name.replace('_', '-')}.png"
            compose(RAW / f"{lang}_{name}.png", colors, captions[lang], font).save(out, optimize=True)
            size = Image.open(out).size
            print(f"{out.relative_to(ROOT)}  {size[0]}x{size[1]}  {out.stat().st_size // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
