"""Face-anchored pose normalisation, calibrated to this art's skin tone.

Face pixel sample: (250, 205, 184). Hoodie is (235, 232, 225) — much lower
saturation. Filter on the peach hue plus a size window, then take the topmost
plausible face blob.
"""
import json
import os
from collections import deque

import numpy as np
from PIL import Image

ART = r"E:\development\zombie-bloom\assets\art"
OUT = r"E:\development\zombie-bloom\tools\pose_metrics.json"

SOURCES = {
    "hero_idle": "hero_b",
    "hero_run_00": "hero_run",
    "hero_run_01": "hero_run_b",
    "hero_jump_00": "hero_jump",
    "hero_fall_00": "hero_fall",
    "hero_hurt_00": "hero_hurt",
    "hero_crouch_00": "hero_crouch",
    "hero_kick_00": "hero_kick",
    "hero_attack_00": "hero_attack",
}


def skin(rgba: np.ndarray) -> np.ndarray:
    rgb = rgba[..., :3].astype(np.int16)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(axis=-1).astype(np.float32)
    mn = rgb.min(axis=-1).astype(np.float32)
    sat = (mx - mn) / np.maximum(mx, 1.0)
    return (rgba[..., 3] > 200) & (r > 200) & (r - b > 28) & (g < r) & \
           (sat > 0.14) & (sat < 0.45) & (g > 120)


def blobs(mask: np.ndarray):
    h, w = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    out = []
    ys, xs = np.nonzero(mask)
    for sy, sx in zip(ys[::4], xs[::4]):
        if seen[sy, sx]:
            continue
        q = deque([(sx, sy)])
        seen[sy, sx] = True
        x0 = x1 = sx
        y0 = y1 = sy
        area = 0
        while q:
            x, y = q.popleft()
            area += 1
            x0, x1 = min(x0, x), max(x1, x)
            y0, y1 = min(y0, y), max(y1, y)
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    q.append((nx, ny))
        out.append((x0, y0, x1, y1, area))
    return out


def pick_face(cands, w, h):
    """Plausible face: modest size, not the whole canvas, near the upper half."""
    keep = []
    for x0, y0, x1, y1, area in cands:
        bw, bh = x1 - x0, y1 - y0
        if not (1400 <= area <= 20000):
            continue
        if not (35 <= bh <= 170 and 30 <= bw <= 190):
            continue
        if y0 > h * 0.55:
            continue
        keep.append((y0, -area, (x0, y0, x1, y1, area)))
    keep.sort()
    return keep[0][2] if keep else None


def main() -> None:
    rows = {}
    for name, folder in SOURCES.items():
        path = os.path.join(ART, folder, "image-0.png")
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert("RGBA")
        im = im.crop(im.getbbox())
        a = np.asarray(im)
        m = skin(a)
        face = pick_face(blobs(m), im.width, im.height)
        if face is None:
            print(f"{name:16s} NO FACE FOUND")
            continue
        x0, y0, x1, y1, area = face
        rows[name] = {"size": list(im.size), "face_h": int(y1 - y0),
                      "face_w": int(x1 - x0), "box": [int(v) for v in (x0, y0, x1, y1)]}
        print(f"{name:16s} {im.size} face {x1-x0}x{y1-y0} @({x0},{y0}) area={area}")

    ref = rows["hero_idle"]["face_h"]
    print("\nface-matched k (idle = 1.000):")
    ks = {}
    for name, r in rows.items():
        ks[name] = round(ref / r["face_h"], 3)
        print(f"  {name:16s} k={ks[name]:.3f}")

    with open(OUT, "w", encoding="utf-8") as f:
        json.dump({"poses": rows, "k": ks}, f, indent=2)
    print("\nwrote", OUT)


main()
