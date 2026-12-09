"""Wire weapons, sub-weapon and candles into the player, level and audio."""
import io

P = r"E:\development\zombie-bloom"
E = []


def edit(rel, old, new):
    E.append((rel, old, new))


# ------------------------------------------------------------------ sfx table
edit("scripts/autoload/sfx.gd",
     '''	"clear": "res://assets/sfx/clear.wav",''',
     '''	"clear": "res://assets/sfx/clear.wav",
	"pickup": "res://assets/sfx/pickup.wav",''')

# ------------------------------------------------------------------ player vars
edit("scripts/actors/player.gd",
     '''const SLASH_TEX := preload("res://assets/hd/fx/slash.png")''',
     '''const SLASH_TEX := preload("res://assets/hd/fx/slash.png")
const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")''')

edit("scripts/actors/player.gd",
     '''var _attack_t := 0.0
var _attack_cd := 0.0
var _cfg: Dictionary = {}''',
     '''var _attack_t := 0.0
var _attack_cd := 0.0
var _sub_cd := 0.0
var _cfg: Dictionary = {}
var _sweep := false
var _atk_step := 0''')

# ------------------------------------------------------------------ timers
edit("scripts/actors/player.gd",
     '''	_attack_cd = maxf(_attack_cd - delta, 0.0)''',
     '''	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_sub_cd = maxf(_sub_cd - delta, 0.0)''')

# ------------------------------------------------------------------ sub weapon call
edit("scripts/actors/player.gd",
     '''	_handle_hurt(delta)
	_handle_crouch()
	_handle_attack(delta)''',
     '''	_handle_hurt(delta)
	_handle_crouch()
	_handle_attack(delta)
	_handle_sub()''')

# ------------------------------------------------------------------ begin attack
edit("scripts/actors/player.gd",
     '''func _begin_attack() -> void:
	var step := _combo
	if crouching:
		_cfg = CROUCH_ATTACK
		step = -1
	else:
		_cfg = COMBO[step]
	state = State.ATTACK''',
     '''func _begin_attack() -> void:
	var step := _combo
	_sweep = crouching
	if _sweep:
		_cfg = CROUCH_ATTACK.duplicate()
		step = -1
	else:
		_cfg = COMBO[step].duplicate()
	_apply_weapon(_cfg)
	_atk_step = step
	state = State.ATTACK''')

edit("scripts/actors/player.gd",
     '''	sprite.play(String(_cfg["anim"]))
	_spawn_slash(_cfg)
	if step < 0:
		Sfx.play_varied("sweep", 0.12)
	elif step == 2:
		Sfx.play_varied("swing_heavy", 0.08)
	else:
		Sfx.play_varied("swing", 0.15)''',
     '''	sprite.play(String(_cfg["anim"]))
	_spawn_slash(_cfg)
	if _sweep:
		Sfx.play_varied("sweep", 0.12)
	elif _atk_step == 2:
		Sfx.play_varied("swing_heavy", 0.08)
	else:
		Sfx.play_varied("swing", 0.15)''')

edit("scripts/actors/player.gd",
     '''	velocity.x = facing * float(_cfg["lunge"])
	if step == 2:
		Sfx.play_varied("hit", 0.05)
		shook.emit(2.6)''',
     '''	velocity.x = facing * float(_cfg["lunge"])
	if step == 2:
		Sfx.play_varied("hit", 0.05)
		shook.emit(2.6)


## A weapon scales damage, wind-up and arc of the same three moves.
func _apply_weapon(cfg: Dictionary) -> void:
	var w: Dictionary = Weapons.get_weapon(Game.weapon)
	cfg["time"] = float(cfg["time"]) * float(w["speed"])
	cfg["from"] = float(cfg["from"]) * float(w["speed"])
	cfg["to"] = float(cfg["to"]) * float(w["speed"])
	cfg["dmg"] = maxi(1, int(round(float(cfg["dmg"]) * float(w["dmg"]))))
	cfg["arc"] = float(cfg["arc"]) * float(w["reach"])


func _handle_sub() -> void:
	if _sub_cd > 0.0:
		return
	if Game.sub == "" or Game.hearts <= 0:
		return
	if state == State.HURT or state == State.DEAD:
		return
	if not Input.is_action_just_pressed("sub"):
		return
	if not Game.spend_heart():
		return
	var d: Node2D = DAGGER_SCENE.instantiate()
	d.dir = float(facing)
	d.global_position = global_position + Vector2(facing * 24.0, -44.0)
	get_parent().add_child(d)
	_sub_cd = 0.34
	Sfx.play_varied("swing", 0.05, -2.0)''')

# ------------------------------------------------------------------ hit sound
edit("scripts/actors/player.gd",
     '''	if _cfg == CROUCH_ATTACK:
		Sfx.play_varied("sweep", 0.10, 2.0)
	elif _combo == 2:
		Sfx.play_varied("kick", 0.10)
	else:
		Sfx.play_varied("hit", 0.15)''',
     '''	if _sweep:
		Sfx.play_varied("sweep", 0.10, 2.0)
	elif _atk_step == 2:
		Sfx.play_varied("kick", 0.10)
	else:
		Sfx.play_varied("hit", 0.15)''')

# ------------------------------------------------------------------ level props
edit("scripts/world/level.gd",
     '''const PLAYER_SCENE := preload("res://scenes/actors/player.tscn")
const ZOMBIE_SCENE := preload("res://scenes/actors/zombie.tscn")''',
     '''const PLAYER_SCENE := preload("res://scenes/actors/player.tscn")
const ZOMBIE_SCENE := preload("res://scenes/actors/zombie.tscn")
const CANDLE_SCENE := preload("res://scenes/props/candle.tscn")

## Castlevania candles: one slash, one drop. (x in tiles, item id)
const CANDLES := [
	{"x": 9, "drop": "heart"},
	{"x": 16, "drop": "heart"},
	{"x": 22, "drop": "heart"},
	{"x": 31, "drop": "potion"},
	{"x": 40, "drop": "heart"},
	{"x": 43, "drop": "knife"},
	{"x": 50, "drop": "heart"},
	{"x": 57, "drop": "heart"},
	{"x": 63, "drop": "dagger"},
	{"x": 71, "drop": "heart"},
	{"x": 77, "drop": "heart"},
	{"x": 84, "drop": "potion"},
	{"x": 92, "drop": "heart"},
	{"x": 100, "drop": "heart"},
	{"x": 111, "drop": "sword"},
	{"x": 121, "drop": "heart"},
	{"x": 127, "drop": "heart"},
]''')

edit("scripts/world/level.gd",
     '''	_spawn_player()
	_spawn_zombies()
	_build_camera()''',
     '''	_spawn_player()
	_spawn_zombies()
	_spawn_candles()
	_build_camera()''')

edit("scripts/world/level.gd",
     '''func _build_exit() -> void:''',
     '''func _spawn_candles() -> void:
	for c: Dictionary in CANDLES:
		var k: Node2D = CANDLE_SCENE.instantiate()
		k.drop = String(c["drop"])
		k.global_position = Vector2(int(c["x"]) * TILE + TILE * 0.5, GROUND_ROW * TILE)
		add_child(k)


func _build_exit() -> void:''')


def main() -> int:
    bad = 0
    for rel, old, new in E:
        path = P + "\\" + rel.replace("/", "\\")
        with io.open(path, encoding="utf-8") as f:
            text = f.read()
        n = text.count(old)
        if n != 1:
            print(f"SKIP {rel}: {n} matches for {old[:50]!r}")
            bad += 1
            continue
        with io.open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text.replace(old, new))
    print(f"applied {len(E) - bad}/{len(E)}")
    return 1 if bad else 0


raise SystemExit(main())
