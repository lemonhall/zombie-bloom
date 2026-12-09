"""More furniture, plus ramps.

Furniture was three crude shapes. This adds a proper set of room props that a
scene composer can arrange around the landmark:
  chairs, pews, barrels, crates, candelabra, rugs, paintings, armour stands,
  books, pots, skull piles, curtains, cobwebs, benches, chests
Ramps: two 32 px slope tiles (up-right, up-left) so terrain can rise and fall.
"""
from __future__ import annotations

import os
import random

from PIL import Image, ImageDraw

ROOT = r"E:\development\zombie-bloom"
PROPS = os.path.join(ROOT, "assets", "hd", "castle", "setpieces")
TILES = os.path.join(ROOT, "assets", "hd", "castle", "tiles")
os.makedirs(PROPS, exist_ok=True)
S = 4

WOOD = (96, 66, 44)
WOOD_L = (132, 94, 62)
WOOD_D = (62, 42, 28)
STONE = (110, 108, 118)
STONE_D = (74, 72, 80)
BRASS = (196, 158, 74)
CLOTH_R = (142, 46, 52)
CLOTH_B = (58, 74, 128)
BONE = (226, 224, 206)
DARK = (30, 30, 36)


def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def save(im: Image.Image, name: str, w: int, h: int) -> None:
    im.resize((w, h), Image.LANCZOS).save(os.path.join(PROPS, name + ".png"))
    print(f"  {name:14s} {w}x{h}")


def chair() -> None:
    w, h = 22, 40
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([4 * S, 2 * S, 18 * S, 6 * S], fill=WOOD_L)
    d.rectangle([6 * S, 6 * S, 16 * S, 22 * S], fill=WOOD)
    d.rectangle([3 * S, 22 * S, 19 * S, 27 * S], fill=WOOD_L)
    for x in (4, 16):
        d.rectangle([x * S, 27 * S, (x + 2) * S, 38 * S], fill=WOOD_D)
    save(im, "chair", w, h)


def pew() -> None:
    w, h = 56, 40
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([2 * S, 10 * S, 54 * S, 16 * S], fill=WOOD_L)
    d.rectangle([2 * S, 16 * S, 54 * S, 22 * S], fill=WOOD)
    for x in (4, 50):
        d.rectangle([x * S, 22 * S, (x + 3) * S, 38 * S], fill=WOOD_D)
    d.rectangle([2 * S, 0, 54 * S, 10 * S], fill=WOOD)
    save(im, "pew", w, h)


def barrel() -> None:
    w, h = 26, 34
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.ellipse([2 * S, 0, 24 * S, 8 * S], fill=WOOD_L)
    d.rectangle([2 * S, 4 * S, 24 * S, 30 * S], fill=WOOD)
    d.ellipse([2 * S, 26 * S, 24 * S, 34 * S], fill=WOOD_D)
    for y in (9, 17, 25):
        d.rectangle([2 * S, y * S, 24 * S, (y + 2) * S], fill=STONE_D)
    save(im, "barrel", w, h)


def crate() -> None:
    w, h = 28, 28
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([1 * S, 2 * S, 27 * S, 28 * S], fill=WOOD)
    d.line([(1 * S, 2 * S), (27 * S, 28 * S)], fill=WOOD_L, width=2 * S)
    d.line([(27 * S, 2 * S), (1 * S, 28 * S)], fill=WOOD_L, width=2 * S)
    d.rectangle([1 * S, 2 * S, 27 * S, 5 * S], fill=WOOD_L)
    save(im, "crate", w, h)


def candelabra() -> None:
    w, h = 26, 66
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([11 * S, 10 * S, 15 * S, 64 * S], fill=BRASS)
    d.ellipse([5 * S, 58 * S, 21 * S, 66 * S], fill=BRASS)
    d.rectangle([2 * S, 8 * S, 24 * S, 12 * S], fill=BRASS)
    for x in (3, 12, 21):
        d.rectangle([x * S, 2 * S, (x + 2) * S, 9 * S], fill=(238, 232, 210))
        d.ellipse([(x - 1) * S, 0, (x + 3) * S, 5 * S], fill=(255, 210, 130))
    save(im, "candelabra", w, h)


def rug() -> None:
    w, h = 80, 18
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 2 * S, 80 * S, 16 * S], fill=CLOTH_R)
    d.rectangle([4 * S, 5 * S, 76 * S, 13 * S], fill=(110, 34, 40))
    for x in range(8, 72, 12):
        d.polygon([(x * S, 9 * S), ((x + 4) * S, 6 * S), ((x + 8) * S, 9 * S), ((x + 4) * S, 12 * S)],
                  fill=BRASS)
    save(im, "rug", w, h)


def painting() -> None:
    w, h = 34, 44
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 34 * S, 44 * S], fill=BRASS)
    d.rectangle([3 * S, 3 * S, 31 * S, 41 * S], fill=(40, 44, 60))
    d.ellipse([11 * S, 10 * S, 23 * S, 24 * S], fill=(196, 178, 150))
    d.polygon([(8 * S, 40 * S), (26 * S, 40 * S), (20 * S, 24 * S), (14 * S, 24 * S)], fill=(90, 70, 96))
    save(im, "painting", w, h)


def armor_stand() -> None:
    w, h = 32, 76
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([6 * S, 58 * S, 26 * S, 74 * S], fill=STONE_D)
    d.rectangle([10 * S, 16 * S, 22 * S, 58 * S], fill=STONE)
    d.ellipse([8 * S, 4 * S, 24 * S, 22 * S], fill=STONE)
    d.rectangle([9 * S, 8 * S, 23 * S, 13 * S], fill=DARK)
    d.line([(16 * S, 20 * S), (16 * S, 56 * S)], fill=STONE_D, width=2 * S)
    save(im, "armor", w, h)


def books() -> None:
    w, h = 30, 20
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    rnd = random.Random(4)
    y = 16
    for i in range(4):
        bw = rnd.randint(16, 28)
        x = rnd.randint(0, 30 - bw)
        col = [(140, 60, 60), (60, 90, 140), (140, 130, 70), (90, 120, 80)][i % 4]
        d.rectangle([x * S, y * S, (x + bw) * S, (y + 4) * S], fill=col + (255,))
        y -= 5
    save(im, "books", w, h)


def pot() -> None:
    w, h = 22, 26
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.ellipse([2 * S, 8 * S, 20 * S, 26 * S], fill=(150, 108, 78))
    d.ellipse([5 * S, 12 * S, 17 * S, 22 * S], fill=(176, 132, 96))
    d.rectangle([7 * S, 2 * S, 15 * S, 10 * S], fill=(130, 92, 66))
    save(im, "pot", w, h)


def skulls() -> None:
    w, h = 30, 18
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    for (x, y, r) in ((6, 8, 6), (16, 10, 6), (11, 4, 5), (23, 7, 5)):
        d.ellipse([(x - r / 2) * S, (y - r / 2) * S, (x + r / 2) * S, (y + r / 2) * S], fill=BONE)
        d.ellipse([(x - 1.5) * S, (y - 1) * S, (x - 0.5) * S, y * S], fill=DARK)
        d.ellipse([(x + 0.5) * S, (y - 1) * S, (x + 1.5) * S, y * S], fill=DARK)
    save(im, "skulls", w, h)


def curtain() -> None:
    w, h = 40, 90
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 40 * S, 6 * S], fill=BRASS)
    d.polygon([(0, 6 * S), (18 * S, 6 * S), (14 * S, 86 * S), (0, 90 * S)], fill=CLOTH_R)
    d.polygon([(22 * S, 6 * S), (40 * S, 6 * S), (40 * S, 90 * S), (26 * S, 86 * S)], fill=CLOTH_R)
    for x in (4, 30):
        d.line([(x * S, 8 * S), (x * S, 84 * S)], fill=(100, 30, 36), width=2 * S)
    save(im, "curtain", w, h)


def cobweb() -> None:
    w, h = 40, 40
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    for i in range(4):
        a = i * 22
        d.arc([0, 0, 40 * S, 40 * S], a, a + 18, fill=(220, 220, 230, 90), width=S)
    for r in (12, 22, 32):
        d.arc([(20 - r) * S, (20 - r) * S, (20 + r) * S, (20 + r) * S], 180, 270,
              fill=(220, 220, 230, 80), width=S)
    save(im, "cobweb", w, h)


def chest() -> None:
    w, h = 34, 26
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([1 * S, 8 * S, 33 * S, 24 * S], fill=WOOD)
    d.pieslice([1 * S, 0, 33 * S, 20 * S], 180, 360, fill=WOOD_L)
    d.rectangle([1 * S, 14 * S, 33 * S, 16 * S], fill=BRASS)
    d.rectangle([14 * S, 12 * S, 20 * S, 18 * S], fill=BRASS)
    save(im, "chest", w, h)


def bench() -> None:
    w, h = 44, 24
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 6 * S, 44 * S, 12 * S], fill=WOOD_L)
    for x in (3, 39):
        d.rectangle([x * S, 12 * S, (x + 3) * S, 22 * S], fill=WOOD_D)
    save(im, "bench", w, h)


def mirror_small() -> None:
    w, h = 26, 40
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 26 * S, 40 * S], fill=BRASS)
    d.rectangle([3 * S, 3 * S, 23 * S, 37 * S], fill=(64, 76, 104))
    d.polygon([(6 * S, 34 * S), (14 * S, 6 * S), (19 * S, 6 * S), (11 * S, 34 * S)],
              fill=(96, 114, 150, 180))
    save(im, "mirror_small", w, h)


def ramp_tiles() -> None:
    """Two slope tiles: '/' rises to the right, '\\' rises to the left."""
    for name, rising_right in (("slope_up", True), ("slope_down", False)):
        im = Image.new("RGBA", (32 * S, 32 * S), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        if rising_right:
            pts = [(0, 32 * S), (32 * S, 0), (32 * S, 32 * S)]
        else:
            pts = [(0, 0), (32 * S, 32 * S), (0, 32 * S)]
        d.polygon(pts, fill=(104, 102, 112, 255))
        # edge highlight along the walkable face
        if rising_right:
            d.line([(0, 32 * S), (32 * S, 0)], fill=(146, 144, 154, 255), width=2 * S)
        else:
            d.line([(0, 0), (32 * S, 32 * S)], fill=(146, 144, 154, 255), width=2 * S)
        im.resize((32, 32), Image.LANCZOS).save(os.path.join(TILES, name + ".png"))
        print(f"  {name:14s} 32x32")


def main() -> None:
    print("furniture")
    for fn in (chair, pew, barrel, crate, candelabra, rug, painting, armor_stand,
               books, pot, skulls, curtain, cobweb, chest, bench, mirror_small):
        fn()
    print("ramps")
    ramp_tiles()


main()
