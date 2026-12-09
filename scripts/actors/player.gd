extends CharacterBody2D
class_name Player
## Girl: run / jump / double jump / crouch / three-hit bat combo.
## Feels first: coyote time, jump buffer, variable jump height, attack lunge,
## i-frames, hit feedback.

signal died
signal struck(target: Node)
signal shook(strength: float)

enum State { IDLE, RUN, JUMP, FALL, ATTACK, HURT, DEAD }

const WALK_SPEED := 190.0
const CROUCH_SPEED := 78.0
const GROUND_ACCEL := 1900.0
const GROUND_FRICTION := 2600.0
const AIR_ACCEL := 1300.0
const GRAVITY_UP := 2150.0
const GRAVITY_DOWN := 2750.0
const MAX_FALL := 860.0
const JUMP_VELOCITY := -730.0
const JUMP_CUT := 0.46
const AIR_JUMPS := 1
const AIR_JUMP_FACTOR := 0.86
const COYOTE_TIME := 0.10
const JUMP_BUFFER_TIME := 0.12
const ATTACK_COOLDOWN := 0.05
const COMBO_WINDOW := 0.45
const INVULN_TIME := 1.1
const HURT_TIME := 0.22
const KNOCKBACK := Vector2(330.0, -310.0)
const STAND_HEIGHT := 72.0
const CROUCH_HEIGHT := 42.0

## Three-hit bat combo. The last hit is the flying kick: heavier, farther,
## and it shakes the camera.
const COMBO := [
	{"time": 0.20, "from": 0.04, "to": 0.12, "dmg": 2, "lunge": 96.0,
		"arc": 0.34, "arc_y": -48.0, "arc_rot": 0.0, "anim": "attack", "hit_y": -40.0},
	{"time": 0.22, "from": 0.05, "to": 0.13, "dmg": 2, "lunge": 70.0,
		"arc": 0.38, "arc_y": -30.0, "arc_rot": 3.14159, "anim": "attack", "hit_y": -36.0},
	{"time": 0.32, "from": 0.10, "to": 0.19, "dmg": 5, "lunge": 180.0,
		"arc": 0.46, "arc_y": -44.0, "arc_rot": -1.2, "anim": "kick", "hit_y": -34.0},
]

const CROUCH_ATTACK := {"time": 0.30, "from": 0.06, "to": 0.17, "dmg": 3, "lunge": 95.0,
	"arc": 0.34, "arc_y": -18.0, "arc_rot": 0.0, "anim": "sweep", "hit_y": -16.0}

const SPRITE_SCALE := 0.5
const SPRITE_OFFSET_Y := -49.0
const SLASH_TEX := preload("res://assets/hd/fx/slash.png")
const DAGGER_SCENE := preload("res://scenes/combat/dagger.tscn")
const LASH_SCENE := preload("res://scenes/combat/whip_lash.tscn")
const LASH_SCALE := 0.85
const WEAPON_ARC := {
	"bat": Color(0.90, 0.97, 1.00),
	"knife": Color(0.72, 0.90, 1.00),
	"sword": Color(1.00, 0.90, 0.66),
}

@export var max_hp: int = 3

var state: State = State.IDLE
var facing := 1
var coyote := 0.0
var jump_buffer := 0.0
var invuln := 0.0
var hurt_t := 0.0
var hp: int = 3
var crouching := false
var air_jumps := AIR_JUMPS

var _hit_ids: Dictionary = {}
var _t := 0.0
var _squash := 0.0
var _spin_t := 0.0
var _combo := 0
var _combo_window := 0.0
var _attack_t := 0.0
var _attack_cd := 0.0
var _sub_cd := 0.0
var _throw_t := 0.0
var _hit_off := 28.0
var _cfg: Dictionary = {}
var _sweep := false
var _atk_step := 0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var body_shape: CollisionShape2D = $Body
@onready var hitbox: Area2D = $AttackHitbox
@onready var hit_shape: CollisionShape2D = $AttackHitbox/Shape
@onready var dust: CPUParticles2D = $Dust
@onready var shadow: Sprite2D = $Shadow
@onready var weapon_sprite: Sprite2D = $WeaponSprite

## Which way each pose art faces. Most are drawn facing left; the crouch sweep
## points its leg to the right, and the leg is what defines its hit direction.
const ART_FACES := {
	"sweep": 1,
}

const CARRY := {
	"default": {"y": -46.0, "rot": 0.62},
	"crouch": {"y": -36.0, "rot": 1.25},
	"sweep": {"y": -36.0, "rot": 1.25},
	"jump": {"y": -46.0, "rot": 0.75},
	"fall": {"y": -46.0, "rot": 0.75},
	"throw": {"y": -50.0, "rot": 0.62},
}

const WEAPON_TEX := {
	"bat": preload("res://assets/hd/weapons/bat.png"),
	"knife": preload("res://assets/hd/weapons/knife.png"),
	"sword": preload("res://assets/hd/weapons/sword.png"),
	"whip": preload("res://assets/hd/weapons/whip.png"),
}


func _ready() -> void:
	add_to_group("player")
	hp = max_hp
	body_shape.shape = body_shape.shape.duplicate()
	sprite.sprite_frames = SpriteSheet.hero_frames(Game.weapon)
	sprite.play("idle")
	Game.weapon_changed.connect(_on_weapon_changed)
	sprite.modulate = Color(1.02, 1.02, 1.04)
	hitbox.monitoring = false
	hitbox.monitorable = false
	hitbox.body_entered.connect(_on_hitbox_body)
	_refresh_weapon_sprite()
	_update_shadow()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_apply_gravity(delta)
		move_and_slide()
		return

	_tick_timers(delta)
	_apply_gravity(delta)
	_handle_hurt(delta)
	_handle_crouch()
	_handle_attack(delta)
	_handle_sub()

	if Input.is_action_just_pressed("swap"):
		Game.cycle_weapon()
		Sfx.play_varied("pickup", 0.10, -4.0)

	var axis := Input.get_axis("move_left", "move_right")
	if state == State.HURT:
		velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * 0.25 * delta)
	elif state == State.ATTACK:
		velocity.x = move_toward(velocity.x, facing * WALK_SPEED * 0.35, GROUND_ACCEL * 0.5 * delta)
	else:
		_move_horizontal(axis, delta)
		_handle_jump()

	if axis != 0.0 and state != State.ATTACK:
		facing = 1 if axis > 0.0 else -1

	move_and_slide()
	_post_move()
	_animate(axis)
	_blink()
	_update_shadow()
	_update_sprite_fx(delta)


func _tick_timers(delta: float) -> void:
	_t += delta
	invuln = maxf(invuln - delta, 0.0)
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_sub_cd = maxf(_sub_cd - delta, 0.0)
	_throw_t = maxf(_throw_t - delta, 0.0)
	_spin_t = maxf(_spin_t - delta, 0.0)
	if _combo_window > 0.0:
		_combo_window -= delta
		if _combo_window <= 0.0:
			_combo = 0
	coyote = COYOTE_TIME if is_on_floor() else maxf(coyote - delta, 0.0)
	jump_buffer = maxf(jump_buffer - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER_TIME


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g := GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN
	velocity.y = minf(velocity.y + g * delta, MAX_FALL)


func _move_horizontal(axis: float, delta: float) -> void:
	var top := CROUCH_SPEED if crouching else WALK_SPEED
	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	if absf(axis) > 0.05:
		velocity.x = move_toward(velocity.x, axis * top, accel * delta)
	else:
		var friction := GROUND_FRICTION if is_on_floor() else accel * 0.6
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _handle_jump() -> void:
	if jump_buffer > 0.0 and coyote > 0.0:
		_ground_jump()
	elif jump_buffer > 0.0 and air_jumps > 0 and state != State.HURT:
		_air_jump()
	elif Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT


func _ground_jump() -> void:
	velocity.y = JUMP_VELOCITY
	jump_buffer = 0.0
	coyote = 0.0
	air_jumps = AIR_JUMPS
	state = State.JUMP
	crouching = false
	Sfx.play_varied("jump", 0.08)
	dust.restart()
	dust.emitting = true


func _air_jump() -> void:
	if air_jumps <= 0:
		return
	velocity.y = JUMP_VELOCITY * AIR_JUMP_FACTOR
	jump_buffer = 0.0
	air_jumps -= 1
	state = State.JUMP
	Sfx.play_varied("jump2", 0.08)
	_spin_t = 0.30
	var tw := create_tween()
	tw.tween_property(sprite, "rotation", -TAU * facing, 0.30).from(0.0)
	tw.tween_callback(func() -> void: sprite.rotation = 0.0)


func _handle_crouch() -> void:
	var want := Input.is_action_pressed("crouch") and is_on_floor() \
		and state != State.ATTACK and state != State.HURT
	if want != crouching:
		_set_crouch(want)


func _set_crouch(on: bool) -> void:
	crouching = on
	var sh := body_shape.shape as RectangleShape2D
	var target := CROUCH_HEIGHT if on else STAND_HEIGHT
	if sh:
		sh.size = Vector2(sh.size.x, target)
	body_shape.position.y = -target * 0.5


func _handle_attack(delta: float) -> void:
	if Input.is_action_just_pressed("attack") and _attack_cd <= 0.0 \
			and state != State.HURT and state != State.ATTACK:
		_begin_attack()

	if state != State.ATTACK:
		return

	_attack_t += delta
	if _attack_t >= float(_cfg["from"]) and _attack_t <= float(_cfg["to"]):
		hitbox.position = Vector2(facing * _hit_off, float(_cfg["hit_y"]))
		_attack_query()
	if _attack_t >= float(_cfg["time"]):
		state = State.FALL if not is_on_floor() else State.IDLE
		_attack_cd = ATTACK_COOLDOWN
		if not crouching:
			_combo = (_combo + 1) % COMBO.size()
			_combo_window = COMBO_WINDOW


## Shape query instead of Area2D overlap cache: deterministic on the first
## frame of the active window, which is what makes the slash feel responsive.
func _attack_query() -> void:
	var space := get_world_2d().direct_space_state
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = hit_shape.shape
	params.transform = hitbox.global_transform
	params.collision_mask = 4
	params.collide_with_bodies = true
	params.collide_with_areas = true  # candles and breakables are Area2D
	for hit in space.intersect_shape(params, 8):
		var body: Object = hit.get("collider")
		if body != null:
			_try_hit(body)


func _begin_attack() -> void:
	var step := _combo
	_sweep = crouching
	if _sweep:
		_cfg = CROUCH_ATTACK.duplicate()
		step = -1
	else:
		_cfg = COMBO[step].duplicate()
	_apply_weapon(_cfg)
	_atk_step = step
	state = State.ATTACK
	# the swing keeps one facing for its whole duration, so lock it in now
	sprite.flip_h = _flip_for(String(_cfg["anim"]))
	_attack_t = 0.0
	_hit_ids.clear()
	var w: Dictionary = Weapons.get_weapon(Game.weapon)
	var sh := hit_shape.shape as RectangleShape2D
	if sh:
		sh.size = Vector2(float(w["hit_len"]), float(w["hit_h"]))
	_hit_off = float(w["hit_off"])
	hitbox.position = Vector2(facing * _hit_off, float(_cfg["hit_y"]))
	sprite.play(String(_cfg["anim"]))
	if Game.weapon == "whip":
		_spawn_lash()
	else:
		_spawn_slash(_cfg)
	if _sweep:
		Sfx.play_varied("sweep", 0.12)
	elif Game.weapon == "whip":
		Sfx.play_varied("swing_heavy", 0.06)
	elif _atk_step == 2:
		Sfx.play_varied("swing_heavy", 0.08)
	else:
		Sfx.play_varied("swing", 0.15)
	velocity.x = facing * float(_cfg["lunge"])
	if step == 2:
		Sfx.play_varied("hit", 0.05)
		shook.emit(2.6)


## A weapon scales damage, wind-up and arc of the same three moves.
func _apply_weapon(cfg: Dictionary) -> void:
	var w: Dictionary = Weapons.get_weapon(Game.weapon)
	cfg["time"] = float(cfg["time"]) * float(w["speed"])
	cfg["from"] = float(cfg["from"]) * float(w["speed"])
	cfg["to"] = float(cfg["to"]) * float(w["speed"])
	cfg["dmg"] = maxi(1, int(round(float(cfg["dmg"]) * float(w["dmg"])))) + Game.atk_bonus()
	cfg["arc"] = float(cfg["arc"]) * float(w["reach"])
	cfg["hit_y"] = float(cfg["hit_y"]) + float(w.get("hit_y_off", 0.0))


func _on_weapon_changed(_id: String) -> void:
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
	# slung across her back, drawn behind the body: reads as carried instead of
	# pasted to her hand, and no per-pose hand data is needed
	var carry: Dictionary = CARRY.get(sprite.animation, CARRY["default"])
	weapon_sprite.position = Vector2(-facing * 15.0, float(carry["y"]))
	weapon_sprite.rotation = float(carry["rot"]) * facing
	weapon_sprite.z_index = -1
	weapon_sprite.flip_h = facing > 0


## Short on-screen message; the HUD owns the label.
func _toast(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("toast"):
		hud.toast(text)


func _handle_sub() -> void:
	if _sub_cd > 0.0:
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
		return
	if not Game.spend_heart():
		return
	var d: Node2D = DAGGER_SCENE.instantiate()
	d.dir = float(facing)
	d.global_position = global_position + Vector2(facing * 24.0, -44.0)
	get_parent().add_child(d)
	_sub_cd = 0.34
	_throw_t = 0.26
	Sfx.play_varied("swing", 0.05, -2.0)


func _try_hit(target: Node) -> void:
	if not target.has_method("take_damage"):
		return
	var id := target.get_instance_id()
	if _hit_ids.has(id):
		return
	_hit_ids[id] = true
	target.take_damage(int(_cfg.get("dmg", 2)), global_position.x)
	struck.emit(target)
	if _sweep:
		Sfx.play_varied("sweep", 0.10, 2.0)
	elif _atk_step == 2:
		Sfx.play_varied("kick", 0.10)
	else:
		Sfx.play_varied("hit", 0.15)


func _on_hitbox_body(b: Node) -> void:
	if state == State.ATTACK:
		_try_hit(b)


func _handle_hurt(delta: float) -> void:
	if state != State.HURT:
		return
	hurt_t -= delta
	if hurt_t <= 0.0:
		state = State.FALL if not is_on_floor() else State.IDLE


## Launched by a spring pad: no damage, just a lot of upwards speed.
func bounce(power: float) -> void:
	if state == State.DEAD:
		return
	velocity.y = -power
	state = State.JUMP
	air_jumps = maxi(air_jumps, 1)
	_squash = 0.85


func take_damage(amount: int, from_x: float) -> void:
	if invuln > 0.0 or state == State.DEAD:
		return
	invuln = INVULN_TIME
	hurt_t = HURT_TIME
	state = State.HURT
	var dir := -1.0 if from_x > global_position.x else 1.0
	velocity = Vector2(dir * KNOCKBACK.x, KNOCKBACK.y)
	Sfx.play_varied("hurt", 0.1)
	Game.hurt(amount)
	if Game.hp <= 0:
		_die()
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("flash"):
		hud.flash()


func _die() -> void:
	state = State.DEAD
	hitbox.monitoring = false
	hitbox.monitorable = false
	sprite.play("dead")
	velocity = Vector2(0.0, -160.0)
	Sfx.play("die", 1.0, -2.0)
	died.emit()
	var t := create_tween()
	t.parallel().tween_property(sprite, "rotation", 1.45, 0.45)
	t.parallel().tween_property(sprite, "position:y", SPRITE_OFFSET_Y + 26.0, 0.45)
	t.tween_property(sprite, "modulate", Color(1, 1, 1, 0), 0.7).set_delay(0.35)


func kill_by_pit() -> void:
	if state == State.DEAD:
		return
	hp = 0
	Game.die()
	_die()


func _post_move() -> void:
	# ATTACK owns the state until its timer ends; otherwise an air swing is
	# clobbered by the FALL transition on the very same frame and never lands.
	if state == State.HURT or state == State.DEAD or state == State.ATTACK:
		return
	if is_on_floor():
		if state == State.JUMP or state == State.FALL:
			state = State.IDLE
			_squash = 1.0
			air_jumps = AIR_JUMPS
			Sfx.play_varied("land", 0.12, -3.0)
			dust.restart()
			dust.emitting = true
	else:
		state = State.JUMP if velocity.y < 0.0 else State.FALL


func _animate(axis: float) -> void:
	# a throw briefly overrides the locomotion pose without touching the state
	if _throw_t > 0.0 and state != State.ATTACK and state != State.HURT and state != State.DEAD:
		_play_if_not("throw")
		sprite.flip_h = facing > 0
		return
	match state:
		State.DEAD:
			_play_if_not("dead")
		State.HURT:
			_play_if_not("hurt")
		State.ATTACK:
			_play_if_not(String(_cfg.get("anim", "attack")))
		State.JUMP:
			_play_if_not("jump")
		State.FALL:
			_play_if_not("fall")
		_:
			if crouching:
				_play_if_not("crouch")
			elif absf(axis) > 0.1:
				_play_if_not("walk")
			else:
				_play_if_not("idle")
	if state != State.ATTACK:
		sprite.flip_h = _flip_for(sprite.animation)


func _flip_for(anim: String) -> bool:
	var art_faces: int = ART_FACES.get(anim, -1)
	return facing != art_faces


func _play_if_not(anim: String) -> void:
	if sprite.sprite_frames.has_animation(anim):
		if sprite.animation != anim:
			sprite.play(anim)


func _blink() -> void:
	if invuln > 0.0 and state != State.DEAD:
		sprite.modulate.a = 0.35 if int(invuln * 12.0) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0


func _update_shadow() -> void:
	shadow.position.y = -1.0
	shadow.modulate.a = 0.55 if is_on_floor() else 0.25


## Secondary motion on top of the pose frames: run bob, air stretch, landing
## squash, crouch sink, velocity lean.
func _update_sprite_fx(delta: float) -> void:
	_squash = maxf(_squash - delta * 7.0, 0.0)

	if _spin_t > 0.0:
		sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
		sprite.position = Vector2(0.0, SPRITE_OFFSET_Y)
		return

	var sx := 1.0
	var sy := 1.0
	var bob := 0.0

	if state == State.RUN and is_on_floor():
		bob = sin(_t * 22.0) * 1.6
		sprite.speed_scale = clampf(absf(velocity.x) / WALK_SPEED, 0.7, 1.25)
	elif state == State.JUMP and velocity.y < -80.0:
		sy = 1.05
		sx = 0.97
	elif state == State.FALL:
		sy = 1.03
		sx = 0.99
	elif crouching:
		sy = 0.98

	if _squash > 0.0:
		sy *= 1.0 - 0.16 * _squash
		sx *= 1.0 + 0.12 * _squash

	sprite.scale = Vector2(SPRITE_SCALE * sx, SPRITE_SCALE * sy)
	sprite.position = Vector2(0.0, SPRITE_OFFSET_Y + bob)
	_update_weapon_sprite()

	if state == State.DEAD:
		return
	var lean := clampf(velocity.x / 2600.0, -0.12, 0.12)
	sprite.rotation = lean * (1.0 if is_on_floor() else 1.7)


func _spawn_lash() -> void:
	var l: Sprite2D = LASH_SCENE.instantiate()
	# texture runs handle(left) -> tip(right); mirror by scale because flip_h on a
	# non-centred sprite mirrors in place instead of swapping sides
	l.scale = Vector2(LASH_SCALE * (1.0 if facing > 0 else -1.0), LASH_SCALE)
	# grip sits in her hand; crouching drops both the hand and the lash
	if crouching:
		l.position = Vector2(facing * 14.0, -34.0)
	else:
		l.position = Vector2(-facing * 20.0, -68.0)
	l.rotation = 0.12 * facing
	add_child(l)


func _spawn_slash(cfg: Dictionary) -> void:
	var s := Sprite2D.new()
	s.texture = SLASH_TEX
	s.position = Vector2(facing * 42.0, float(cfg.get("arc_y", -48.0)))
	s.z_index = 2
	# the crescent bulges toward +x, so it must be mirrored when she faces right
	s.flip_h = facing < 0
	s.rotation = float(cfg.get("arc_rot", 0.0))
	var base: float = float(cfg.get("arc", 0.34))
	s.scale = Vector2(base * 0.85, base * 0.85)
	var tint: Color = WEAPON_ARC.get(Game.weapon, WEAPON_ARC["bat"])
	s.modulate = Color(tint.r, tint.g, tint.b, 0.0)
	add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "modulate:a", 0.85, 0.04)
	tw.parallel().tween_property(s, "scale", Vector2(base * 1.45, base * 1.45), 0.16)
	tw.tween_property(s, "modulate:a", 0.0, 0.12)
	tw.tween_callback(s.queue_free)
