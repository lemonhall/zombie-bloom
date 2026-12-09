"""Held-weapon sprites, drawn vertically so the grip is at the top.

She carries the weapon at her hip in every pose; the grip anchor makes that a
single offset for all four weapons instead of per-pose hand data.
"""
from __future__ import annotations

import os

from PIL import Image, ImageDraw

OUT = r"E:\development\zombie-bloom\assets\hd\weapons"
os.makedirs(OUT, exist_ok=True)
S = 4


def make(name: str, w: int, h: int, draw) -> None:
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    draw(ImageDraw.Draw(im), w, h)
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    print(f"  {name:8s} {w}x{h}")


def bat(d: ImageDraw.ImageDraw, w: int, h: int) -> None:
    # grip at top, barrel widens downward
    d.rectangle([4.5 * S, 0, 7.5 * S, 12 * S], fill=(96, 68, 44, 255))
    d.rectangle([4.5 * S, 0, 5.5 * S, 12 * S], fill=(126, 92, 60, 255))
    for y in range(0, 12):
        if y % 3 == 0:
            d.line([(4.5 * S, y * S), (7.5 * S, y * S)], fill=(74, 52, 34, 255), width=S)
    d.ellipse([2.5 * S, 11 * S, 9.5 * S, h * S], fill=(150, 156, 166, 255))
    d.ellipse([3.5 * S, 12 * S, 6 * S, h * S - 2 * S], fill=(196, 202, 212, 255))
    d.rectangle([2.5 * S, h * S - 2 * S, 9.5 * S, h * S], fill=(96, 100, 110, 255))


def sword(d: ImageDraw.ImageDraw, w: int, h: int) -> None:
    d.rectangle([4 * S, 0, 6 * S, 10 * S], fill=(86, 60, 40, 255))
    d.rectangle([1.5 * S, 10 * S, 8.5 * S, 13 * S], fill=(150, 120, 70, 255))
    d.polygon([(2.5 * S, 13 * S), (7.5 * S, 13 * S), (5 * S, h * S - 2 * S)], fill=(214, 222, 208, 255))
    d.polygon([(3.4 * S, 13 * S), (5 * S, 13 * S), (5 * S, h * S - 3 * S)], fill=(250, 252, 240, 255))


def knife(d: ImageDraw.ImageDraw, w: int, h: int) -> None:
    d.rectangle([3.5 * S, 0, 5.5 * S, 7 * S], fill=(80, 56, 38, 255))
    d.rectangle([2.5 * S, 7 * S, 6.5 * S, 9 * S], fill=(140, 116, 80, 255))
    d.polygon([(3 * S, 9 * S), (6 * S, 9 * S), (4.5 * S, h * S)], fill=(206, 216, 230, 255))


def whip(d: ImageDraw.ImageDraw, w: int, h: int) -> None:
    # coiled lash hanging at the hip
    for k, r in enumerate((7, 5.4, 3.6)):
        cx, cy = w * S * 0.5, (12 + k * 4) * S
        d.arc([cx - r * S, cy - r * S * 0.8, cx + r * S, cy + r * S], 20, 340,
              fill=(118, 74, 46, 255) if k % 2 else (82, 50, 32, 255), width=2 * S)
    d.rectangle([w * S * 0.5 - 2 * S, 0, w * S * 0.5 + 2 * S, 9 * S], fill=(70, 48, 32, 255))


def main() -> None:
    print("weapon sprites")
    make("bat", 12, 56, bat)
    make("sword", 10, 66, sword)
    make("knife", 8, 28, knife)
    make("whip", 18, 34, whip)


main()
