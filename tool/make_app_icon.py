#!/usr/bin/env python3
"""Sinh assets/icon/app_icon.png — nguồn cho `flutter_launcher_icons`.

Glyph lấy thẳng từ MaterialIcons-Regular.otf của Flutter SDK và cùng codepoint
với `AppLogo` trong app, nên icon trên Dock và logo trong thanh điều hướng là
**một hình** chứ không phải hai bản vẽ tay lệch nhau.

Chạy lại khi đổi màu thương hiệu hoặc glyph:
    python3 tool/make_app_icon.py && dart run flutter_launcher_icons
"""

import os
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SIZE = 1024
# Lề giống app_icon.png của me-truyen-chu (bbox 40..985) để hai app đứng cạnh
# nhau trong Dock trông cùng cỡ.
MARGIN = 40
SUPERSAMPLE = 4

# Trùng AppBrand.colors trong lib/theme/tokens.dart.
BRAND = [(0x5C, 0x7C, 0xF0), (0x2F, 0x5B, 0xEA), (0x35, 0x50, 0xC8)]

# Icons.collections_bookmark_rounded — trùng AppLogo.
GLYPH = 0xF656
GLYPH_RATIO = 0.52

OUT = Path(__file__).resolve().parent.parent / "assets/icon/app_icon.png"


def flutter_root() -> Path:
    env = os.environ.get("FLUTTER_ROOT")
    if env:
        return Path(env)
    which = subprocess.run(
        ["which", "flutter"], capture_output=True, text=True, check=True
    ).stdout.strip()
    return Path(which).resolve().parent.parent


def lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def gradient(size):
    """Chuyển màu chéo topLeft -> bottomRight qua 3 chặng của bảng thương hiệu."""
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            if t <= 0.5:
                pixels[x, y] = lerp(BRAND[0], BRAND[1], t * 2)
            else:
                pixels[x, y] = lerp(BRAND[1], BRAND[2], (t - 0.5) * 2)
    return image


def rounded_mask(size, margin, radius):
    """Mặt nạ bo góc, vẽ lớn rồi thu nhỏ để cạnh mượt."""
    big = size * SUPERSAMPLE
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [margin * SUPERSAMPLE, margin * SUPERSAMPLE,
         big - margin * SUPERSAMPLE - 1, big - margin * SUPERSAMPLE - 1],
        radius=radius * SUPERSAMPLE,
        fill=255,
    )
    return mask.resize((size, size), Image.LANCZOS)


def sheen(size, margin, radius):
    """Vệt sáng chéo góc trên — cùng ý đồ 'kính bóng' như AppLogo.

    Trả về kênh alpha của lớp trắng phủ lên, đã cắt theo mặt nạ bo góc để
    không loang ra ngoài hình.
    """
    layer = Image.new("L", (size, size), 0)
    pixels = layer.load()
    for y in range(size):
        for x in range(size):
            t = 1 - (x + y) / (2 * (size - 1))
            pixels[x, y] = round(90 * t * t)
    return Image.composite(
        layer, Image.new("L", (size, size), 0), rounded_mask(size, margin, radius)
    )


def glyph_layer(size, font_path):
    layer = Image.new("L", (size, size), 0)
    font = ImageFont.truetype(str(font_path), round(size * GLYPH_RATIO))
    draw = ImageDraw.Draw(layer)
    left, top, right, bottom = draw.textbbox((0, 0), chr(GLYPH), font=font)
    draw.text(
        ((size - (right - left)) / 2 - left, (size - (bottom - top)) / 2 - top),
        chr(GLYPH),
        font=font,
        fill=255,
    )
    return layer


def main():
    font_path = (
        flutter_root()
        / "bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf"
    )
    if not font_path.exists():
        raise SystemExit(f"Không thấy font Material Icons: {font_path}")

    radius = round((SIZE - 2 * MARGIN) * 0.225)
    icon = gradient(SIZE).convert("RGBA")
    icon.putalpha(rounded_mask(SIZE, MARGIN, radius))
    icon = Image.alpha_composite(
        icon, Image.merge("RGBA", (
            Image.new("L", (SIZE, SIZE), 255),
        ) * 3 + (sheen(SIZE, MARGIN, radius),))
    )
    icon.paste((255, 255, 255, 255), (0, 0), glyph_layer(SIZE, font_path))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    icon.save(OUT)
    print(f"Đã ghi {OUT} ({icon.size[0]}x{icon.size[1]})")


if __name__ == "__main__":
    main()
