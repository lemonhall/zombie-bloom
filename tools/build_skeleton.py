"""Skeleton frames for the bone thrower: 104x116, same canvas as the zombies.

Frames 0-5:  idle A, idle B, throw wind-up, throw release, hurt, collapse.
"""
from __future__ import annotations

import math
import os

from PIL import Image, ImageDraw

OUT = r"E:\development\zombie-bloom\assets\hd\skeleton"
os.makedirs(OUT, exist_ok=True)
W, H = 104, 116
S = 4

BONE = (222, 220, 204)
BONE_D = (172, 170, 156)
BONE_S = (128, 126, 116)
EYE = (196, 58, 52)


def canvas() -> Image.Image:
    return Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))


def limb(d: ImageDraw.ImageDraw, x0: float, y0: float, x1: float, y1: float, w: float = 3.0) -> None:
    d.line([(x0 * S, y0 * S), (x1 * S, y1 * S)], fill=BONE, width=int(w * S))
    d.line([(x0 * S, y0 * S), (x1 * S, y1 * S)], fill=BONE_D, width=max(1, int(w * S * 0.4)))


def skull(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float = 11.0) -> None:
    d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], fill=BONE)
    d.ellipse([(cx - r * 0.8) * S, (cy - r * 0.7) * S, (cx + r * 0.8) * S, (cy + r * 0.2) * S], fill=BONE_D)
    # jaw
    d.rectangle([(cx - r * 0.6) * S, (cy + r * 0.35) * S, (cx + r * 0.6) * S, (cy + r * 0.95) * S], fill=BONE)
    for i in range(3):
        ox = (cx - r * 0.45 + i * r * 0.45) * S
        d.line([(ox, (cy + r * 0.4) * S), (ox, (cy + r * 0.9) * S)], fill=BONE_S, width=S)
    # eye sockets
    d.ellipse([(cx - r * 0.55) * S, (cy - r * 0.35) * S, (cx - r * 0.1) * S, (cy + r * 0.05) * S], fill=EYE)
    d.ellipse([(cx + r * 0.1) * S, (cy - r * 0.35) * S, (cx + r * 0.55) * S, (cy + r * 0.05) * S], fill=EYE)


def ribcage(d: ImageDraw.ImageDraw, cx: float, cy: float) -> None:
    d.line([(cx * S, (cy - 4) * S), (cx * S, (cy + 26) * S)], fill=BONE_D, width=3 * S)
    for i in range(5):
        y = cy + 2 + i * 5
        w = 13 - abs(i - 2) * 1.6
        d.arc([(cx - w) * S, (y - 3) * S, (cx + w) * S, (y + 5) * S], 200, 340,
              fill=BONE, width=3 * S)


def pelvis(d: ImageDraw.ImageDraw, cx: float, cy: float) -> None:
    d.ellipse([(cx - 10) * S, (cy - 4) * S, (cx + 10) * S, (cy + 6) * S], outline=BONE, width=3 * S)
    d.line([(cx * S, (cy + 2) * S), (cx * S, (cy + 10) * S)], fill=BONE_D, width=2 * S)


def frame(index: int) -> Image.Image:
    im = canvas()
    d = ImageDraw.Draw(im)
    cx = 52
    # pose variations: swing phase, throw wind-up/release, hit, collapse
    sway = math.sin(index * 1.1) * 2.0
    arm_back = 0.0
    arm_fwd = 0.0
    tilt = 0.0
    if index == 2:
        arm_back = 26.0
    elif index == 3:
        arm_fwd = 30.0
    elif index == 4:
        tilt = 8.0
    elif index == 5:
        tilt = 34.0

    top = 20.0 + tilt
    skull(d, cx + sway, top)
    neck_y = top + 13
    ribcage(d, cx + sway, neck_y + 6)
    pelvis(d, cx + sway, neck_y + 40)

    # legs
    limb(d, cx + sway - 4, neck_y + 44, cx - 7, 108, 3.4)
    limb(d, cx + sway + 4, neck_y + 44, cx + 8, 108, 3.4)

    # arms: shoulder -> elbow -> hand, with the throwing arm animated
    sh_y = neck_y + 12
    # back arm
    limb(d, cx + sway - 8, sh_y, cx - 18, sh_y + 14, 3.0)
    limb(d, cx - 18, sh_y + 14, cx - 16, sh_y + 28, 2.6)
    # throwing arm
    hx = cx + 14 + arm_fwd - arm_back
    hy = sh_y + 6 - arm_fwd * 0.5 + arm_back * 0.3
    limb(d, cx + sway + 8, sh_y, cx + 16, sh_y + 8, 3.0)
    limb(d, cx + 16, sh_y + 8, hx, hy, 2.6)
    # the bone he is about to throw
    if index in (0, 1, 2):
        d.line([(hx * S, (hy - 6) * S), ((hx + 12) * S, (hy + 4) * S)], fill=BONE, width=3 * S)
        d.ellipse([(hx - 2) * S, (hy - 9) * S, (hx + 4) * S, (hy - 3) * S], fill=BONE)
    return im


def main() -> None:
    print("skeleton")
    for i in range(6):
        im = frame(i)
        im.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, f"bone_{i:02d}.png"))
    print("  bone_00..05  104x116")


main()
