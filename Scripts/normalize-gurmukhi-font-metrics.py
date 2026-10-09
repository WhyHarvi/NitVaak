#!/usr/bin/env python3
"""Normalize the line height of NitVaak's bundled Gurmukhi fonts.

The upstream fonts declare very different line boxes (Tiro 1.0em up to Baloo
Paaji 1.77em). Widgets fit Gurbani to the largest size whose line boxes fit, so
a loose line box made text needlessly small and airy. This sets each font's
ascent/descent to the ink of its Gurmukhi characters plus a small clearance,
giving every typeface the same rhythm without lines colliding. Glyphs are not
touched. All four fonts are OFL-licensed without Reserved Font Names, which
permits this modification.

Idempotent. Requires fontTools:  python3 -m pip install fonttools
Usage:                           Scripts/normalize-gurmukhi-font-metrics.py
"""

from pathlib import Path

from fontTools.pens.boundsPen import BoundsPen
from fontTools.ttLib import TTFont

FONTS_DIR = Path(__file__).resolve().parent.parent / "NitVaak" / "Resources" / "Fonts"
FONTS = [
    "NotoSerifGurmukhi-Variable.ttf",
    "TiroGurmukhi-Regular.ttf",
    "BalooPaaji2-Variable.ttf",
    "MuktaMahee-Medium.ttf",
]
# Font units of clearance kept beyond the tallest and deepest Gurmukhi ink.
TOP_CLEARANCE = 20
BOTTOM_CLEARANCE = 30
GURMUKHI = list(range(0x0A00, 0x0A80)) + [0x0964, 0x0965]


def gurmukhi_ink(font: TTFont) -> tuple[float, float]:
    glyphs = font.getGlyphSet()
    cmap = font.getBestCmap()
    lows, highs = [], []
    for codepoint in GURMUKHI:
        name = cmap.get(codepoint)
        if name is None:
            continue
        pen = BoundsPen(glyphs)
        glyphs[name].draw(pen)
        if pen.bounds:
            lows.append(pen.bounds[1])
            highs.append(pen.bounds[3])
    return min(lows), max(highs)


def normalize(path: Path) -> None:
    font = TTFont(path)
    low, high = gurmukhi_ink(font)
    ascent = round(high) + TOP_CLEARANCE
    descent = round(low) - BOTTOM_CLEARANCE
    hhea, os2 = font["hhea"], font["OS/2"]
    before = (hhea.ascent - hhea.descent + hhea.lineGap) / font["head"].unitsPerEm
    hhea.ascent, hhea.descent, hhea.lineGap = ascent, descent, 0
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = ascent, descent, 0
    font.save(path)
    after = (ascent - descent) / font["head"].unitsPerEm
    print(f"{path.name}: ascent {ascent}, descent {descent} (line {before:.2f}em -> {after:.2f}em)")


if __name__ == "__main__":
    for name in FONTS:
        normalize(FONTS_DIR / name)
