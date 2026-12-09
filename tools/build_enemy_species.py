"""Four more enemy species, same 104x116 canvas and 6 frames as the zombies.

  armored  plated brute, broad shoulders
  floater  winged thing that hangs in the air
  slime    low blob
  hound    four-legged runner
Tinted per material at runtime, so one set covers many enemy types.
"""
from __future__ import annotations

import math
import os

from PIL import Image, ImageDraw

OUT = r"E:\development\zombie-bloom\assets\hd\enemies"
os.makedirs(OUT, exist_ok=True)
W, H = 104, 116
S = 4


def canvas() -> Image.Image:
    return Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))


def save(im: Image.Image, name: str) -> None:
    im.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def armored(i: int) -> None:
    im = canvas()
    d = ImageDraw.Draw(im)
    cx = 52
    bob = math.sin(i * 1.1) * 2.0
    pl = (176, 180, 192)
    pl_d = (120, 124, 138)
    visor = (196, 72, 60)
    # legs
    for sx, ph in ((cx - 12, 0), (cx + 8, 3)):
        off = math.sin((i + ph) * 0.9) * 4.0
        d.rectangle([sx * S, 74 * S, (sx + 10) * S, 110 * S], fill=pl_d)
        d.rectangle([(sx + off) * S, 108 * S, (sx + 12 + off) * S, 116 * S], fill=(60, 62, 70))
    # torso
    d.rounded_rectangle([cx - 20 * S, 34 * S + bob, cx + 20 * S, 78 * S + bob], radius=6 * S, fill=pl)
    d.rectangle([cx - 16 * S, 44 * S + bob, cx + 16 * S, 52 * S + bob], fill=pl_d)
    d.rectangle([cx - 16 * S, 58 * S + bob, cx + 16 * S, 64 * S + bob], fill=pl_d)
    # shoulders
    for sx in (cx - 30, cx + 18):
        d.ellipse([sx * S, 30 * S + bob, (sx + 12) * S, 46 * S + bob], fill=pl)
    # helmet
    d.rounded_rectangle([cx - 13 * S, 8 * S + bob, cx + 13 * S, 34 * S + bob], radius=5 * S, fill=pl)
    d.rectangle([cx - 11 * S, 18 * S + bob, cx + 11 * S, 24 * S + bob], fill=visor)
    # arms
    arm = math.sin(i * 0.9) * 6.0
    d.rectangle([cx - 34 * S, (44 + arm) * S + bob, cx - 26 * S, (78 + arm) * S + bob], fill=pl_d)
    d.rectangle([cx + 26 * S, (44 - arm) * S + bob, cx + 34 * S, (78 - arm) * S + bob], fill=pl_d)
    save(im, f"armored_{i:02d}")


def floater(i: int) -> None:
    im = canvas()
    d = ImageDraw.Draw(im)
    cx, cy = 52, 50
    flap = math.sin(i * 1.4)
    body = (108, 96, 140)
    # wings
    for sgn in (-1, 1):
        tip = 30 * flap * sgn
        d.polygon([(cx * S, (cy - 4) * S),
                   ((cx + sgn * 40) * S, (cy - 26 + tip) * S),
                   ((cx + sgn * 34) * S, (cy + 14) * S)], fill=(72, 62, 96, 230))
    # body
    d.ellipse([(cx - 18) * S, (cy - 20) * S, (cx + 18) * S, (cy + 26) * S], fill=body)
    d.ellipse([(cx - 12) * S, (cy - 14) * S, (cx + 12) * S, (cy + 10) * S], fill=(140, 126, 176))
    # eyes
    for dx in (-7, 7):
        d.ellipse([(cx + dx - 3) * S, (cy - 8) * S, (cx + dx + 3) * S, (cy - 2) * S], fill=(232, 60, 60))
    # tail
    d.line([(cx * S, (cy + 24) * S), ((cx + 10 * flap) * S, (cy + 44) * S)], fill=body, width=3 * S)
    save(im, f"floater_{i:02d}")


def slime(i: int) -> None:
    im = canvas()
    d = ImageDraw.Draw(im)
    squash = 1.0 + math.sin(i * 1.2) * 0.12
    w = 46 * squash
    hgt = 34 / squash
    cx, by = 52, 112
    d.ellipse([(cx - w / 2) * S, (by - hgt) * S, (cx + w / 2) * S, by * S], fill=(96, 168, 116, 230))
    d.ellipse([(cx - w / 3) * S, (by - hgt * 0.8) * S, (cx + w / 3) * S, (by - hgt * 0.1) * S],
              fill=(132, 200, 148, 200))
    for dx in (-9, 9):
        d.ellipse([(cx + dx - 3) * S, (by - hgt * 0.62) * S, (cx + dx + 3) * S, (by - hgt * 0.42) * S],
                  fill=(24, 40, 30))
    save(im, f"slime_{i:02d}")


def hound(i: int) -> None:
    im = canvas()
    d = ImageDraw.Draw(im)
    cx = 52
    body = (86, 80, 96)
    # legs
    for k, sx in enumerate((cx - 22, cx - 10, cx + 8, cx + 20)):
        ph = math.sin((i + k * 2) * 0.9) * 5.0
        d.rectangle([(sx + ph) * S, 84 * S, (sx + 6 + ph) * S, 112 * S], fill=(64, 60, 72))
    # torso
    d.ellipse([(cx - 28) * S, 54 * S, (cx + 26) * S, 92 * S], fill=body)
    # neck + head
    d.polygon([((cx + 18) * S, (66) * S), ((cx + 40) * S, (52) * S), ((cx + 44) * S, (76) * S)],
              fill=body)
    d.ellipse([(cx + 30) * S, 48 * S, (cx + 52) * S, 70 * S], fill=body)
    # jaw + eye
    d.polygon([((cx + 42) * S, (62) * S), ((cx + 56) * S, (64) * S), ((cx + 44) * S, (70) * S)],
              fill=(40, 36, 44))
    d.ellipse([(cx + 38) * S, 54 * S, (cx + 44) * S, 60 * S], fill=(236, 60, 60))
    # tail
    tail = math.sin(i * 1.3) * 8.0
    d.line([((cx - 26) * S, 66 * S), ((cx - 44) * S, (50 + tail) * S)], fill=body, width=4 * S)
    # spine ridge
    for k in range(4):
        d.polygon([((cx - 18 + k * 11) * S, 54 * S), ((cx - 13 + k * 11) * S, 42 * S),
                   ((cx - 8 + k * 11) * S, 54 * S)], fill=(120, 112, 130))
    save(im, f"hound_{i:02d}")


def main() -> None:
    print("enemy species")
    for i in range(6):
        armored(i)
        floater(i)
        slime(i)
        hound(i)
    print("  armored/floater/slime/hound x6 frames  104x116")


main()
