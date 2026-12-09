"""Bare poses everywhere + a held-weapon sprite, plus weapon cycling."""
import io

P = r"E:\development\zombie-bloom"
E = []


def edit(rel, old, new):
    E.append((rel, old, new))


# ------------------------------------------------------------------ game state
edit("scripts/autoload/game.gd",
     '''var weapon: String = "bat"
var sub: String = ""''',
     '''var weapon: String = "bat"
var owned: Array[String] = ["bat"]
var sub: String = ""''')

edit("scripts/autoload/game.gd",
     '''func set_weapon(id: String) -> void:
	weapon = id
	weapon_changed.emit(weapon)''',
     '''func set_weapon(id: String) -> void:
	weapon = id
	if not owned.has(id):
		owned.append(id)
	weapon_changed.emit(weapon)


## Picking a weapon up equips it and adds it to the wheel.
func add_weapon(id: String) -> void:
	set_weapon(id)


## Q cycles through every weapon picked up so far.
func cycle_weapon() -> void:
	if owned.size() <= 1:
		return
	var i := owned.find(weapon)
	if i < 0:
		i = 0
	set_weapon(owned[(i + 1) % owned.size()])''')

edit("scripts/autoload/game.gd",
     '''	hearts = 0
	weapon = "bat"''',
     '''	hearts = 0
	weapon = "bat"
	owned = ["bat"]''')

edit("scripts/autoload/game.gd",
     '''		"attack": [KEY_J, KEY_K, KEY_X],''',
     '''		"attack": [KEY_J, KEY_K, KEY_X],
		"swap": [KEY_Q],''')

edit("scripts/autoload/game.gd",
     '''	var pad := {"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
		"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "sub": JOY_BUTTON_Y,
		"crouch": JOY_BUTTON_DPAD_DOWN}''',
     '''	var pad := {"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
		"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "sub": JOY_BUTTON_Y,
		"crouch": JOY_BUTTON_DPAD_DOWN, "swap": JOY_BUTTON_LEFT_SHOULDER}''')

# ------------------------------------------------------------------ pickup
edit("scripts/pickups/pickup.gd",
     '''		_:
			if Weapons.DATA.has(kind):
				Game.set_weapon(kind)
				Sfx.play_varied("pickup", 0.0)''',
     '''		_:
			if Weapons.DATA.has(kind):
				Game.add_weapon(kind)
				Sfx.play_varied("pickup", 0.0)''')

# ------------------------------------------------------------------ sprite sheet: bare poses
edit("scripts/util/sprite_sheet.gd",
     '''	_add(sf, "idle", _seq(HERO_DIR + "/hero_idle", 4, idle), 4.0, true)
	_add(sf, "walk", _seq(HERO_DIR + "/hero_run", 6, idle), 11.0, true)
	_add(sf, "jump", _seq(HERO_DIR + "/hero_jump", 3, idle), 8.0, false)
	_add(sf, "fall", _seq(HERO_DIR + "/hero_fall", 3, idle), 8.0, false)
	_add(sf, "attack", attack_frames, 16.0, false)
	_add(sf, "kick", _seq(HERO_DIR + "/hero_kick", 2, idle), 12.0, false)
	_add(sf, "crouch", _seq(HERO_DIR + "/hero_crouch", 2, idle), 6.0, false)
	_add(sf, "sweep", _seq(HERO_DIR + "/hero_sweep", 2, idle), 12.0, false)
	_add(sf, "throw", _seq(HERO_DIR + "/hero_throw", 2, idle), 10.0, false)
	_add(sf, "hurt", _seq(HERO_DIR + "/hero_hurt", 2, idle), 6.0, false)
	_add(sf, "dead", _seq(HERO_DIR + "/hero_dead", 2, idle), 4.0, false)''',
     '''	# Non-attack states use the bare-handed poses; the held weapon is drawn as a
	# separate sprite, so every weapon looks right in every pose.
	_add(sf, "idle", _seq(HERO_DIR + "/hero_bare_idle", 2, idle), 4.0, true)
	_add(sf, "walk", _seq(HERO_DIR + "/bare_run", 2, idle), 11.0, true)
	_add(sf, "jump", _seq(HERO_DIR + "/bare_jump", 2, idle), 8.0, false)
	_add(sf, "fall", _seq(HERO_DIR + "/bare_fall", 2, idle), 8.0, false)
	_add(sf, "attack", attack_frames, 16.0, false)
	_add(sf, "kick", _seq(HERO_DIR + "/bare_kick", 2, idle), 12.0, false)
	_add(sf, "crouch", _seq(HERO_DIR + "/bare_crouch", 2, idle), 6.0, false)
	_add(sf, "sweep", _seq(HERO_DIR + "/bare_sweep", 2, idle), 12.0, false)
	_add(sf, "throw", _seq(HERO_DIR + "/hero_throw", 2, idle), 10.0, false)
	_add(sf, "hurt", _seq(HERO_DIR + "/bare_hurt", 2, idle), 6.0, false)
	_add(sf, "dead", _seq(HERO_DIR + "/bare_hurt", 2, idle), 4.0, false)''')

edit("scripts/util/sprite_sheet.gd",
     '''static func hero_frames(weapon: String = "bat") -> SpriteFrames:
	var idle: Texture2D = _tex(HERO_DIR + "/hero_idle.png")
	var attack_frames: Array = _seq(HERO_DIR + "/hero_attack", 4, idle)''',
     '''static func hero_frames(weapon: String = "bat") -> SpriteFrames:
	var idle: Texture2D = _tex(HERO_DIR + "/hero_bare_idle.png")
	var attack_frames: Array = _seq(HERO_DIR + "/hero_attack", 4, idle)''')

# ------------------------------------------------------------------ player: held weapon
edit("scripts/actors/player.gd",
     '''@onready var shadow: Sprite2D = $Shadow''',
     '''@onready var shadow: Sprite2D = $Shadow
@onready var weapon_sprite: Sprite2D = $WeaponSprite

const WEAPON_TEX := {
	"bat": preload("res://assets/hd/weapons/bat.png"),
	"knife": preload("res://assets/hd/weapons/knife.png"),
	"sword": preload("res://assets/hd/weapons/sword.png"),
	"whip": preload("res://assets/hd/weapons/whip.png"),
}''')

edit("scripts/actors/player.gd",
     '''	hitbox.body_entered.connect(_on_hitbox_body)
	_update_shadow()''',
     '''	hitbox.body_entered.connect(_on_hitbox_body)
	_refresh_weapon_sprite()
	_update_shadow()''')

edit("scripts/actors/player.gd",
     '''func _on_weapon_changed(_id: String) -> void:
	if sprite == null:
		return
	var anim := sprite.animation
	sprite.sprite_frames = SpriteSheet.hero_frames(Game.weapon)
	if sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
	else:
		sprite.play("idle")''',
     '''func _on_weapon_changed(_id: String) -> void:
	if sprite == null:
		return
	var anim := sprite.animation
	sprite.sprite_frames = SpriteSheet.hero_frames(Game.weapon)
	if sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
	else:
		sprite.play("idle")
	_refresh_weapon_sprite()


func _refresh_weapon_sprite() -> void:
	if weapon_sprite == null:
		return
	var tex: Texture2D = WEAPON_TEX.get(Game.weapon, WEAPON_TEX["bat"])
	weapon_sprite.texture = tex
	# grip is the top-centre pixel of the texture
	weapon_sprite.offset = Vector2(-tex.get_width() * 0.5, 0.0)
	weapon_sprite.scale = Vector2(0.5, 0.5)


func _update_weapon_sprite() -> void:
	if weapon_sprite == null:
		return
	# the attack frames already draw the weapon in hand
	weapon_sprite.visible = sprite.animation != "attack" and state != State.DEAD
	weapon_sprite.position = Vector2(facing * 5.0, -34.0)
	var tilt := clampf(velocity.x / 1500.0, -0.22, 0.22)
	weapon_sprite.rotation = tilt + (0.10 if facing > 0 else -0.10)
	weapon_sprite.flip_h = facing > 0''')

edit("scripts/actors/player.gd",
     '''	var axis := Input.get_axis("move_left", "move_right")
	if state == State.HURT:''',
     '''	if Input.is_action_just_pressed("swap"):
		Game.cycle_weapon()
		Sfx.play_varied("pickup", 0.10, -4.0)

	var axis := Input.get_axis("move_left", "move_right")
	if state == State.HURT:''')

edit("scripts/actors/player.gd",
     '''	sprite.scale = Vector2(SPRITE_SCALE * sx, SPRITE_SCALE * sy)
	sprite.position = Vector2(0.0, SPRITE_OFFSET_Y + bob)''',
     '''	sprite.scale = Vector2(SPRITE_SCALE * sx, SPRITE_SCALE * sy)
	sprite.position = Vector2(0.0, SPRITE_OFFSET_Y + bob)
	_update_weapon_sprite()''')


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
