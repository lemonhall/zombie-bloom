"""Item art: candle, pickups (heart / potion / dagger / weapons), projectile.

Same smooth-shaded look as the rest of the HD set: draw at 4x with
anti-aliasing, downscale with Lanczos.
"""
from __future__ import annotations

import math
import os

from PIL import Image, ImageDraw, ImageFilter

OUT = r"E:\development\zombie-bloom\assets\hd\items"
os.makedirs(OUT, exist_ok=True)
S = 4


def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def finish(im: Image.Image, name: str, w: int, h: int) -> None:
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    print(f"  {name:16s} {w}x{h}")


# ---------------------------------------------------------------- candle
def candle(frame: int) -> None:
    w, h = 18, 40
    im = canvas(w, h)
    d = ImageDraw.Draw(im)

    # holder
    d.rectangle([5 * S, 34 * S, 13 * S, 38 * S], fill=(120, 104, 78, 255))
    d.rectangle([4 * S, 33 * S, 14 * S, 34 * S], fill=(150, 132, 100, 255))
    # wax body with drips
    d.rectangle([7 * S, 16 * S, 12 * S, 33 * S], fill=(232, 226, 206, 255))
    d.rectangle([7 * S, 16 * S, 8 * S, 33 * S], fill=(248, 244, 228, 255))
    d.rectangle([11 * S, 20 * S, 12 * S, 27 * S], fill=(206, 198, 176, 255))
    d.rectangle([6 * S, 25 * S, 7 * S, 30 * S], fill=(232, 226, 206, 255))
    # wick
    d.line([9.5 * S, 16 * S, 9.5 * S, 12 * S], fill=(60, 46, 40, 255), width=1 * S)

    # flame: two shapes, slightly different per frame
    wobble = 0.0 if frame == 0 else 1.2
    fx = 9.5 * S + wobble * S * 0.4
    d.ellipse([fx - 3.2 * S, 4 * S, fx + 3.2 * S, 14 * S], fill=(255, 168, 64, 255))
    d.ellipse([fx - 1.8 * S, 6 * S - wobble * S * 0.5, fx + 1.8 * S, 12.5 * S], fill=(255, 232, 150, 255))
    d.ellipse([fx - 0.9 * S, 8 * S, fx + 0.9 * S, 11.5 * S], fill=(255, 255, 240, 255))

    lit = im.filter(ImageFilter.GaussianBlur(2 * S))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(lit)
    out.alpha_composite(im)
    finish(out, f"candle_{frame}", w, h)


# ---------------------------------------------------------------- pickups
def heart() -> None:
    w, h = 14, 13
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.ellipse([1 * S, 1 * S, 7 * S, 7 * S], fill=(214, 40, 62, 255))
    d.ellipse([6 * S, 1 * S, 12 * S, 7 * S], fill=(214, 40, 62, 255))
    d.polygon([(1.5 * S, 5 * S), (12.5 * S, 5 * S), (7 * S, 12 * S)], fill=(214, 40, 62, 255))
    d.ellipse([2.5 * S, 2.5 * S, 5 * S, 4.5 * S], fill=(255, 170, 178, 255))
    finish(im, "pickup_heart", w, h)


def potion() -> None:
    w, h = 12, 18
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    # neck + cork
    d.rectangle([4.5 * S, 1 * S, 7.5 * S, 5 * S], fill=(196, 206, 214, 255))
    d.rectangle([4 * S, 0.5 * S, 8 * S, 2 * S], fill=(120, 92, 60, 255))
    # body
    d.ellipse([1.5 * S, 4.5 * S, 10.5 * S, 17 * S], fill=(206, 214, 222, 235))
    # liquid
    d.ellipse([2.6 * S, 8 * S, 9.4 * S, 16 * S], fill=(206, 54, 78, 255))
    d.ellipse([4 * S, 9 * S, 5.6 * S, 11.5 * S], fill=(255, 150, 150, 200))
    d.arc([1.5 * S, 4.5 * S, 10.5 * S, 17 * S], 200, 340, fill=(240, 246, 252, 255), width=1 * S)
    finish(im, "pickup_potion", w, h)


def dagger_icon() -> None:
    w, h = 22, 8
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.polygon([(1 * S, 4 * S), (14 * S, 2 * S), (20 * S, 4 * S), (14 * S, 6 * S)],
              fill=(198, 210, 224, 255))
    d.polygon([(1 * S, 4 * S), (14 * S, 2.6 * S), (14 * S, 4 * S)], fill=(236, 244, 252, 255))
    d.rectangle([0.5 * S, 2.5 * S, 3 * S, 5.5 * S], fill=(120, 84, 52, 255))
    finish(im, "pickup_dagger", w, h)


def weapon_icon(name: str, length: int, thick: float, colour: tuple, shine: tuple) -> None:
    w, h = length, 12
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    grip = 4
    d.rectangle([0.5 * S, 5.5 * S - thick * S / 2, grip * S, 5.5 * S + thick * S / 2],
                fill=(96, 70, 46, 255))
    d.rectangle([grip * S, 3.2 * S, (grip + 1.2) * S, 8 * S], fill=(150, 116, 70, 255))
    d.ellipse([(grip + 1) * S, 5.5 * S - thick * S * 0.9, (w - 2) * S, 5.5 * S + thick * S * 0.9],
              fill=colour)
    d.ellipse([(grip + 2) * S, 5.5 * S - thick * S * 0.9, (w - 3) * S, 4.6 * S], fill=shine)
    finish(im, name, w, h)


# ---------------------------------------------------------------- projectile
def dagger_proj() -> None:
    w, h = 24, 8
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.polygon([(2 * S, 4 * S), (16 * S, 2 * S), (22 * S, 4 * S), (16 * S, 6 * S)],
              fill=(210, 222, 236, 255))
    d.polygon([(2 * S, 4 * S), (16 * S, 2.6 * S), (16 * S, 4 * S)], fill=(246, 252, 255, 255))
    d.rectangle([0.5 * S, 2.5 * S, 3 * S, 5.5 * S], fill=(120, 84, 52, 255))
    glow = im.filter(ImageFilter.GaussianBlur(2 * S))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(glow)
    out.alpha_composite(im)
    finish(out, "dagger_proj", w, h)


def main() -> None:
    print("items")
    candle(0)
    candle(1)
    heart()
    potion()
    dagger_icon()
    weapon_icon("pickup_bat", 28, 3.4, (176, 186, 198, 255), (226, 234, 244, 255))
    weapon_icon("pickup_knife", 20, 2.0, (206, 218, 232, 255), (248, 252, 255, 255))
    weapon_icon("pickup_sword", 34, 2.4, (222, 230, 210, 255), (255, 255, 240, 255))
    dagger_proj()
    print("done ->", OUT)


main()
