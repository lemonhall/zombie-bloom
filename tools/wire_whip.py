"""Wire the whip weapon, the lash effect and the throw pose."""
import io

P = r"E:\development\zombie-bloom"
E = []


def edit(rel, old, new):
    E.append((rel, old, new))


# ------------------------------------------------------------------ frames
edit("tools/build_hero_frames.py",
     '''    ("hero_knife_attack", "hero_knife_attack_00", 0.95),''',
     '''    ("hero_knife_attack", "hero_knife_attack_00", 0.95),
    ("hero_whip_idle", "hero_whip_idle", 1.00),
    ("hero_whip_attack", "hero_whip_attack_00", 1.00),
    ("hero_throw", "hero_throw_00", 1.00),
    ("hero_bare_idle", "hero_bare_idle", 1.00),''')

# ------------------------------------------------------------------ weapons table
edit("scripts/game/weapons.gd",
     '''	"bat": {
		"label": "BAT",
		"dmg": 1.00,     # multiplier on the combo's damage
		"speed": 1.00,   # multiplier on wind-up / active window
		"reach": 1.00,   # multiplier on the arc
	},
	"knife": {
		"label": "KNIFE",
		"dmg": 0.60,
		"speed": 0.72,
		"reach": 0.82,
	},
	"sword": {
		"label": "SWORD",
		"dmg": 1.70,
		"speed": 1.28,
		"reach": 1.22,
	},''',
     '''	"bat": {
		"label": "BAT",
		"dmg": 1.00,     # multiplier on the combo's damage
		"speed": 1.00,   # multiplier on wind-up / active window
		"reach": 1.00,   # multiplier on the arc
		"hit_len": 38.0, "hit_h": 44.0, "hit_off": 28.0,
	},
	"knife": {
		"label": "KNIFE",
		"dmg": 0.60,
		"speed": 0.72,
		"reach": 0.82,
		"hit_len": 30.0, "hit_h": 40.0, "hit_off": 22.0,
	},
	"sword": {
		"label": "SWORD",
		"dmg": 1.70,
		"speed": 1.28,
		"reach": 1.22,
		"hit_len": 48.0, "hit_h": 46.0, "hit_off": 34.0,
	},
	"whip": {
		"label": "WHIP",
		"dmg": 1.15,
		"speed": 1.05,
		"reach": 1.00,
		"hit_len": 140.0, "hit_h": 40.0, "hit_off": 76.0,
	},''')

edit("scripts/game/weapons.gd",
     '''const ORDER := ["bat", "knife", "sword"]''',
     '''const ORDER := ["bat", "knife", "sword", "whip"]''')

# ------------------------------------------------------------------ sprite sheet
edit("scripts/util/sprite_sheet.gd",
     '''		"knife":
			idle = _tex(HERO_DIR + "/hero_knife_idle.png")
			attack_frames = _seq(HERO_DIR + "/hero_knife_attack", 2, idle)''',
     '''		"knife":
			idle = _tex(HERO_DIR + "/hero_knife_idle.png")
			attack_frames = _seq(HERO_DIR + "/hero_knife_attack", 2, idle)
		"whip":
			idle = _tex(HERO_DIR + "/hero_whip_idle.png")
			attack_frames = _seq(HERO_DIR + "/hero_whip_attack", 2, idle)''')

edit("scripts/util/sprite_sheet.gd",
     '''	_add(sf, "sweep", _seq(HERO_DIR + "/hero_sweep", 2, idle), 12.0, false)''',
     '''	_add(sf, "sweep", _seq(HERO_DIR + "/hero_sweep", 2, idle), 12.0, false)
	_add(sf, "throw", _seq(HERO_DIR + "/hero_throw", 2, idle), 10.0, false)''')

# ------------------------------------------------------------------ pickup
edit("scripts/pickups/pickup.gd",
     '''	"sword": preload("res://assets/hd/items/pickup_sword.png"),''',
     '''	"sword": preload("res://assets/hd/items/pickup_sword.png"),
	"whip": preload("res://assets/hd/items/pickup_whip.png"),''')

# ------------------------------------------------------------------ level: whip drop
edit("scripts/world/level.gd",
     '''	{"x": 111, "drop": "sword"},''',
     '''	{"x": 95, "drop": "whip"},
	{"x": 111, "drop": "sword"},''')

# ------------------------------------------------------------------ player
edit("scripts/actors/player.gd",
     '''const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")''',
     '''const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")
const LASH_SCENE := preload("res://scenes/combat/whip_lash.tscn")''')

edit("scripts/actors/player.gd",
     '''var _sub_cd := 0.0''',
     '''var _sub_cd := 0.0
var _throw_t := 0.0
var _hit_off := 28.0''')

edit("scripts/actors/player.gd",
     '''	_sub_cd = maxf(_sub_cd - delta, 0.0)''',
     '''	_sub_cd = maxf(_sub_cd - delta, 0.0)
	_throw_t = maxf(_throw_t - delta, 0.0)''')

edit("scripts/actors/player.gd",
     '''	if _attack_t >= float(_cfg["from"]) and _attack_t <= float(_cfg["to"]):
		hitbox.position = Vector2(facing * 28.0, float(_cfg["hit_y"]))
		_attack_query()''',
     '''	if _attack_t >= float(_cfg["from"]) and _attack_t <= float(_cfg["to"]):
		hitbox.position = Vector2(facing * _hit_off, float(_cfg["hit_y"]))
		_attack_query()''')

edit("scripts/actors/player.gd",
     '''	_apply_weapon(_cfg)
	_atk_step = step
	state = State.ATTACK
	_attack_t = 0.0
	_hit_ids.clear()
	hitbox.position = Vector2(facing * 28.0, float(_cfg["hit_y"]))''',
     '''	_apply_weapon(_cfg)
	_atk_step = step
	state = State.ATTACK
	_attack_t = 0.0
	_hit_ids.clear()
	var w: Dictionary = Weapons.get_weapon(Game.weapon)
	var sh := hit_shape.shape as RectangleShape2D
	if sh:
		sh.size = Vector2(float(w["hit_len"]), float(w["hit_h"]))
	_hit_off = float(w["hit_off"])
	hitbox.position = Vector2(facing * _hit_off, float(_cfg["hit_y"]))''')

edit("scripts/actors/player.gd",
     '''	sprite.play(String(_cfg["anim"]))
	_spawn_slash(_cfg)''',
     '''	sprite.play(String(_cfg["anim"]))
	if Game.weapon == "whip":
		_spawn_lash()
	else:
		_spawn_slash(_cfg)''')

edit("scripts/actors/player.gd",
     '''	if _sweep:
		Sfx.play_varied("sweep", 0.12)''',
     '''	if _sweep:
		Sfx.play_varied("sweep", 0.12)
	elif Game.weapon == "whip":
		Sfx.play_varied("swing_heavy", 0.06)''')

edit("scripts/actors/player.gd",
     '''	get_parent().add_child(d)
	_sub_cd = 0.34''',
     '''	get_parent().add_child(d)
	_sub_cd = 0.34
	_throw_t = 0.26''')

edit("scripts/actors/player.gd",
     '''	d.global_position = global_position + Vector2(facing * 24.0, -44.0)
	get_parent().add_child(d)''',
     '''	d.global_position = global_position + Vector2(facing * 24.0, -44.0)
	get_parent().add_child(d)''')

edit("scripts/actors/player.gd",
     '''func _animate(axis: float) -> void:
	match state:''',
     '''func _animate(axis: float) -> void:
	# a throw briefly overrides the locomotion pose without touching the state
	if _throw_t > 0.0 and state != State.ATTACK and state != State.HURT and state != State.DEAD:
		_play_if_not("throw")
		sprite.flip_h = facing > 0
		return
	match state:''')

edit("scripts/actors/player.gd",
     '''func _spawn_slash(cfg: Dictionary) -> void:''',
     '''func _spawn_lash() -> void:
	var l: Sprite2D = LASH_SCENE.instantiate()
	l.flip_h = facing > 0
	l.position = Vector2(facing * 18.0, -46.0)
	add_child(l)


func _spawn_slash(cfg: Dictionary) -> void:''')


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
