"""Render head crops at 1:1 so relative body scale can be judged by eye."""
import os

from PIL import Image, ImageDraw

ART = r"E:\development\zombie-bloom\assets\art"
OUT = r"E:\development\zombie-bloom\.preview\heads.png"

SOURCES = [
    ("idle", "hero_b"),
    ("run_a", "hero_run"),
    ("run_b", "hero_run_b"),
    ("jump", "hero_jump"),
    ("fall", "hero_fall"),
    ("hurt", "hero_hurt"),
    ("crouch", "hero_crouch"),
    ("kick", "hero_kick"),
    ("attack", "hero_attack"),
]

CROP_H = 300  # native pixels from the top of the bbox
PAD = 10


def main() -> None:
    tiles = []
    for label, folder in SOURCES:
        p = os.path.join(ART, folder, "image-0.png")
        if not os.path.exists(p):
            continue
        im = Image.open(p).convert("RGBA")
        im = im.crop(im.getbbox())
        head = im.crop((0, 0, im.width, min(CROP_H, im.height)))
        tiles.append((label, head, im.size))

    w = sum(t[1].width for t in tiles) + PAD * (len(tiles) + 1)
    h = CROP_H + 40
    sheet = Image.new("RGB", (w, h), (22, 24, 36))
    d = ImageDraw.Draw(sheet)
    x = PAD
    for label, head, size in tiles:
        bg = Image.new("RGBA", head.size, (22, 24, 36, 255))
        bg.alpha_composite(head)
        sheet.paste(bg.convert("RGB"), (x, 24))
        d.text((x + 4, 8), f"{label} {size[0]}x{size[1]}", fill=(220, 225, 240))
        x += head.width + PAD
    sheet.save(OUT)
    print(OUT, sheet.size)


main()
