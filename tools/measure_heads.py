"""Measure a stable body scale per pose so nobody grows while running.

Bbox height is a bad normaliser: a trailing leg or a raised bat stretches it.
We measure the HEAD instead — the widest span in the top part of the figure —
because hat/hair width is the one thing every generation keeps constant.
"""
import json
import os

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


def head_metrics(im: Image.Image) -> dict:
    """Head = the topmost blob before the neck pinch.

    Walk down from the top: width grows while we cross hair/skull, then drops
    sharply at the neck. The widest row before that drop gives head width; the
    drop row gives the chin line.
    """
    a = im.split()[-1]
    w, h = im.size
    px = a.load()
    widths = []
    for y in range(h):
        xs = [x for x in range(w) if px[x, y] > 24]
        widths.append((min(xs), max(xs), len(xs)) if xs else (0, 0, 0))

    top = next((y for y, v in enumerate(widths) if v[2] > 0), 0)
    # scan the top 45% for the max span, then the first strong narrowing below it
    limit = min(h, top + int(h * 0.45))
    best_y, best_w = top, 0
    for y in range(top, limit):
        span = widths[y][1] - widths[y][0]
        if span > best_w:
            best_w, best_y = span, y
    chin = best_y
    for y in range(best_y, limit):
        span = widths[y][1] - widths[y][0]
        if span < best_w * 0.55:
            chin = y
            break
    return {
        "bbox": list(im.getbbox()),
        "head_w": best_w,
        "head_top": top,
        "chin_y": chin,
        "head_h": max(1, chin - top),
    }


def main() -> None:
    rows = {}
    for name, folder in SOURCES.items():
        path = os.path.join(ART, folder, "image-0.png")
        if not os.path.exists(path):
            print("missing", path)
            continue
        im = Image.open(path).convert("RGBA")
        im = im.crop(im.getbbox())
        m = head_metrics(im)
        m["size"] = list(im.size)
        rows[name] = m
        print(f"{name:16s} size={im.size} head_w={m['head_w']:4d} head_h={m['head_h']:4d}")

    ref = rows["hero_idle"]["head_h"]
    print("\nscale to match idle head height:")
    for name, m in rows.items():
        print(f"  {name:16s} k={ref / m['head_h']:.3f}")

    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(rows, f, indent=2)
    print("\nwrote", OUT)


main()
