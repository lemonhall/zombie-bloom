"""Depth pieces: structures behind the play area and silhouettes in front of it.

Behind: an arch opening (upper/ground), a barrel vault (crypt), an iron girder
(tower/abyss). In front: columns and chains that pass the camera and sell depth.
Everything is drawn grey so the floor's palette can tint it at runtime.
"""
from __future__ import annotations

import os
import random

from PIL import Image, ImageDraw

OUT = r"E:\development\zombie-bloom\assets\hd\castle\structure"
os.makedirs(OUT, exist_ok=True)
S = 4


def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def save(im: Image.Image, name: str, w: int, h: int) -> None:
    im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    print(f"  {name:14s} {w}x{h}")


def arch() -> None:
    """A pointed arch opening you can see through, in front of the wall."""
    w, h = 112, 176
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    # outer masonry
    d.rectangle([0, 0, 10 * S, h * S], fill=(120, 118, 126, 255))
    d.rectangle([(w - 10) * S, 0, w * S, h * S], fill=(120, 118, 126, 255))
    d.pieslice([0, -40 * S, w * S, 90 * S], 180, 360, fill=(120, 118, 126, 255))
    # the opening
    d.rectangle([10 * S, 30 * S, (w - 10) * S, h * S], fill=(0, 0, 0, 0))
    d.pieslice([10 * S, -28 * S, (w - 10) * S, 88 * S], 180, 360, fill=(0, 0, 0, 0))
    # a hint of light beyond
    d.rectangle([18 * S, 44 * S, (w - 18) * S, h * S], fill=(150, 160, 190, 26))
    save(im, "arch", w, h)


def vault() -> None:
    """Low barrel vault for the crypt."""
    w, h = 128, 72
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.pieslice([-20 * S, 0, (w + 20) * S, 140 * S], 180, 360, fill=(104, 102, 110, 255))
    d.pieslice([-6 * S, 10 * S, (w + 6) * S, 128 * S], 180, 360, fill=(0, 0, 0, 0))
    for x in range(6, w, 16):
        d.line([(x * S, 0), (x * S, h * S)], fill=(88, 86, 94, 255), width=S)
    save(im, "vault", w, h)


def girder() -> None:
    """Iron girder with rivets, for the tower and the abyss."""
    w, h = 160, 28
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 4 * S, w * S, 18 * S], fill=(112, 110, 120, 255))
    d.rectangle([0, 4 * S, w * S, 7 * S], fill=(146, 144, 154, 255))
    d.rectangle([0, 15 * S, w * S, 18 * S], fill=(74, 72, 82, 255))
    for x in range(6, w, 14):
        d.ellipse([x * S, 9 * S, (x + 3) * S, 12 * S], fill=(180, 176, 168, 255))
    # diagonal braces
    for x in range(0, w, 40):
        d.line([(x * S, 18 * S), ((x + 16) * S, 4 * S)], fill=(96, 94, 104, 255), width=2 * S)
    save(im, "girder", w, h)


def column() -> None:
    """Foreground column silhouette: near-black, reads as depth."""
    w, h = 56, 260
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([6 * S, 0, (w - 6) * S, h * S], fill=(10, 10, 14, 235))
    d.rectangle([2 * S, 0, (w - 2) * S, 14 * S], fill=(10, 10, 14, 235))
    d.rectangle([2 * S, (h - 16) * S, (w - 2) * S, h * S], fill=(10, 10, 14, 235))
    d.rectangle([18 * S, 0, 22 * S, h * S], fill=(26, 26, 32, 235))
    save(im, "column", w, h)


def chain() -> None:
    w, h = 14, 240
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    for i in range(0, h, 18):
        d.ellipse([3 * S, i * S, 11 * S, (i + 12) * S], outline=(10, 10, 14, 235), width=2 * S)
    save(im, "chain", w, h)


def lamp() -> None:
    """Hanging lamp that swings in the foreground."""
    w, h = 48, 96
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    d.line([24 * S, 0, 24 * S, 44 * S], fill=(10, 10, 14, 235), width=2 * S)
    d.polygon([(8 * S, 44 * S), (40 * S, 44 * S), (34 * S, 84 * S), (14 * S, 84 * S)],
              fill=(12, 12, 16, 240))
    d.ellipse([17 * S, 52 * S, 31 * S, 72 * S], fill=(255, 196, 110, 210))
    glow = im.filter(ImageFilter.GaussianBlur(6 * S))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(glow)
    out.alpha_composite(im)
    save(out, "lamp", w, h)


def main() -> None:
    print("structures")
    arch()
    vault()
    girder()
    column()
    chain()
    lamp()


from PIL import ImageFilter  # noqa: E402  (used by lamp)

main()
