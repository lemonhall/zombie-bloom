"""Draw the detected face box on every pose so the numbers can be trusted."""
import os

from PIL import Image, ImageDraw

from measure_face2 import SOURCES, ART, skin, blobs, pick_face  # noqa: E402

OUT = r"E:\development\zombie-bloom\.preview\faces_check.png"

import numpy as np  # noqa: E402


def main() -> None:
    tiles = []
    for name, folder in SOURCES.items():
        path = os.path.join(ART, folder, "image-0.png")
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert("RGBA")
        im = im.crop(im.getbbox())
        a = np.asarray(im)
        face = pick_face(blobs(skin(a)), im.width, im.height)
        canvas = Image.new("RGBA", im.size, (24, 26, 38, 255))
        canvas.alpha_composite(im)
        d = ImageDraw.Draw(canvas)
        if face:
            x0, y0, x1, y1, _ = face
            d.rectangle([x0, y0, x1, y1], outline=(255, 80, 80, 255), width=6)
            d.text((x0 + 8, max(4, y0 - 26)), f"{y1 - y0}px", fill=(255, 220, 120, 255))
        # keep the top half only: that is where the head is
        tiles.append((name, canvas.crop((0, 0, im.width, min(im.height, 520))).convert("RGB")))

    w = sum(t.width for _, t in tiles)
    h = max(t.height for _, t in tiles) + 24
    sheet = Image.new("RGB", (w, h), (18, 20, 30))
    d = ImageDraw.Draw(sheet)
    x = 0
    for name, t in tiles:
        sheet.paste(t, (x, 20))
        d.text((x + 6, 4), name, fill=(210, 215, 230))
        x += t.width
    sheet = sheet.resize((int(sheet.width * 0.45), int(sheet.height * 0.45)), Image.LANCZOS)
    sheet.save(OUT)
    print(OUT, sheet.size)


main()
