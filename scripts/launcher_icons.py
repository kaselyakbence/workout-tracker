"""Regenerate the legacy launcher PNGs (mipmap-*dpi/ic_launcher*.png).

The adaptive icons (mipmap-anydpi-v26) are the real ones on Android 8+;
these PNGs are the fallback. Each is a circle in the theme's tile colour
with the barbell glyph, drawn like the vector foreground (108 dp canvas,
glyph group scaled 1.6 around the centre; the PNG shows the central 72 dp).
Colours: ICON-9 (light-mode primaries, white glyph) and ICON-10 (Neon:
lime, dark glyph). Keep them equal to values/ic_launcher_background.xml
and drawable/ic_launcher_foreground*.xml.

    python -I scripts/launcher_icons.py
"""

from pathlib import Path

from PIL import Image, ImageDraw

RES = Path(__file__).resolve().parent.parent / "android/app/src/main/res"
THEMES = {  # file suffix: (tile, glyph)
    "": ("#2457E6", "#FFFFFF"),  # Cobalt
    "_blush": ("#D6336C", "#FFFFFF"),
    "_forest": ("#1B6B47", "#FFFFFF"),
    "_neon": ("#C8F25C", "#0E0F11"),
}
DENSITIES = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
# The glyph in its 24-unit space: the vector's path data.
LINES = [((3, 9), (3, 15)), ((7, 6), (7, 18)), ((17, 6), (17, 18)),
         ((21, 9), (21, 15)), ((7, 12), (17, 12))]
STROKE = 2.2
SUPER = 8


def render(size: int, tile: str, glyph: str) -> Image.Image:
    big = size * SUPER
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, big - 1, big - 1), fill=tile)
    unit = big / 72 * 1.6  # pixels per glyph unit
    off = big / 2 - 12 * unit
    w = STROKE * unit

    def pt(p):
        return (off + p[0] * unit, off + p[1] * unit)

    for a, b in LINES:
        d.line([pt(a), pt(b)], fill=glyph, width=round(w))
        for c in (a, b):  # round caps
            x, y = pt(c)
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=glyph)
    return im.resize((size, size), Image.LANCZOS)


def main() -> None:
    for density, size in DENSITIES.items():
        for suffix, (tile, glyph) in THEMES.items():
            out = RES / f"mipmap-{density}" / f"ic_launcher{suffix}.png"
            render(size, tile, glyph).save(out, optimize=True)
            print(out.relative_to(RES))


if __name__ == "__main__":
    main()
