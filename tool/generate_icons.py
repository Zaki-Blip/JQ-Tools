"""Membuat ikon launcher placeholder JQ' Tools.

Jalankan dari root proyek:
    python tool/generate_icons.py

Hasil:
    assets/icon/icon.png            1024x1024, latar biru #2563EB + huruf putih
    assets/icon/icon_foreground.png 1024x1024 transparan, logo di tengah (~60%)
    assets/icon/icon_monochrome.png 1024x1024 transparan, siluet putih

Ganti ketiga file itu dengan logo asli (ukuran sama), lalu jalankan:
    dart run flutter_launcher_icons
"""

from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw, ImageFont

CANVAS = 1024
BLUE = (37, 99, 235, 255)  # #2563EB
WHITE = (255, 255, 255, 255)
TEXT = "JQ'"

FONT_CANDIDATES = [
    r"C:\Windows\Fonts\arialbd.ttf",
    r"C:\Windows\Fonts\seguisb.ttf",
    r"C:\Windows\Fonts\calibrib.ttf",
    r"C:\Windows\Fonts\bahnschrift.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
]


def _load_font(size: int) -> ImageFont.FreeTypeFont:
    for path in FONT_CANDIDATES:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    raise SystemExit(
        "Font tebal tidak ditemukan. Pasang Arial/Segoe UI Bold, atau ubah "
        "FONT_CANDIDATES di tool/generate_icons.py."
    )


def _fit_font(target_width: int) -> ImageFont.FreeTypeFont:
    """Cari ukuran font terbesar yang lebarnya tidak melewati target."""
    size = CANVAS
    while size > 8:
        font = _load_font(size)
        left, _, right, _ = font.getbbox(TEXT)
        if right - left <= target_width:
            return font
        size -= 4
    return _load_font(8)


def _draw_logo(
    image: Image.Image,
    *,
    color: tuple[int, int, int, int],
    target_width: int,
) -> None:
    font = _fit_font(target_width)
    draw = ImageDraw.Draw(image)
    # anchor "mm" = titik tengah horizontal & vertikal.
    draw.text((CANVAS / 2, CANVAS / 2), TEXT, font=font, fill=color, anchor="mm")


def main() -> int:
    out_dir = os.path.join("assets", "icon")
    os.makedirs(out_dir, exist_ok=True)

    # 1. Ikon legacy / iOS-style: latar penuh biru.
    icon = Image.new("RGBA", (CANVAS, CANVAS), BLUE)
    _draw_logo(icon, color=WHITE, target_width=int(CANVAS * 0.62))
    icon.save(os.path.join(out_dir, "icon.png"))

    # 2. Adaptive foreground: transparan, logo di 60% kanvas (safe zone).
    foreground = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    _draw_logo(foreground, color=WHITE, target_width=int(CANVAS * 0.60))
    foreground.save(os.path.join(out_dir, "icon_foreground.png"))

    # 3. Monochrome: siluet putih transparan, diwarnai sistem.
    monochrome = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    _draw_logo(monochrome, color=WHITE, target_width=int(CANVAS * 0.60))
    monochrome.save(os.path.join(out_dir, "icon_monochrome.png"))

    for name in ("icon.png", "icon_foreground.png", "icon_monochrome.png"):
        path = os.path.join(out_dir, name)
        print(f"{path} ({os.path.getsize(path)} bytes)")
    print("Selesai. Jalankan: dart run flutter_launcher_icons")
    return 0


if __name__ == "__main__":
    sys.exit(main())
