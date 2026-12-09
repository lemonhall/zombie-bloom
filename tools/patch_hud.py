"""Add the vignette node to the HUD scene and shrink blood particles."""
import io

HUD = r"E:\development\zombie-bloom\scenes\ui\hud.tscn"
ZOM = r"E:\development\zombie-bloom\scenes\actors\zombie.tscn"

t = io.open(HUD, encoding="utf-8").read()
t = t.replace("[gd_scene load_steps=4 format=3]", "[gd_scene load_steps=5 format=3]")
heart = '[ext_resource type="Texture2D" path="res://assets/hd/ui/heart_full.png" id="2_heart"]'
t = t.replace(
    heart,
    heart + '\n[ext_resource type="Texture2D" path="res://assets/hd/ui/vignette.png" id="3_vig"]',
)
flash = '[node name="Flash" type="ColorRect" parent="Root"]'
vig = (
    '[node name="Vignette" type="TextureRect" parent="Root"]\n'
    "layout_mode = 0\n"
    "offset_right = 640.0\n"
    "offset_bottom = 360.0\n"
    "mouse_filter = 2\n"
    'texture = ExtResource("3_vig")\n\n' + flash
)
assert flash in t
t = t.replace(flash, vig)
io.open(HUD, "w", encoding="utf-8", newline="\n").write(t)

s = io.open(ZOM, encoding="utf-8").read()
s = s.replace("amount = 12", "amount = 9").replace("scale_amount_max = 2.2", "scale_amount_max = 1.4")
io.open(ZOM, "w", encoding="utf-8", newline="\n").write(s)
print("hud + zombie patched")
