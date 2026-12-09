"""Per-floor materials: one tileset plus one wall per castle floor.

Each floor gets its own palette and its own surface detail:
  tower  cool steel, rivets, brass trim
  upper  violet marble, pale veins
  ground warm sandstone, worn patches
  crypt  wet mossy stone, green blotches
  abyss  black obsidian, violet fractures
"""
from __future__ import annotations

import os
import random

from PIL import Image, ImageDraw

ROOT = r"E:\development\zombie-bloom"
SRC = os.path.join(ROOT, "assets", "hd", "castle", "tiles")
OUT = os.path.join(ROOT, "assets", "hd", "castle", "zones")
S = 4

ZONES = {
    "tower":  {"tint": (0.92, 0.97, 1.12), "detail": "rivet", "trim": (176, 138, 66)},
    "upper":  {"tint": (1.04, 0.90, 1.14), "detail": "vein", "trim": (198, 158, 214)},
    "ground": {"tint": (1.14, 1.04, 0.90), "detail": "wear", "trim": (206, 190, 150)},
    "crypt":  {"tint": (0.80, 1.02, 0.94), "detail": "moss", "trim": (140, 190, 176)},
    "abyss":  {"tint": (0.88, 0.72, 1.08), "detail": "crack", "trim": (180, 120, 190)},
}

TILES = ["floor_top", "floor_fill", "brick", "ledge", "dark", "slope_up", "slope_down"]


def recolor(im: Image.Image, tint: tuple, blend: float = 0.3) -> Image.Image:
    """Multiply luminance by the floor tint, then keep a little of the source.

    Mixing hue directly washed greys toward green; multiplying keeps each floor
    coherent and reads as a different material.
    """
    src = im.convert("RGBA")
    px = src.load()
    w, h = src.size
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    dst = out.load()
    tr, tg, tb = tint
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lum = (0.299 * r + 0.587 * g + 0.114 * b)
            nr = min(255.0, lum * tr)
            ng = min(255.0, lum * tg)
            nb = min(255.0, lum * tb)
            dst[x, y] = (
                int(nr * (1 - blend) + r * blend),
                int(ng * (1 - blend) + g * blend),
                int(nb * (1 - blend) + b * blend),
                a,
            )
    return out


def detail(im: Image.Image, kind: str, trim: tuple) -> Image.Image:
    d = ImageDraw.Draw(im)
    w, h = im.size
    rnd = random.Random(11)
    if kind == "rivet":
        for x in range(3 * S, w, 6 * S):
            for y in (4 * S, h - 5 * S):
                d.ellipse([x, y, x + 2 * S, y + 2 * S], fill=(210, 206, 196, 255))
                d.ellipse([x, y, x + S, y + S], fill=trim + (255,))
    elif kind == "vein":
        for _ in range(3):
            x0 = rnd.randrange(w)
            d.line([(x0, 0), (x0 + rnd.randrange(-8, 8) * S, h)],
                   fill=(232, 224, 240, 70), width=S)
    elif kind == "wear":
        for _ in range(40):
            x, y = rnd.randrange(w), rnd.randrange(h)
            d.rectangle([x, y, x + 2 * S, y + S], fill=(150, 140, 118, 90))
    elif kind == "moss":
        for _ in range(26):
            x, y = rnd.randrange(w), rnd.randrange(h)
            r = rnd.randrange(1, 3) * S
            d.ellipse([x, y, x + r, y + r], fill=(70, 116, 74, 190))
    elif kind == "crack":
        for _ in range(3):
            x0 = rnd.randrange(w)
            y0 = rnd.randrange(h)
            d.line([(x0, y0), (x0 + rnd.randrange(-10, 10) * S, y0 + rnd.randrange(4, 12) * S)],
                   fill=(150, 110, 190, 140), width=S)
    return im


def main() -> None:
    for zone, cfg in ZONES.items():
        zdir = os.path.join(OUT, zone)
        os.makedirs(zdir, exist_ok=True)
        frames = []
        for name in TILES:
            src = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
            big = src.resize((32 * S, 32 * S), Image.NEAREST)
            big = recolor(big, cfg["tint"])
            big = detail(big, cfg["detail"], cfg["trim"])
            frames.append(big.resize((32, 32), Image.LANCZOS))
        atlas = Image.new("RGBA", (32 * len(frames), 32), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            atlas.alpha_composite(f, (i * 32, 0))
        atlas.save(os.path.join(zdir, "atlas.png"))

        wall = Image.open(os.path.join(ROOT, "assets", "hd", "castle", "bg", "wall.png")).convert("RGBA")
        wall = recolor(wall, cfg["tint"], 0.18)
        wall.save(os.path.join(zdir, "wall.png"))
        print(f"  {zone:7s} atlas + wall  tint={cfg['tint']}")


main()
