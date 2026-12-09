"""Extra textures that the first pass did not cover: shadow, hearts, stars, slash."""
from __future__ import annotations

import os
import random

from PIL import Image, ImageDraw

A = r"E:\development\zombie-bloom\assets"

# ------------------------------------------------------------------ shadow
sh = Image.new("RGBA", (20, 6), (0, 0, 0, 0))
d = ImageDraw.Draw(sh)
d.ellipse([0, 1, 19, 5], fill=(8, 6, 14, 90))
d.ellipse([3, 2, 16, 4], fill=(8, 6, 14, 120))
sh.save(os.path.join(A, "fx", "shadow.png"))


# ------------------------------------------------------------------ hearts
def heart(fill: tuple | None) -> Image.Image:
    im = Image.new("RGBA", (7, 7), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    mask = [
        "0110110",
        "1111111",
        "1111111",
        "0111110",
        "0011100",
        "0001000",
        "0000000",
    ]
    for y, row in enumerate(mask):
        for x, ch in enumerate(row):
            if ch == "1":
                if fill is None:
                    d.point((x, y), fill=(64, 26, 34, 255))
                else:
                    d.point((x, y), fill=fill)
    if fill is not None:
        # highlight pixel
        d.point((2, 1), fill=(255, 176, 176, 255))
    return im


heart((214, 40, 62, 255)).save(os.path.join(A, "ui", "heart_full.png"))
heart(None).save(os.path.join(A, "ui", "heart_empty.png"))


# ------------------------------------------------------------------ stars
rnd = random.Random(21)
stars = Image.new("RGBA", (320, 180), (0, 0, 0, 0))
d = ImageDraw.Draw(stars)
for _ in range(70):
    x, y = rnd.randint(0, 319), rnd.randint(0, 110)
    a = rnd.randint(40, 170)
    d.point((x, y), fill=(236, 240, 255, a))
    if rnd.random() > 0.85:
        d.point((x + 1, y), fill=(236, 240, 255, a // 2))
stars.save(os.path.join(A, "bg", "stars.png"))


# ------------------------------------------------------------------ slash arc
slash = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
d = ImageDraw.Draw(slash)
for i in range(70, 160):
    import math
    a = math.radians(i)
    for r, alpha in ((9, 60), (10, 150), (11, 235), (12, 120)):
        x = 12 + math.cos(a) * r
        y = 12 + math.sin(a) * r
        px, py = int(round(x)), int(round(y))
        if 0 <= px < 24 and 0 <= py < 24:
            slash.putpixel((px, py), (255, 248, 226, alpha))
slash.save(os.path.join(A, "fx", "slash.png"))

# ------------------------------------------------------------------ parallax
# Regenerated wider than the viewport so slow parallax never runs off the edge.
def street_layer(w: int, h: int, color: tuple, seed: int, tree: bool = False) -> Image:
    rnd = random.Random(seed)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x = -8
    while x < w:
        bw = rnd.randint(30, 78)
        bh = rnd.randint(int(h * 0.30), int(h * 0.92))
        top = h - bh
        d.rectangle([x, top, x + bw, h], fill=color)
        if rnd.random() > 0.4:
            d.polygon([(x - 5, top), (x + bw + 5, top),
                       (x + bw // 2, top - rnd.randint(8, 24))], fill=color)
        for _ in range(rnd.randint(1, 3)):
            if rnd.random() > 0.5:
                wx = x + rnd.randint(4, max(5, bw - 10))
                wy = top + rnd.randint(10, max(12, bh - 16))
                d.rectangle([wx, wy, wx + 4, wy + 5], fill=(255, 206, 120, 255))
        if tree:
            tx = x + bw + rnd.randint(2, 14)
            th = rnd.randint(22, 46)
            d.rectangle([tx + 4, h - th, tx + 7, h], fill=color)
            d.ellipse([tx - 9, h - th - 14, tx + 20, h - th + 10], fill=color)
        x += bw + rnd.randint(6, 22)
    return im


street_layer(1024, 150, (14, 16, 34, 255), 3).save(os.path.join(A, "bg", "far.png"))
street_layer(1024, 110, (26, 30, 56, 255), 11, tree=True).save(os.path.join(A, "bg", "mid.png"))

print("extras ready")

