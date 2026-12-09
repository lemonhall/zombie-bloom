"""HD art pass: 640x360 game, 32 px tiles, shadow-creature zombies, parallax.

All environment art is generated here (no external pack), so the whole set
shares one night palette and the silhouette zombies stay stylistically
coherent with a smooth-shaded heroine.
"""
from __future__ import annotations

import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

A = r"E:\development\zombie-bloom\assets"
HD = os.path.join(A, "hd")
for sub in ("tiles", "zombie", "bg", "fx", "ui", "hero"):
    os.makedirs(os.path.join(HD, sub), exist_ok=True)

TILE = 32
SS = 4  # supersample factor


def new(w: int, h: int, color=(0, 0, 0, 0)) -> Image.Image:
    return Image.new("RGBA", (w, h), color)


def down(im: Image.Image, size) -> Image.Image:
    return im.resize(size, Image.LANCZOS)


# --------------------------------------------------------------- tiles
def asphalt(base, speck, crack, top=None, curb=False) -> Image.Image:
    S = TILE * SS
    im = new(S, S, base)
    d = ImageDraw.Draw(im)
    rnd = random.Random(4)
    for _ in range(900):
        x, y = rnd.randrange(S), rnd.randrange(S)
        r = rnd.choice((1, 1, 2, 3))
        c = speck if rnd.random() > 0.4 else tuple(max(0, v - 12) for v in base[:3]) + (255,)
        d.ellipse([x, y, x + r, y + r], fill=c)
    # hairline cracks, wrapped so the tile still repeats
    for _ in range(3):
        x, y = rnd.randrange(S), rnd.randrange(S)
        for k in range(26):
            nx = x + rnd.choice((-3, -1, 0, 2))
            ny = y + rnd.choice((2, 3, 4))
            d.line([(x % S, y % S), (nx % S, ny % S)], fill=crack, width=2)
            x, y = nx, ny
    if top:
        d.rectangle([0, 0, S, 4 * SS], fill=top)
        d.rectangle([0, 4 * SS, S, 5 * SS], fill=tuple(int(v * 0.8) for v in top[:3]) + (255,))
    if curb:
        d.rectangle([0, 0, S, 5 * SS], fill=(96, 104, 124, 255))
        d.rectangle([0, 5 * SS, S, 7 * SS], fill=(58, 64, 82, 255))
    return down(im, (TILE, TILE))


def brick() -> Image.Image:
    S = TILE * SS
    im = new(S, S, (44, 36, 42, 255))
    d = ImageDraw.Draw(im)
    rnd = random.Random(9)
    bw, bh = S // 4, S // 8
    for row in range(8):
        off = 0 if row % 2 == 0 else bw // 2
        for col in range(-1, 5):
            x = col * bw + off
            y = row * bh
            shade = rnd.randint(-10, 10)
            c = (64 + shade, 48 + shade, 50 + shade, 255)
            d.rectangle([x + 1, y + 1, x + bw - 2, y + bh - 2], fill=c)
            d.line([(x + 1, y + 1), (x + bw - 2, y + 1)], fill=(84 + shade, 64 + shade, 66 + shade, 255), width=2)
    return down(im, (TILE, TILE))


def plank() -> Image.Image:
    S = TILE * SS
    im = new(S, S, (52, 42, 34, 255))
    d = ImageDraw.Draw(im)
    rnd = random.Random(15)
    for row in range(3):
        y = row * (S // 3)
        c = (70 + rnd.randint(-6, 6), 54 + rnd.randint(-6, 6), 40 + rnd.randint(-6, 6), 255)
        d.rectangle([0, y + 2, S, y + S // 3 - 4], fill=c)
        d.line([(0, y + 2), (S, y + 2)], fill=(96, 76, 56, 255), width=3)
        for _ in range(18):
            x = rnd.randrange(S)
            yy = y + rnd.randrange(4, S // 3 - 6)
            d.line([(x, yy), (x + rnd.randrange(4, 14), yy)], fill=(56, 42, 32, 255), width=1)
    d.rectangle([6, 6, 12, 12], fill=(120, 116, 108, 255))
    d.rectangle([S - 14, S - 16, S - 8, S - 10], fill=(120, 116, 108, 255))
    return down(im, (TILE, TILE))


tiles = [
    asphalt((74, 78, 96, 255), (98, 102, 122, 255), (48, 50, 64, 255), top=(132, 140, 168, 255), curb=True),
    asphalt((30, 32, 42, 255), (34, 36, 48, 255), (24, 25, 32, 255)),
    brick(),
    plank(),
]
strip = new(TILE * len(tiles), TILE)
for i, t in enumerate(tiles):
    strip.alpha_composite(t, (i * TILE, 0))
strip.save(os.path.join(HD, "tiles", "terrain_hd.png"))


# --------------------------------------------------------------- zombies
def draw_seg(d, p0, p1, r, fill):
    d.line([p0, p1], fill=fill, width=int(r * 2), joint="curve")
    d.ellipse([p0[0] - r, p0[1] - r, p0[0] + r, p0[1] + r], fill=fill)
    d.ellipse([p1[0] - r, p1[1] - r, p1[0] + r, p1[1] + r], fill=fill)


def shadow_zombie(kind: str, frame: int, frames: int, height: int) -> Image.Image:
    """Hunched silhouette with a moonlit rim, animated by joint angles."""
    S = 3
    W = int(height * 1.0)
    H = int(height * 1.12)
    im = new(W * S, H * S)
    d = ImageDraw.Draw(im)
    body = (7, 7, 13, 255)
    rim = (78, 102, 158, 160)

    p = frame / frames * math.tau
    lean = {"walker": 0.10, "runner": 0.26, "brute": 0.06}[kind]

    cx = (W / 2 + math.sin(p) * height * 0.015) * S
    hip_y = (H - height * 0.44) * S
    chest_y = hip_y - height * 0.30 * S
    head_r = height * 0.115 * S
    head_x = cx + lean * height * 0.45 * S
    head_y = chest_y - height * 0.16 * S + math.sin(p * 2) * height * 0.008 * S

    segs = []
    for side in (-1, 1):
        ph = p + (0 if side > 0 else math.pi)
        stride = math.sin(ph) * height * 0.16
        lift = max(0.0, math.cos(ph)) * height * 0.10
        hipx = cx + side * height * 0.055 * S
        footx = hipx + stride * S
        footy = (H - 4) * S - lift * S
        kneex = (hipx + footx) / 2 + side * height * 0.02 * S
        kneey = (hip_y + footy) / 2
        segs.append(((hipx, hip_y), (kneex, kneey), height * 0.052 * S))
        segs.append(((kneex, kneey), (footx, footy), height * 0.045 * S))

    segs.append(((cx, hip_y), (cx + lean * height * 0.30 * S, chest_y), height * 0.105 * S))

    for side in (-1, 1):
        ph = p + (0.6 if side > 0 else math.pi + 0.6)
        sh_x = cx + side * height * 0.095 * S
        sh_y = chest_y + height * 0.02 * S
        reach = {"walker": 0.26, "runner": 0.34, "brute": 0.20}[kind]
        hand_x = sh_x - height * reach * S * 0.7 + math.sin(ph) * height * 0.05 * S
        hand_y = sh_y + height * reach * S + max(0.0, math.sin(ph)) * height * 0.05 * S
        elbow_x = (sh_x + hand_x) / 2 + side * height * 0.02 * S
        elbow_y = (sh_y + hand_y) / 2
        segs.append(((sh_x, sh_y), (elbow_x, elbow_y), height * 0.040 * S))
        segs.append(((elbow_x, elbow_y), (hand_x, hand_y), height * 0.034 * S))

    for a, b, r in segs:
        draw_seg(d, a, b, r + 2.0 * S, rim)
    d.ellipse([head_x - head_r - 2.0 * S, head_y - head_r * 1.05 - 2.0 * S,
               head_x + head_r + 2.0 * S, head_y + head_r * 1.05 + 2.0 * S], fill=rim)
    for a, b, r in segs:
        draw_seg(d, a, b, r, body)
    d.ellipse([head_x - head_r, head_y - head_r * 1.05, head_x + head_r, head_y + head_r * 1.05], fill=body)
    d.ellipse([head_x - head_r * 0.55, head_y + head_r * 0.45,
               head_x + head_r * 0.55, head_y + head_r * 1.25], fill=body)

    out = down(im, (W, H))

    e = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ed = ImageDraw.Draw(e)
    eye_y = head_y / S + head_r / S * 0.05
    eye_dx = head_r / S * 0.42
    for sx in (-1, 1):
        x = head_x / S - lean * height * 0.06 + sx * eye_dx
        ed.ellipse([x - 2.4, eye_y - 2.4, x + 2.4, eye_y + 2.4], fill=(255, 74, 62, 240))
    glow = e.filter(ImageFilter.GaussianBlur(3.0))
    out.alpha_composite(glow)
    out.alpha_composite(e)
    return out


FRAMES = 6
for kind, height in (("walker", 104), ("runner", 96), ("brute", 128)):
    for i in range(FRAMES):
        shadow_zombie(kind, i, FRAMES, height).save(
            os.path.join(HD, "zombie", f"{kind}_{i:02d}.png"))


# --------------------------------------------------------------- parallax
def skyline(w: int, h: int, color, seed: int, windows=True, detail=True) -> Image.Image:
    im = new(w, h)
    d = ImageDraw.Draw(im)
    rnd = random.Random(seed)
    x = -20
    while x < w:
        bw = rnd.randint(42, 120)
        bh = rnd.randint(int(h * 0.35), int(h * 0.98))
        top = h - bh
        d.rectangle([x, top, x + bw, h], fill=color)
        if detail and rnd.random() > 0.45:
            d.polygon([(x - 8, top), (x + bw + 8, top), (x + bw // 2, top - rnd.randint(10, 34))], fill=color)
        if detail and rnd.random() > 0.7:
            ax = x + bw // 2
            d.line([(ax, top), (ax, top - rnd.randint(18, 40))], fill=color, width=3)
        if windows:
            for wy in range(int(top) + 12, h - 10, 22):
                for wx in range(x + 8, x + bw - 12, 20):
                    if rnd.random() > 0.62:
                        a = rnd.randint(120, 230)
                        d.rectangle([wx, wy, wx + 7, wy + 10], fill=(255, 198, 118, a))
        x += bw + rnd.randint(6, 26)
    return im


skyline(1600, 330, (10, 12, 24, 255), 3).save(os.path.join(HD, "bg", "far.png"))
skyline(1600, 240, (17, 20, 36, 255), 11).save(os.path.join(HD, "bg", "mid.png"))

stars = new(640, 360)
sd = ImageDraw.Draw(stars)
rnd = random.Random(5)
for _ in range(160):
    x, y = rnd.randrange(640), rnd.randrange(230)
    a = rnd.randint(50, 190)
    sd.ellipse([x, y, x + 1, y + 1], fill=(226, 232, 255, a))
stars.save(os.path.join(HD, "bg", "stars.png"))

moon = new(160, 160)
md = ImageDraw.Draw(moon)
md.ellipse([12, 12, 148, 148], fill=(230, 236, 214, 26))
md.ellipse([28, 28, 132, 132], fill=(236, 240, 220, 70))
md.ellipse([44, 44, 116, 116], fill=(248, 249, 228, 205))
moon.save(os.path.join(HD, "bg", "moon.png"))


# --------------------------------------------------------------- fx / ui
def dot(path, size, fill):
    im = new(size, size)
    ImageDraw.Draw(im).ellipse([0, 0, size - 1, size - 1], fill=fill)
    im.save(path)


dot(os.path.join(HD, "fx", "blood.png"), 6, (152, 26, 38, 255))
dot(os.path.join(HD, "fx", "blood_dark.png"), 4, (96, 14, 26, 255))
dot(os.path.join(HD, "fx", "dust.png"), 7, (198, 194, 176, 190))
dot(os.path.join(HD, "fx", "spark.png"), 4, (255, 240, 180, 255))

sh = new(64, 20)
ImageDraw.Draw(sh).ellipse([0, 6, 63, 19], fill=(6, 5, 12, 92))
ImageDraw.Draw(sh).ellipse([10, 8, 53, 17], fill=(6, 5, 12, 120))
sh.save(os.path.join(HD, "fx", "shadow.png"))


def heart(full: bool) -> Image.Image:
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    mask = [
        "01100110",
        "11111111",
        "11111111",
        "11111111",
        "11111111",
        "01111110",
        "00111100",
        "00011000",
    ]
    for y, row in enumerate(mask):
        for x, ch in enumerate(row):
            if ch == "1":
                c = (214, 44, 66, 255) if full else (58, 26, 34, 235)
                for dy in (0, 1):
                    for dx in (0, 1):
                        d.point((x * 2 + dx, y * 2 + dy), fill=c)
    if full:
        d.rectangle([4, 4, 7, 5], fill=(255, 180, 180, 255))
    return im


heart(True).save(os.path.join(HD, "ui", "heart_full.png"))
heart(False).save(os.path.join(HD, "ui", "heart_empty.png"))

vig = new(640, 360)
vp = vig.load()
cx, cy = 320.0, 180.0
for y in range(360):
    for x in range(640):
        dx = (x - cx) / cx
        dy = (y - cy) / cy
        d = math.sqrt(dx * dx + dy * dy) / 1.414
        k = max(0.0, min(1.0, (d - 0.62) / 0.40))
        vp[x, y] = (2, 3, 8, int(122 * k * k))
vig.save(os.path.join(HD, "ui", "vignette.png"))

print("hd assets ready")
