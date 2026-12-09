"""Normalise pose scale by FACE height.

Skin is the one feature every generation renders the same way, and the face is
the largest skin blob near the top of the figure. Scaling each pose so the
face is the same pixel height fixes "she grows when she runs".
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


def skin_mask(rgba: np.ndarray) -> np.ndarray:
    rgb = rgba[..., :3].astype(np.float32) / 255.0
    a = rgba[..., 3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(axis=-1)
    mn = rgb.min(axis=-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    # peach / light tan: red dominant, decent value, not grey
    m = (r > 0.62) & (r > g + 0.06) & (g > b) & (sat > 0.10) & (sat < 0.55) & (a > 120)
    return m


def largest_blob(mask: np.ndarray) -> tuple[int, int, int, int, float]:
    """Returns (x0, y0, x1, y1, area) of the biggest 4-connected skin region."""
    h, w = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    best = (0, 0, 0, 0, 0)
    for sy in range(0, h, 6):
        for sx in range(0, w, 6):
            if not mask[sy, sx] or seen[sy, sx]:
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
            if area > best[4]:
                best = (x0, y0, x1, y1, area)
    return best


def main() -> None:
    rows = {}
    for name, folder in SOURCES.items():
        path = os.path.join(ART, folder, "image-0.png")
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert("RGBA")
        im = im.crop(im.getbbox())
        arr = np.asarray(im)
        m = skin_mask(arr)
        x0, y0, x1, y1, area = largest_blob(m)
        face_h = max(1, y1 - y0)
        rows[name] = {"size": list(im.size), "face_h": face_h,
                      "face_box": [int(x0), int(y0), int(x1), int(y1)], "area": int(area)}
        print(f"{name:16s} size={im.size} face_h={face_h:3d} box=({x0},{y0},{x1},{y1}) area={area}")

    ref = rows["hero_idle"]["face_h"]
    print("\nscale factors (face-matched to idle):")
    ks = {}
    for name, r in rows.items():
        ks[name] = round(ref / r["face_h"], 3)
        print(f"  {name:16s} k={ks[name]:.3f}")

    with open(OUT, "w", encoding="utf-8") as f:
        json.dump({"faces": rows, "k": ks}, f, indent=2)
    print("\nwrote", OUT)


main()
