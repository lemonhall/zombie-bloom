"""Add a moonlit rim to the shadow zombies and generate the vignette."""
import io

P = r"E:\development\zombie-bloom\tools\build_hd_assets.py"
t = io.open(P, encoding="utf-8").read()
start = t.index("def capsule(")
end = t.index("FRAMES = 6")

new = '''def draw_seg(d, p0, p1, r, fill):
    d.line([p0, p1], fill=fill, width=int(r * 2), joint="curve")
    d.ellipse([p0[0] - r, p0[1] - r, p0[0] + r, p0[1] + r], fill=fill)
    d.ellipse([p1[0] - r, p1[1] - r, p1[0] + r, p1[1] + r], fill=fill)


def shadow_zombie(kind: str, frame: int, frames: int, height: int) -> Image.Image:
    """Hunched silhouette with a moonlit rim, animated by joint angles."""
    S = 3
    W = int(height * 1.0)
    H = int(height * 1.12)
    im = new(W * S, H * S)
    d = ImageDraw.Draw(im)
    body = (7, 7, 13, 255)
    rim = (78, 102, 158, 160)

    p = frame / frames * math.tau
    lean = {"walker": 0.10, "runner": 0.26, "brute": 0.06}[kind]

    cx = (W / 2 + math.sin(p) * height * 0.015) * S
    hip_y = (H - height * 0.44) * S
    chest_y = hip_y - height * 0.30 * S
    head_r = height * 0.115 * S
    head_x = cx + lean * height * 0.45 * S
    head_y = chest_y - height * 0.16 * S + math.sin(p * 2) * height * 0.008 * S

    segs = []
    for side in (-1, 1):
        ph = p + (0 if side > 0 else math.pi)
        stride = math.sin(ph) * height * 0.16
        lift = max(0.0, math.cos(ph)) * height * 0.10
        hipx = cx + side * height * 0.055 * S
        footx = hipx + stride * S
        footy = (H - 4) * S - lift * S
        kneex = (hipx + footx) / 2 + side * height * 0.02 * S
        kneey = (hip_y + footy) / 2
        segs.append(((hipx, hip_y), (kneex, kneey), height * 0.052 * S))
        segs.append(((kneex, kneey), (footx, footy), height * 0.045 * S))

    segs.append(((cx, hip_y), (cx + lean * height * 0.30 * S, chest_y), height * 0.105 * S))

    for side in (-1, 1):
        ph = p + (0.6 if side > 0 else math.pi + 0.6)
        sh_x = cx + side * height * 0.095 * S
        sh_y = chest_y + height * 0.02 * S
        reach = {"walker": 0.26, "runner": 0.34, "brute": 0.20}[kind]
        hand_x = sh_x - height * reach * S * 0.7 + math.sin(ph) * height * 0.05 * S
        hand_y = sh_y + height * reach * S + max(0.0, math.sin(ph)) * height * 0.05 * S
        elbow_x = (sh_x + hand_x) / 2 + side * height * 0.02 * S
        elbow_y = (sh_y + hand_y) / 2
        segs.append(((sh_x, sh_y), (elbow_x, elbow_y), height * 0.040 * S))
        segs.append(((elbow_x, elbow_y), (hand_x, hand_y), height * 0.034 * S))

    for a, b, r in segs:
        draw_seg(d, a, b, r + 2.0 * S, rim)
    d.ellipse([head_x - head_r - 2.0 * S, head_y - head_r * 1.05 - 2.0 * S,
               head_x + head_r + 2.0 * S, head_y + head_r * 1.05 + 2.0 * S], fill=rim)
    for a, b, r in segs:
        draw_seg(d, a, b, r, body)
    d.ellipse([head_x - head_r, head_y - head_r * 1.05, head_x + head_r, head_y + head_r * 1.05], fill=body)
    d.ellipse([head_x - head_r * 0.55, head_y + head_r * 0.45,
               head_x + head_r * 0.55, head_y + head_r * 1.25], fill=body)

    out = down(im, (W, H))

    e = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ed = ImageDraw.Draw(e)
    eye_y = head_y / S + head_r / S * 0.05
    eye_dx = head_r / S * 0.42
    for sx in (-1, 1):
        x = head_x / S - lean * height * 0.06 + sx * eye_dx
        ed.ellipse([x - 2.4, eye_y - 2.4, x + 2.4, eye_y + 2.4], fill=(255, 74, 62, 240))
    glow = e.filter(ImageFilter.GaussianBlur(3.0))
    out.alpha_composite(glow)
    out.alpha_composite(e)
    return out


'''

t = t[:start] + new + t[end:]

t = t.replace('print("hd assets ready")', '''vig = new(640, 360)
vd = ImageDraw.Draw(vig)
for i in range(52):
    vd.rectangle([i * 2, i, 640 - i * 2, 360 - i], outline=(2, 3, 8, int(i * 4.6)), width=2)
vig = vig.filter(ImageFilter.GaussianBlur(10))
vig.save(os.path.join(HD, "ui", "vignette.png"))

print("hd assets ready")''')

io.open(P, "w", encoding="utf-8", newline="\n").write(t)
print("patched")
