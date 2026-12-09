"""Weapon looks: per-weapon idle/attack frames, arc colour, HUD toast."""
import io

P = r"E:\development\zombie-bloom"
E = []


def edit(rel, old, new):
    E.append((rel, old, new))


# ------------------------------------------------------------------ frames
edit("tools/build_hero_frames.py",
     '''    ("hero_sweep", "hero_sweep_00", 0.79),''',
     '''    ("hero_sweep", "hero_sweep_00", 0.79),
    ("hero_sword_idle", "hero_sword_idle", 1.00),
    ("hero_sword_attack", "hero_sword_attack_00", 0.98),
    ("hero_knife_idle", "hero_knife_idle", 1.00),
    ("hero_knife_attack", "hero_knife_attack_00", 0.95),''')

# ------------------------------------------------------------------ sprite sheet
edit("scripts/util/sprite_sheet.gd",
     '''static func hero_frames() -> SpriteFrames:
	var idle: Texture2D = _tex(HERO_DIR + "/hero_idle.png")''',
     '''static func hero_frames(weapon: String = "bat") -> SpriteFrames:
	var idle: Texture2D = _tex(HERO_DIR + "/hero_idle.png")
	var attack_frames: Array = _seq(HERO_DIR + "/hero_attack", 4, idle)
	match weapon:
		"sword":
			idle = _tex(HERO_DIR + "/hero_sword_idle.png")
			attack_frames = _seq(HERO_DIR + "/hero_sword_attack", 2, idle)
		"knife":
			idle = _tex(HERO_DIR + "/hero_knife_idle.png")
			attack_frames = _seq(HERO_DIR + "/hero_knife_attack", 2, idle)''')

edit("scripts/util/sprite_sheet.gd",
     '''	_add(sf, "attack", _seq(HERO_DIR + "/hero_attack", 4, idle), 16.0, false)''',
     '''	_add(sf, "attack", attack_frames, 16.0, false)''')

# ------------------------------------------------------------------ player
edit("scripts/actors/player.gd",
     '''	sprite.sprite_frames = SpriteSheet.hero_frames()
	sprite.play("idle")''',
     '''	sprite.sprite_frames = SpriteSheet.hero_frames(Game.weapon)
	sprite.play("idle")
	Game.weapon_changed.connect(_on_weapon_changed)''')

edit("scripts/actors/player.gd",
     '''func _handle_sub() -> void:''',
     '''func _on_weapon_changed(_id: String) -> void:
	if sprite == null:
		return
	var anim := sprite.animation
	sprite.sprite_frames = SpriteSheet.hero_frames(Game.weapon)
	if sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
	else:
		sprite.play("idle")


## Short on-screen message; the HUD owns the label.
func _toast(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("toast"):
		hud.toast(text)


func _handle_sub() -> void:''')

edit("scripts/actors/player.gd",
     '''	if _sub_cd > 0.0:
		return
	if Game.sub == "" or Game.hearts <= 0:
		return
	if state == State.HURT or state == State.DEAD:
		return
	if not (Input.is_action_just_pressed("sub") or Input.is_action_pressed("sub")):
		return''',
     '''	if _sub_cd > 0.0:
		return
	if state == State.HURT or state == State.DEAD:
		return
	if not (Input.is_action_just_pressed("sub") or Input.is_action_pressed("sub")):
		return
	if Game.sub == "":
		_sub_cd = 0.5
		_toast("NO SUB WEAPON - BREAK A CANDLE")
		return
	if Game.hearts <= 0:
		_sub_cd = 0.5
		_toast("NEED HEARTS")
		return''')

edit("scripts/actors/player.gd",
     '''	s.modulate = Color(0.9, 0.97, 1.0, 0.0)''',
     '''	var tint: Color = WEAPON_ARC.get(Game.weapon, WEAPON_ARC["bat"])
	s.modulate = Color(tint.r, tint.g, tint.b, 0.0)''')

edit("scripts/actors/player.gd",
     '''const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")''',
     '''const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")
const WEAPON_ARC := {
	"bat": Color(0.90, 0.97, 1.00),
	"knife": Color(0.72, 0.90, 1.00),
	"sword": Color(1.00, 0.90, 0.66),
}''')

# ------------------------------------------------------------------ hud
edit("scripts/ui/hud.gd",
     '''@onready var sub_weapon: Label = $Root/SubWeapon''',
     '''@onready var sub_weapon: Label = $Root/SubWeapon
@onready var toast_label: Label = $Root/Toast

var _first_weapon := true''')

edit("scripts/ui/hud.gd",
     '''func _on_weapon(id: String) -> void:
	weapon.text = Weapons.label(id)''',
     '''func _on_weapon(id: String) -> void:
	weapon.text = Weapons.label(id)
	if _first_weapon:
		_first_weapon = false
		return
	toast("EQUIPPED: " + Weapons.label(id))''')

edit("scripts/ui/hud.gd",
     '''func flash() -> void:''',
     '''func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(1.1)
	t.tween_property(toast_label, "modulate:a", 0.0, 0.5)


func flash() -> void:''')


def main() -> int:
    bad = 0
    for rel, old, new in E:
        path = P + "\\" + rel.replace("/", "\\")
        with io.open(path, encoding="utf-8") as f:
            text = f.read()
        n = text.count(old)
        if n != 1:
            print(f"SKIP {rel}: {n} matches for {old[:60]!r}")
            bad += 1
            continue
        with io.open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text.replace(old, new))
    print(f"applied {len(E) - bad}/{len(E)}")
    return 1 if bad else 0


raise SystemExit(main())
