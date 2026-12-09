"""Hair-width normaliser: the head silhouette in the top band of the figure.

Arms start below the head, so a band across the top ~18% of the bbox measures
hair only. Median span in that band is stable across poses; bbox height is not.
"""
import json
import os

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


def band_span(im: Image.Image, lo: float, hi: float) -> float:
    a = np.asarray(im.split()[-1]) > 24
    h = a.shape[0]
    spans = []
    for y in range(int(h * lo), int(h * hi)):
        xs = np.nonzero(a[y])[0]
        if xs.size:
            spans.append(xs.max() - xs.min())
    if not spans:
        return 0.0
    return float(np.median(spans))


def main() -> None:
    rows = {}
    for name, folder in SOURCES.items():
        path = os.path.join(ART, folder, "image-0.png")
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert("RGBA")
        im = im.crop(im.getbbox())
        full = float((np.asarray(im.split()[-1]) > 24).any(axis=1).sum())
        rows[name] = {
            "size": list(im.size),
            "band_02_18": round(band_span(im, 0.02, 0.18), 1),
            "band_05_22": round(band_span(im, 0.05, 0.22), 1),
            "body_h": full,
        }
        print(f"{name:16s} {im.size} band=.02-.18 {rows[name]['band_02_18']:6.1f} "
              f"band=.05-.22 {rows[name]['band_05_22']:6.1f} body_rows={full:.0f}")

    ref = rows["hero_idle"]["band_05_22"]
    print("\nk (band .05-.22 vs idle):")
    ks = {}
    for name, r in rows.items():
        ks[name] = round(ref / r["band_05_22"], 3)
        print(f"  {name:16s} k={ks[name]:.3f}")

    with open(OUT, "w", encoding="utf-8") as f:
        json.dump({"poses": rows, "k": ks}, f, indent=2)
    print("\nwrote", OUT)


main()
