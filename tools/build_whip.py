"""Whip lash frames: a tapered leather braid that snaps outward.

Six frames, drawn left (handle) to right (tip) so the sprite can be flipped.
Frames 3-4 carry the crack flare.
"""
from __future__ import annotations

import math
import os

from PIL import Image, ImageDraw, ImageFilter

OUT = r"E:\development\zombie-bloom\assets\hd\items"
os.makedirs(OUT, exist_ok=True)

W, H = 150, 56
S = 3
LENGTH = 138          # pixels at full extension
STAGES = [           # (extension 0..1, curve amount, crack)
    (0.55, 0.30, 0.0),
    (0.78, 0.55, 0.0),
    (0.94, 0.75, 0.4),
    (1.00, 0.35, 1.0),
    (0.96, -0.35, 0.8),
    (0.86, -0.15, 0.2),
]

LEATHER = (118, 74, 46, 255)
LEATHER_DARK = (78, 48, 30, 255)
LEATHER_LIGHT = (158, 108, 70, 255)


def frame(ext: float, curve: float, crack: float, idx: int) -> None:
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base_y = H * S * 0.5
    end = W * S * 0.92 * ext

    pts = []
    n = 48
    for i in range(n + 1):
        t = i / n
        x = 6 * S + (end - 6 * S) * t
        # droop gets flatter as the whip extends, then whips back
        sag = math.sin(t * math.pi) * curve * H * S * 0.30
        droop = (1.0 - t) ** 2 * H * S * 0.18 * (1.0 - ext * 0.6)
        pts.append((x, base_y + sag + droop))

    for i in range(n):
        t = i / n
        thick = (1.0 - t * 0.82) * 5.2 * S
        c = LEATHER if i % 3 else LEATHER_DARK
        if i % 5 == 0:
            c = LEATHER_LIGHT
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        d.line([(x0, y0), (x1, y1)], fill=c, width=max(1, int(thick)))
        d.ellipse([x0 - thick / 2, y0 - thick / 2, x0 + thick / 2, y0 + thick / 2], fill=c)

    # handle stub
    hx, hy = pts[0]
    d.rectangle([0, hy - 5 * S, hx + 2 * S, hy + 5 * S], fill=(70, 48, 32, 255))
    d.rectangle([0, hy - 5 * S, hx + 2 * S, hy - 3 * S], fill=(122, 88, 58, 255))

    # tip
    tx, ty = pts[-1]
    d.ellipse([tx - 3 * S, ty - 3 * S, tx + 3 * S, ty + 3 * S], fill=(206, 196, 176, 255))

    out = im.resize((W, H), Image.LANCZOS)

    if crack > 0.0:
        flare = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        fd = ImageDraw.Draw(flare)
        for r, a in ((16, 26), (10, 60), (6, 120), (3, 220)):
            fd.ellipse([tx / S - r, ty / S - r, tx / S + r, ty / S + r],
                       fill=(255, 248, 220, int(a * crack)))
        out.alpha_composite(flare.filter(ImageFilter.GaussianBlur(2)))
        fd2 = ImageDraw.Draw(out)
        for ang in range(0, 360, 45):
            rad = math.radians(ang)
            x2 = tx / S + math.cos(rad) * 11 * crack
            y2 = ty / S + math.sin(rad) * 11 * crack
            fd2.line([(tx / S, ty / S), (x2, y2)], fill=(255, 250, 226, int(200 * crack)), width=1)

    out.save(os.path.join(OUT, f"whip_{idx}.png"))
    print(f"  whip_{idx}  ext={ext:.2f} crack={crack:.1f}")


def icon() -> None:
    """Pickup icon: a coiled whip."""
    w, h = 26, 22
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k, r in enumerate((8, 6, 4)):
        cx, cy = 13 * S, 13 * S
        box = [cx - r * S, cy - r * S * 0.7, cx + r * S, cy + r * S * 0.9]
        d.arc(box, 0, 360, fill=LEATHER if k % 2 else LEATHER_DARK, width=2 * S)
    d.rectangle([2 * S, 2 * S, 7 * S, 5 * S], fill=(70, 48, 32, 255))
    d.line([(7 * S, 4 * S), (14 * S, 8 * S)], fill=LEATHER, width=2 * S)
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, "pickup_whip.png"))
    print(f"  pickup_whip")


def main() -> None:
    print("whip frames")
    for i, (ext, curve, crack) in enumerate(STAGES):
        frame(ext, curve, crack, i)
    icon()


main()
