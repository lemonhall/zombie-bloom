"""Large set pieces: one memorable landmark per room type.

Every piece is drawn on a 32 px grid (4x supersampled) with the castle palette,
so it sits in the same world as the tiles.
"""
from __future__ import annotations

import os

from PIL import Image, ImageDraw

OUT = r"E:\development\zombie-bloom\assets\hd\castle\setpieces"
os.makedirs(OUT, exist_ok=True)
S = 4

STONE_L = (128, 126, 136)
STONE = (96, 94, 104)
STONE_D = (62, 61, 70)
BRASS = (176, 138, 66)
BRASS_L = (222, 186, 104)
WOOD = (86, 60, 42)
WOOD_L = (120, 86, 58)
BONE = (196, 194, 178)
DARK = (40, 38, 46)


def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def save(im: Image.Image, name: str, w: int, h: int) -> None:
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    print(f"  {name:14s} {w}x{h}")


def statue() -> None:
    w, h = 48, 104
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([4 * S, 78 * S, 44 * S, 104 * S], fill=STONE_D)
    d.rectangle([2 * S, 74 * S, 46 * S, 80 * S], fill=STONE_L)
    d.rectangle([14 * S, 40 * S, 34 * S, 76 * S], fill=STONE)
    d.ellipse([16 * S, 20 * S, 32 * S, 40 * S], fill=STONE_L)
    d.rectangle([10 * S, 46 * S, 14 * S, 66 * S], fill=STONE_L)
    d.rectangle([34 * S, 46 * S, 38 * S, 66 * S], fill=STONE_L)
    d.line([24 * S, 44 * S, 24 * S, 74 * S], fill=STONE_D, width=2 * S)
    save(im, "statue", w, h)


def organ() -> None:
    w, h = 96, 104
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([8 * S, 70 * S, 88 * S, 104 * S], fill=WOOD)
    d.rectangle([10 * S, 66 * S, 86 * S, 72 * S], fill=WOOD_L)
    for i, hh in enumerate([54, 74, 92, 80, 60, 88, 70, 58]):
        x = 12 + i * 10
        d.rectangle([x * S, (66 - hh) * S, (x + 6) * S, 66 * S], fill=BRASS)
        d.rectangle([(x + 1) * S, (66 - hh) * S, (x + 2) * S, 66 * S], fill=BRASS_L)
    save(im, "organ", w, h)


def bookshelf() -> None:
    w, h = 80, 104
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([4 * S, 4 * S, 76 * S, 104 * S], fill=WOOD)
    for shelf in range(4):
        y = 12 + shelf * 22
        d.rectangle([6 * S, y * S, 74 * S, (y + 2) * S], fill=WOOD_L)
        for b in range(9):
            bx = 8 + b * 7.4
            col = [(150, 60, 60), (60, 90, 140), (140, 130, 70), (90, 120, 80)][(b + shelf) % 4]
            d.rectangle([bx * S, (y - 18) * S, (bx + 6) * S, y * S], fill=col + (255,))
    save(im, "bookshelf", w, h)


def long_table() -> None:
    w, h = 128, 48
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 12 * S, w * S, 20 * S], fill=WOOD_L)
    d.rectangle([0, 20 * S, w * S, 24 * S], fill=WOOD)
    for x in (8, 32, 56, 80, 104):
        d.rectangle([x * S, 24 * S, (x + 4) * S, 48 * S], fill=WOOD)
        d.ellipse([(x - 2) * S, 2 * S, (x + 6) * S, 12 * S], fill=BRASS_L)
        d.rectangle([(x + 1) * S, 6 * S, (x + 3) * S, 13 * S], fill=BRASS)
    save(im, "table", w, h)


def fountain() -> None:
    w, h = 96, 72
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.ellipse([2 * S, 40 * S, 94 * S, 72 * S], fill=STONE_D)
    d.ellipse([6 * S, 44 * S, 90 * S, 66 * S], fill=(46, 78, 96, 255))
    d.ellipse([14 * S, 48 * S, 82 * S, 62 * S], fill=(70, 116, 140, 255))
    d.rectangle([44 * S, 16 * S, 52 * S, 48 * S], fill=STONE)
    d.ellipse([34 * S, 8 * S, 62 * S, 24 * S], fill=STONE_L)
    for dx in (-6, 0, 6):
        d.line([(48 + dx) * S, 12 * S, (48 + dx * 2) * S, 44 * S], fill=(150, 200, 220, 200), width=S)
    save(im, "fountain", w, h)


def bell() -> None:
    w, h = 56, 80
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w * S, 6 * S], fill=STONE_D)
    d.line([28 * S, 4 * S, 28 * S, 14 * S], fill=STONE_D, width=2 * S)
    d.polygon([(10 * S, 70 * S), (46 * S, 70 * S), (38 * S, 18 * S), (18 * S, 18 * S)], fill=BRASS)
    d.polygon([(14 * S, 66 * S), (42 * S, 66 * S), (36 * S, 22 * S), (20 * S, 22 * S)], fill=BRASS_L)
    d.ellipse([24 * S, 68 * S, 32 * S, 78 * S], fill=BRASS)
    save(im, "bell", w, h)


def gear() -> None:
    w, h = 96, 96
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    cx, cy, r = 48, 48, 34
    for i in range(12):
        a = i * 30
        d.pieslice([(cx - r - 5) * S, (cy - r - 5) * S, (cx + r + 5) * S, (cy + r + 5) * S],
                   a, a + 16, fill=BRASS)
    d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], fill=BRASS)
    d.ellipse([(cx - r + 8) * S, (cy - r + 8) * S, (cx + r - 8) * S, (cy + r - 8) * S], fill=BRASS_L)
    d.ellipse([(cx - 10) * S, (cy - 10) * S, (cx + 10) * S, (cy + 10) * S], fill=DARK)
    save(im, "gear", w, h)


def throne() -> None:
    w, h = 64, 88
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([8 * S, 30 * S, 56 * S, 80 * S], fill=STONE)
    d.rectangle([4 * S, 6 * S, 60 * S, 34 * S], fill=STONE_L)
    d.polygon([(12 * S, 6 * S), (16 * S, 0), (20 * S, 6 * S)], fill=BRASS_L)
    d.polygon([(28 * S, 6 * S), (32 * S, -4), (36 * S, 6 * S)], fill=BRASS_L)
    d.polygon([(44 * S, 6 * S), (48 * S, 0), (52 * S, 6 * S)], fill=BRASS_L)
    d.rectangle([14 * S, 38 * S, 50 * S, 64 * S], fill=(120, 40, 46, 255))
    d.rectangle([10 * S, 64 * S, 54 * S, 80 * S], fill=STONE_D)
    save(im, "throne", w, h)


def mirror() -> None:
    w, h = 56, 104
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([4 * S, 6 * S, 52 * S, 104 * S], fill=BRASS)
    d.rectangle([9 * S, 12 * S, 47 * S, 100 * S], fill=(58, 68, 92, 255))
    d.polygon([(14 * S, 96 * S), (30 * S, 18 * S), (40 * S, 18 * S), (24 * S, 96 * S)],
              fill=(92, 110, 148, 180))
    save(im, "mirror", w, h)


def cage() -> None:
    w, h = 56, 72
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([4 * S, 4 * S, 52 * S, 10 * S], fill=STONE_D)
    d.line([28 * S, 0, 28 * S, 6 * S], fill=STONE_D, width=2 * S)
    for i in range(5):
        x = 8 + i * 10
        d.line([x * S, 8 * S, x * S, 70 * S], fill=STONE_D, width=2 * S)
    d.rectangle([4 * S, 64 * S, 52 * S, 72 * S], fill=STONE_D)
    d.ellipse([22 * S, 24 * S, 34 * S, 36 * S], fill=BONE)
    save(im, "cage", w, h)


def dead_tree() -> None:
    w, h = 80, 104
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([36 * S, 30 * S, 44 * S, 104 * S], fill=WOOD)
    d.line([40 * S, 60 * S, 16 * S, 34 * S], fill=WOOD, width=4 * S)
    d.line([40 * S, 48 * S, 66 * S, 26 * S], fill=WOOD, width=4 * S)
    d.line([40 * S, 74 * S, 20 * S, 56 * S], fill=WOOD, width=3 * S)
    d.line([40 * S, 34 * S, 40 * S, 8 * S], fill=WOOD, width=3 * S)
    save(im, "tree", w, h)


def banner() -> None:
    w, h = 40, 104
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([2 * S, 0, 38 * S, 5 * S], fill=BRASS)
    d.polygon([(6 * S, 5 * S), (34 * S, 5 * S), (34 * S, 88 * S), (20 * S, 78 * S), (6 * S, 88 * S)],
              fill=(110, 38, 46, 255))
    d.polygon([(12 * S, 14 * S), (28 * S, 14 * S), (20 * S, 30 * S)], fill=BRASS_L)
    d.rectangle([18 * S, 30 * S, 22 * S, 62 * S], fill=BRASS_L)
    save(im, "banner", w, h)


def main() -> None:
    print("set pieces")
    statue()
    organ()
    bookshelf()
    long_table()
    fountain()
    bell()
    gear()
    throne()
    mirror()
    cage()
    dead_tree()
    banner()


main()
