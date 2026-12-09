"""Build the M0 asset set for zombie-bloom.

Sources: Ninja Adventure Asset Pack (CC0) at E:\\godot\\Ninja Adventure - Asset Pack.
Output goes to res://assets/... ; run with plain CPython + Pillow.

Nothing here is hand-drawn per pixel except the terrain / parallax / particle
textures, which are generated so the palette matches the pack.
"""
from __future__ import annotations

import colorsys
import os
import shutil
from PIL import Image, ImageDraw

SRC = r"E:\godot\Ninja Adventure - Asset Pack"
PROJ = r"E:\development\zombie-bloom"
A = os.path.join(PROJ, "assets")

for sub in ("sprites/hero", "sprites/zombie", "tiles", "bg", "fx", "audio", "ui"):
    os.makedirs(os.path.join(A, *sub.split("/")), exist_ok=True)


def copy(src: str, dst: str) -> None:
    if os.path.exists(src):
        shutil.copyfile(src, dst)
    else:
        raise SystemExit(f"missing source: {src}")


# ---------------------------------------------------------------- hero
HERO = os.path.join(SRC, "Actor", "Characters", "Woman", "SeparateAnim")
for name in ("idle", "walk", "attack", "jump", "dead"):
    copy(os.path.join(HERO, f"{name.capitalize()}.png"),
         os.path.join(A, "sprites", "hero", f"{name}.png"))

# ---------------------------------------------------------------- zombies
# Recolor the Villager sheet per palette.  Skin (orange family) turns sickly
# green/blue/red, cloth desaturates and darkens, near-black outlines stay.
ZOMBIE_PALETTES = {
    "walker": dict(skin_h=0.27, skin_s=0.55, skin_v=0.80, cloth_s=0.40, cloth_v=0.80, cloth_h_shift=0.45),
    "runner": dict(skin_h=0.48, skin_s=0.45, skin_v=0.86, cloth_s=0.35, cloth_v=0.75, cloth_h_shift=0.55),
    "brute":  dict(skin_h=0.02, skin_s=0.60, skin_v=0.72, cloth_s=0.30, cloth_v=0.60, cloth_h_shift=0.90),
}


def zombieify(im: Image.Image, p: dict) -> Image.Image:
    im = im.convert("RGBA")
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    src = im.load()
    dst = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = src[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if v < 0.18:                       # outline / deepest shadow
                dst[x, y] = (int(r * 0.85), int(g * 0.9), int(b * 0.85), a)
                continue
            if 0.015 < h < 0.14 and s > 0.22:  # skin
                h2, s2, v2 = p["skin_h"], min(1.0, s * p["skin_s"]), v * p["skin_v"]
            else:                              # cloth / hair / props
                h2 = (h + p["cloth_h_shift"]) % 1.0
                s2, v2 = s * p["cloth_s"], v * p["cloth_v"]
            r2, g2, b2 = colorsys.hsv_to_rgb(h2, s2, v2)
            dst[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return out


VILL = os.path.join(SRC, "Actor", "Characters", "Villager", "SeparateAnim")
for zname, pal in ZOMBIE_PALETTES.items():
    for anim in ("idle", "walk", "attack", "dead"):
        src = os.path.join(VILL, f"{anim.capitalize()}.png")
        if not os.path.exists(src):
            continue
        img = Image.open(src).convert("RGBA")
        zombieify(img, pal).save(os.path.join(A, "sprites", "zombie", f"{zname}_{anim}.png"))

# ---------------------------------------------------------------- terrain
# 4 tiles of 16x16 in one 64x16 strip: 0 grass top, 1 dirt, 2 stone, 3 plank.
TILE = 16
rng = __import__("random").Random(7)
terrain = Image.new("RGBA", (TILE * 4, TILE), (0, 0, 0, 0))
tp = terrain.load()

GRASS_L = (126, 196, 74)
GRASS_D = (86, 152, 56)
GRASS_DD = (58, 108, 44)
DIRT_L = (176, 116, 74)
DIRT = (146, 92, 58)
DIRT_D = (112, 68, 44)
STONE_L = (146, 148, 160)
STONE = (112, 114, 128)
STONE_D = (78, 80, 94)
WOOD_L = (168, 112, 66)
WOOD = (134, 86, 50)
WOOD_D = (96, 60, 36)


def put(x, y, c):
    if 0 <= x < 64 and 0 <= y < 16:
        tp[x, y] = (*c, 255)


# tile 0: grass top + dirt body (bands, not per-pixel noise)
for y in range(TILE):
    for x in range(TILE):
        if y < 3:
            c = GRASS_L if rng.random() > 0.30 else GRASS_D
        elif y == 3:
            c = GRASS_D if x % 5 else GRASS_DD
        elif y == 4:
            c = GRASS_DD if rng.random() > 0.45 else GRASS_D
        elif y == 5:
            c = GRASS_DD if rng.random() > 0.65 else DIRT_D
        else:
            band = (y - 6) // 4
            c = DIRT if band % 2 == 0 else DIRT_D
            if (y - 6) % 4 == 3:
                c = DIRT_D
            if rng.random() > 0.955:
                c = DIRT_L
        put(x, y, c)
# a couple of roots poking into the dirt
for rx, ry in ((3, 6), (4, 7), (11, 7), (12, 8)):
    put(rx, ry, GRASS_DD)

# tile 1: dirt (subtle strata so tiling does not read as noise)
for y in range(TILE):
    band = y // 4
    base = DIRT if band % 2 == 0 else DIRT_D
    for x in range(TILE):
        c = base
        if y % 4 == 3:
            c = DIRT_D
        elif rng.random() > 0.965:
            c = DIRT_L
        put(TILE + x, y, c)
for px, py in ((2, 5), (3, 5), (9, 10), (13, 2), (14, 2)):
    put(TILE + px, py, DIRT_L)

# tile 2: stone bricks
for y in range(TILE):
    for x in range(TILE):
        row = y // 8
        mortar_y = y % 8 == 7
        mortar_x = (x + (4 if row else 0)) % 8 == 7
        if mortar_y or mortar_x:
            c = STONE_D
        else:
            c = STONE if rng.random() > 0.35 else STONE_L
        put(TILE * 2 + x, y, c)

# tile 3: plank platform
for y in range(TILE):
    for x in range(TILE):
        if y == 0:
            c = WOOD_L
        elif y in (5, 6, 11, 12, 15):
            c = WOOD_D
        else:
            c = WOOD if rng.random() > 0.22 else WOOD_L
            if y > 10 and rng.random() > 0.9:
                c = WOOD_D
        put(TILE * 3 + x, y, c)
terrain.save(os.path.join(A, "tiles", "terrain.png"))

# ---------------------------------------------------------------- parallax
# Night sky is a gradient drawn in-engine; these are the two silhouette layers.
def rooftop_layer(w, h, color, seed, density=1.0, tree=False):
    import random as _r
    rnd = _r.Random(seed)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x = -10
    while x < w:
        bw = rnd.randint(28, 74)
        bh = rnd.randint(int(h * 0.25), int(h * 0.95 * density))
        top = h - bh
        d.rectangle([x, top, x + bw, h], fill=color)
        if rnd.random() > 0.45:            # pitched roof
            d.polygon([(x - 4, top), (x + bw + 4, top), (x + bw // 2, top - rnd.randint(10, 26))], fill=color)
        for _ in range(rnd.randint(1, 3)):  # lit window
            if rnd.random() > 0.55:
                wx = x + rnd.randint(6, max(7, bw - 12))
                wy = top + rnd.randint(10, max(12, bh - 14))
                d.rectangle([wx, wy, wx + 5, wy + 6], fill=(255, 206, 120, 255))
        if tree:
            tx = x + bw + rnd.randint(2, 16)
            th = rnd.randint(24, 54)
            d.rectangle([tx + 5, h - th, tx + 9, h], fill=color)
            d.ellipse([tx - 8, h - th - 16, tx + 22, h - th + 12], fill=color)
        x += bw + rnd.randint(6, 26)
    return im


rooftop_layer(640, 150, (14, 16, 34, 255), 3).save(os.path.join(A, "bg", "far.png"))
rooftop_layer(640, 110, (24, 28, 52, 255), 11, density=0.8, tree=True).save(os.path.join(A, "bg", "mid.png"))

# moon
moon = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
md = ImageDraw.Draw(moon)
md.ellipse([4, 4, 44, 44], fill=(232, 236, 210, 34))
md.ellipse([10, 10, 38, 38], fill=(238, 240, 214, 92))
md.ellipse([14, 14, 34, 34], fill=(246, 247, 226, 210))
moon.save(os.path.join(A, "bg", "moon.png"))

# ---------------------------------------------------------------- fx
def pixel(path, size, fill, border=None):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, size - 1, size - 1], fill=fill)
    if border:
        d.rectangle([0, 0, size - 1, size - 1], outline=border)
    im.save(path)


pixel(os.path.join(A, "fx", "blood.png"), 3, (156, 26, 38, 255))
pixel(os.path.join(A, "fx", "blood_dark.png"), 2, (96, 14, 26, 255))
pixel(os.path.join(A, "fx", "dust.png"), 3, (204, 198, 178, 210))
pixel(os.path.join(A, "fx", "spark.png"), 2, (255, 240, 180, 255))

# ---------------------------------------------------------------- audio
SND = os.path.join(SRC, "Sounds", "Game")
for s in ("Hit1.wav", "Hit3.wav", "Jump.wav", "Kill.wav", "GameOver.wav", "Explosion2.wav"):
    copy(os.path.join(SND, s), os.path.join(A, "audio", s))
Z = r"E:\godot\zombie\sound"
copy(os.path.join(Z, "316233__littlerobotsoundfactory__zombie_49.wav"),
     os.path.join(A, "audio", "zombie_groan.wav"))
copy(os.path.join(Z, "454830__misterkidx__zombie_die_1.wav"),
     os.path.join(A, "audio", "zombie_die.wav"))

# ---------------------------------------------------------------- font
copy(os.path.join(SRC, "Ui", "Font", "NormalFont.ttf"), os.path.join(A, "ui", "NormalFont.ttf"))

print("assets ready")
for root, _, files in os.walk(A):
    for f in sorted(files):
        p = os.path.join(root, f)
        print(f"  {os.path.relpath(p, A):40s} {os.path.getsize(p):>8}")
