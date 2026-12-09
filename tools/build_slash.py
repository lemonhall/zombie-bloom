"""HD attack arc: a crescent swipe that pops for a frame or two on every slash."""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

OUT = r"E:\development\zombie-bloom\assets\hd\fx"
os.makedirs(OUT, exist_ok=True)

S = 4
W = H = 160
im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
d = ImageDraw.Draw(im)

cx, cy = W * S * 0.30, H * S * 0.50
r_in, r_out = 46 * S, 76 * S

for i in range(46):
    t = i / 45.0
    a0 = math.radians(-72 + t * 144)
    a1 = math.radians(-72 + (t + 1.0 / 45.0) * 144)
    thick = 0.35 + 0.65 * math.sin(t * math.pi)
    ri = r_in + (1.0 - thick) * 12 * S
    ro = r_out - (1.0 - thick) * 6 * S
    pts = []
    for k in range(9):
        a = a0 + (a1 - a0) * k / 8.0
        pts.append((cx + math.cos(a) * ro, cy + math.sin(a) * ro))
    for k in range(9):
        a = a1 + (a0 - a1) * k / 8.0
        pts.append((cx + math.cos(a) * ri, cy + math.sin(a) * ri))
    alpha = int(70 + 175 * math.sin(t * math.pi))
    d.polygon(pts, fill=(214, 240, 255, alpha))

out = im.resize((W, H), Image.LANCZOS)
glow = out.filter(ImageFilter.GaussianBlur(4))
res = Image.new("RGBA", (W, H), (0, 0, 0, 0))
res.alpha_composite(glow)
res.alpha_composite(out)
res.save(os.path.join(OUT, "slash.png"))
print("slash ready", res.size)
