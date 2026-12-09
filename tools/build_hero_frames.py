"""Pack the generated hero poses into uniform, bottom-anchored game textures.

Every pose becomes the same canvas size with the feet on one line, so one
sprite offset works for all of them. `k` equalises the slight scale drift
between separate generations (measured against head width).
"""
import io
import os

from PIL import Image

ART = r"E:\development\zombie-bloom\assets\art"
OUT = r"E:\development\zombie-bloom\assets\hd\hero"
os.makedirs(OUT, exist_ok=True)

CANVAS = (220, 200)
FEET_Y = 198

POSES = [
    ("hero_a", "hero_idle", 1.00),      # placeholder name, replaced below
]

# source dir, animation name, uniform scale vs the idle pose
SOURCES = [
    ("hero_b", "hero_idle", 1.00),
    ("hero_run", "hero_run_00", 0.76),
    ("hero_run_b", "hero_run_01", 0.76),
    ("hero_jump", "hero_jump_00", 0.90),
    ("hero_fall", "hero_fall_00", 0.93),
    ("hero_hurt", "hero_hurt_00", 1.00),
    ("hero_attack", "hero_attack_00", 0.98),
    ("hero_kick", "hero_kick_00", 0.80),
    ("hero_crouch", "hero_crouch_00", 0.79),
    ("hero_sweep", "hero_sweep_00", 0.79),
    ("hero_sword_idle", "hero_sword_idle", 1.00),
    ("hero_sword_attack", "hero_sword_attack_00", 0.98),
    ("hero_knife_idle", "hero_knife_idle", 1.00),
    ("hero_knife_attack", "hero_knife_attack_00", 0.95),
    ("hero_whip_idle", "hero_whip_idle", 1.00),
    ("hero_whip_attack", "hero_whip_attack_00", 1.00),
    ("hero_throw", "hero_throw_00", 1.00),
    ("hero_bare_idle", "hero_bare_idle", 1.00),
    ("bare_run_a", "bare_run_00", 1.00),
    ("bare_run_b", "bare_run_01", 1.00),
    ("bare_jump", "bare_jump_00", 0.98),
    ("bare_fall", "bare_fall_00", 1.00),
    ("bare_hurt", "bare_hurt_00", 1.00),
    ("bare_kick", "bare_kick_00", 0.95),
    ("bare_crouch", "bare_crouch_00", 0.85),
    ("bare_sweep", "bare_sweep_00", 0.85),
]


def load(path: str) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    return im.crop(im.getbbox())


def main() -> None:
    base = load(os.path.join(ART, "hero_b", "image-0.png"))
    base_h = 176.0

    for entry in SOURCES:
        folder, name, k = entry[0], entry[1], entry[2]
        mirror = len(entry) > 3 and entry[3]
        src = os.path.join(ART, folder, "image-0.png")
        if not os.path.exists(src):
            print("missing", src)
            continue
        im = load(src)
        # some generations face right while the rest face left; normalise them
        if mirror:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        target_h = base_h * k
        scale = target_h / im.height
        w = max(1, int(round(im.width * scale)))
        h = max(1, int(round(im.height * scale)))
        im = im.resize((w, h), Image.LANCZOS)

        canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        x = (CANVAS[0] - w) // 2
        y = FEET_Y - h
        canvas.alpha_composite(im, (x, y))
        dst = os.path.join(OUT, name + ".png")
        canvas.save(dst)
        print(f"{name:16s} src={im.size} canvas={CANVAS} y={y}")

    # strip preview on a light background to check scale consistency
    strip = Image.new("RGBA", (CANVAS[0] * len(SOURCES), CANVAS[1]), (30, 32, 46, 255))
    for i, entry in enumerate(SOURCES):
        p = os.path.join(OUT, entry[1] + ".png")
        if os.path.exists(p):
            strip.alpha_composite(Image.open(p), (i * CANVAS[0], 0))
    strip.convert("RGB").save(r"E:\development\zombie-bloom\.preview\hero_poses.png")


main()
