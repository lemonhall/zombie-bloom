"""Castle interior art: flagstone floor, brick walls, arches, pillars, props.

Everything is generated so the whole set shares one palette (cold stone, warm
torch light) instead of the outdoor city tiles.
"""
from __future__ import annotations

import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = r"E:\development\zombie-bloom\assets\hd\castle"
for sub in ("tiles", "props", "bg", "fx"):
    os.makedirs(os.path.join(OUT, sub), exist_ok=True)

TILE = 32
S = 4

STONE_L = (118, 116, 126)
STONE = (92, 90, 100)
STONE_D = (64, 63, 72)
MORTAR = (48, 47, 56)
BRICK_L = (96, 66, 62)
BRICK = (76, 51, 49)
BRICK_D = (54, 36, 36)
FLAG_L = (104, 102, 112)
FLAG = (82, 80, 90)


def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def down(im: Image.Image, w: int, h: int, name: str, folder: str = "tiles") -> None:
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, folder, name + ".png"))
    print(f"  {folder}/{name:16s} {w}x{h}")


# ---------------------------------------------------------------- tiles
def floor_top() -> None:
    w, h = TILE, TILE
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    rnd = random.Random(3)
    d.rectangle([0, 0, w * S, 5 * S], fill=STONE_L)          # worn edge highlight
    d.rectangle([0, 5 * S, w * S, 8 * S], fill=STONE)
    for y in range(8, h):
        band = (y - 8) // 8
        base = FLAG if band % 2 == 0 else FLAG_L
        d.rectangle([0, y * S, w * S, (y + 1) * S], fill=base)
        if y % 8 == 7:
            d.rectangle([0, y * S, w * S, (y + 1) * S], fill=MORTAR)
    for _ in range(120):
        x, y = rnd.randrange(w * S), rnd.randrange(8 * S, h * S)
        c = STONE_D if rnd.random() > 0.5 else STONE_L
        d.point((x, y), fill=c)
    down(im, w, h, "floor_top")


def floor_fill() -> None:
    w, h = TILE, TILE
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    rnd = random.Random(5)
    d.rectangle([0, 0, w * S, h * S], fill=FLAG)
    for row in range(4):
        y = row * 8
        off = 0 if row % 2 == 0 else 6
        for col in range(-1, 5):
            x = col * 12 + off
            shade = rnd.randint(-8, 8)
            c = (FLAG[0] + shade, FLAG[1] + shade, FLAG[2] + shade, 255)
            d.rectangle([x * S + S, y * S + S, (x + 12) * S - S, (y + 8) * S - S], fill=c)
    down(im, w, h, "floor_fill")


def brick_wall() -> None:
    w, h = TILE, TILE
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    rnd = random.Random(9)
    d.rectangle([0, 0, w * S, h * S], fill=MORTAR)
    bh = 8
    for row in range(4):
        off = 0 if row % 2 == 0 else 8
        for col in range(-1, 3):
            x = col * 16 + off
            y = row * bh
            shade = rnd.randint(-10, 10)
            base = BRICK if row % 2 == 0 else BRICK_L
            c = (base[0] + shade, base[1] + shade, base[2] + shade, 255)
            d.rectangle([x * S + S, y * S + S, (x + 16) * S - S, (y + bh) * S - S], fill=c)
            d.line([(x * S + S, y * S + S), ((x + 16) * S - S, y * S + S)],
                   fill=(base[0] + 22, base[1] + 22, base[2] + 22, 255), width=S)
    down(im, w, h, "brick")


def stone_ledge() -> None:
    w, h = TILE, TILE
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w * S, 6 * S], fill=STONE_L)
    d.rectangle([0, 6 * S, w * S, h * S], fill=STONE)
    for x in range(0, w, 8):
        d.line([(x * S, 6 * S), (x * S, h * S)], fill=STONE_D, width=S)
    d.rectangle([0, h * S - 4 * S, w * S, h * S], fill=STONE_D)
    down(im, w, h, "ledge")


def dark_wall() -> None:
    w, h = TILE, TILE
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    rnd = random.Random(13)
    d.rectangle([0, 0, w * S, h * S], fill=(34, 33, 40, 255))
    for _ in range(200):
        x, y = rnd.randrange(w * S), rnd.randrange(h * S)
        d.point((x, y), fill=(50, 49, 58, 255))
    down(im, w, h, "dark")


# ---------------------------------------------------------------- props
def pillar() -> None:
    w, h = 34, 150
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([4 * S, 10 * S, (w - 4) * S, h * S], fill=STONE)
    d.rectangle([7 * S, 10 * S, (w - 7) * S, h * S], fill=STONE_L)
    d.rectangle([9 * S, 12 * S, 12 * S, h * S], fill=(140, 138, 148, 255))
    # capital + base
    d.rectangle([2 * S, 0, (w - 2) * S, 10 * S], fill=STONE_L)
    d.rectangle([0, 0, w * S, 3 * S], fill=(140, 138, 148, 255))
    d.rectangle([2 * S, (h - 10) * S, (w - 2) * S, h * S], fill=STONE_L)
    for y in range(14, h - 12, 22):
        d.line([(6 * S, y * S), ((w - 6) * S, y * S)], fill=STONE_D, width=S)
    down(im, w, h, "pillar", "props")


def arch() -> None:
    w, h = 96, 64
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.arc([6 * S, 6 * S, (w - 6) * S, (h * 2) * S], 180, 360, fill=STONE_L, width=6 * S)
    d.arc([6 * S, 6 * S, (w - 6) * S, (h * 2) * S], 180, 360, fill=(140, 138, 148, 255), width=2 * S)
    down(im, w, h, "arch", "props")


def torch() -> None:
    w, h = 16, 34
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([5 * S, 16 * S, 11 * S, 30 * S], fill=(70, 56, 44, 255))
    d.rectangle([4 * S, 30 * S, 12 * S, 33 * S], fill=(52, 42, 34, 255))
    d.ellipse([3 * S, 2 * S, 13 * S, 18 * S], fill=(255, 150, 52, 255))
    d.ellipse([5 * S, 5 * S, 11 * S, 15 * S], fill=(255, 220, 140, 255))
    d.ellipse([6.5 * S, 7 * S, 9.5 * S, 13 * S], fill=(255, 255, 235, 255))
    glow = im.filter(ImageFilter.GaussianBlur(3 * S))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(glow)
    out.alpha_composite(im)
    down(out, w, h, "torch", "props")


def chandelier() -> None:
    w, h = 54, 40
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.line([27 * S, 0, 27 * S, 10 * S], fill=(90, 76, 56, 255), width=2 * S)
    d.arc([8 * S, 8 * S, 46 * S, 30 * S], 0, 180, fill=(120, 100, 70, 255), width=2 * S)
    for x in (8, 20, 34, 46):
        d.ellipse([(x - 2) * S, 8 * S, (x + 2) * S, 14 * S], fill=(255, 210, 130, 255))
    glow = im.filter(ImageFilter.GaussianBlur(3 * S))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(glow)
    out.alpha_composite(im)
    down(out, w, h, "chandelier", "props")


def window_glass() -> None:
    w, h = 34, 62
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w * S, h * S], fill=(26, 30, 52, 255))
    d.arc([2 * S, 2 * S, (w - 2) * S, (w) * S], 180, 360, fill=(70, 90, 150, 255), width=3 * S)
    d.rectangle([2 * S, (w // 2) * S, (w - 2) * S, (h - 2) * S], fill=(40, 62, 110, 255))
    d.line([17 * S, 8 * S, 17 * S, (h - 2) * S], fill=(60, 66, 84, 255), width=2 * S)
    d.line([2 * S, 34 * S, 32 * S, 34 * S], fill=(60, 66, 84, 255), width=2 * S)
    glow = im.filter(ImageFilter.GaussianBlur(2 * S))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(glow)
    out.alpha_composite(im)
    down(out, w, h, "window", "props")


def coffin() -> None:
    w, h = 56, 30
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.polygon([(6 * S, h * S), (2 * S, 14 * S), (16 * S, 2 * S), (40 * S, 2 * S), (54 * S, 14 * S), (50 * S, h * S)],
              fill=(58, 42, 46, 255))
    d.polygon([(9 * S, (h - 3) * S), (6 * S, 15 * S), (18 * S, 5 * S), (38 * S, 5 * S), (50 * S, 15 * S), (47 * S, (h - 3) * S)],
              fill=(86, 58, 60, 255))
    d.line([28 * S, 6 * S, 28 * S, (h - 5) * S], fill=(150, 130, 96, 255), width=S)
    d.ellipse([24 * S, 10 * S, 32 * S, 18 * S], fill=(206, 176, 96, 255))
    down(im, w, h, "coffin", "props")


def altar() -> None:
    w, h = 64, 40
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([2 * S, 20 * S, (w - 2) * S, h * S], fill=STONE)
    d.rectangle([0, 18 * S, w * S, 22 * S], fill=STONE_L)
    d.rectangle([8 * S, 4 * S, (w - 8) * S, 18 * S], fill=(70, 50, 46, 255))
    d.rectangle([14 * S, 8 * S, (w - 14) * S, 14 * S], fill=(120, 90, 60, 255))
    down(im, w, h, "altar", "props")


# ---------------------------------------------------------------- background
def wall_backdrop() -> None:
    w, h = 640, 360
    im = Image.new("RGBA", (w, h), (18, 17, 24, 255))
    d = ImageDraw.Draw(im)
    rnd = random.Random(21)
    # brick courses
    for y in range(0, h, 16):
        off = 0 if (y // 16) % 2 == 0 else 16
        for x in range(-32, w + 32, 32):
            shade = rnd.randint(-6, 6)
            c = (40 + shade, 34 + shade, 38 + shade, 255)
            d.rectangle([x + off, y, x + off + 30, y + 14], fill=c)
    # tall arched windows
    for i in range(4):
        cx = 80 + i * 160
        d.arc([cx - 34, 26, cx + 34, 120], 180, 360, fill=(24, 28, 48, 255), width=6)
        d.rectangle([cx - 34, 72, cx + 34, 210], fill=(24, 28, 48, 255))
        d.rectangle([cx - 30, 76, cx + 30, 206], fill=(34, 44, 78, 255))
        d.line([cx, 40, cx, 206], fill=(20, 24, 40, 255), width=4)
        d.line([cx - 30, 140, cx + 30, 140], fill=(20, 24, 40, 255), width=4)
    # darkness at the floor line
    for i in range(120):
        a = int(120 * (i / 120.0))
        d.rectangle([0, h - 120 + i, w, h - 120 + i + 1], fill=(6, 5, 9, a))
    im.save(os.path.join(OUT, "bg", "wall.png"))
    print("  bg/wall 640x360")


def far_wall() -> None:
    w, h = 1280, 300
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rnd = random.Random(31)
    for x in range(-40, w, 120):
        d.rectangle([x, 40, x + 26, h], fill=(26, 26, 34, 255))
        d.rectangle([x + 4, 40, x + 10, h], fill=(38, 38, 48, 255))
        d.ellipse([x - 6, 22, x + 32, 52], fill=(26, 26, 34, 255))
    for _ in range(40):
        x = rnd.randrange(w)
        y = rnd.randrange(60, h)
        d.ellipse([x, y, x + 3, y + 3], fill=(255, 190, 110, 120))
    im.save(os.path.join(OUT, "bg", "far_wall.png"))
    print("  bg/far_wall 1280x300")


def main() -> None:
    print("castle interior")
    floor_top()
    floor_fill()
    brick_wall()
    stone_ledge()
    dark_wall()
    pillar()
    arch()
    torch()
    chandelier()
    window_glass()
    coffin()
    altar()
    wall_backdrop()
    far_wall()


main()
