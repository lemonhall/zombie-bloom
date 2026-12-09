extends CharacterBody2D
class_name Player
## Girl: run / jump / slash. Feels first: coyote time, jump buffer,
## variable jump height, attack lunge, i-frames, hit feedback.

signal died
signal struck(target: Node)

enum State { IDLE, RUN, JUMP, FALL, ATTACK, HURT, DEAD }

const WALK_SPEED := 190.0
const GROUND_ACCEL := 1900.0
const GROUND_FRICTION := 2600.0
const AIR_ACCEL := 1300.0
const GRAVITY_UP := 2150.0
const GRAVITY_DOWN := 2750.0
const MAX_FALL := 860.0
const JUMP_VELOCITY := -730.0
const JUMP_CUT := 0.46
const COYOTE_TIME := 0.10
const JUMP_BUFFER_TIME := 0.12
const ATTACK_TIME := 0.22
const ATTACK_WINDOW := Vector2(0.04, 0.14)
const ATTACK_COOLDOWN := 0.06
const ATTACK_LUNGE := 96.0
const INVULN_TIME := 1.1
const HURT_TIME := 0.22
const KNOCKBACK := Vector2(330.0, -310.0)
const ATTACK_DAMAGE := 2

const SPRITE_SCALE := 0.5
const SPRITE_OFFSET_Y := -49.0
const SLASH_TEX := preload("res://assets/hd/fx/slash.png")

@export var max_hp: int = 3

var state: State = State.IDLE
var facing := 1
var coyote := 0.0
var jump_buffer := 0.0
var attack_t := 0.0
var attack_cd := 0.0
var invuln := 0.0
var hurt_t := 0.0
var hp: int = 3
var _hit_ids: Dictionary = {}
var _t := 0.0
var _squash := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var body_shape: CollisionShape2D = $Body
@onready var hitbox: Area2D = $AttackHitbox
@onready var hit_shape: CollisionShape2D = $AttackHitbox/Shape
@onready var dust: CPUParticles2D = $Dust
@onready var shadow: Sprite2D = $Shadow


func _ready() -> void:
	add_to_group("player")
	hp = max_hp
	sprite.sprite_frames = SpriteSheet.hero_frames()
	sprite.play("idle")
	sprite.modulate = Color(1.02, 1.02, 1.04)
	hitbox.monitoring = false
	hitbox.monitorable = false
	hitbox.body_entered.connect(_on_hitbox_body)
	_update_shadow()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_apply_gravity(delta)
		move_and_slide()
		return

	invuln = maxf(invuln - delta, 0.0)
	attack_cd = maxf(attack_cd - delta, 0.0)
	coyote = COYOTE_TIME if is_on_floor() else maxf(coyote - delta, 0.0)
	jump_buffer = maxf(jump_buffer - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER_TIME

	_apply_gravity(delta)
	_handle_hurt(delta)
	_handle_attack(delta)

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


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g := GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN
	velocity.y = minf(velocity.y + g * delta, MAX_FALL)


func _move_horizontal(axis: float, delta: float) -> void:
	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	if absf(axis) > 0.05:
		velocity.x = move_toward(velocity.x, axis * WALK_SPEED, accel * delta)
	else:
		var friction := GROUND_FRICTION if is_on_floor() else accel * 0.6
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _handle_jump() -> void:
	if jump_buffer > 0.0 and coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		jump_buffer = 0.0
		coyote = 0.0
		state = State.JUMP
		Sfx.play_varied("jump", 0.08)
		dust.restart()
		dust.emitting = true
	elif Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT


func _handle_attack(delta: float) -> void:
	if Input.is_action_just_pressed("attack") and attack_cd <= 0.0 and state != State.HURT and state != State.ATTACK:
		_begin_attack()

	if state != State.ATTACK:
		return

	attack_t += delta
	var active := attack_t >= ATTACK_WINDOW.x and attack_t <= ATTACK_WINDOW.y
	if active:
		hitbox.position.x = facing * 28.0
		_attack_query()
	if attack_t >= ATTACK_TIME:
		state = State.FALL if not is_on_floor() else State.IDLE
		attack_cd = ATTACK_COOLDOWN


## Shape query instead of Area2D overlap cache: deterministic on the first
## frame of the active window, which is what makes the slash feel responsive.
func _attack_query() -> void:
	var space := get_world_2d().direct_space_state
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = hit_shape.shape
	params.transform = hitbox.global_transform
	params.collision_mask = 4
	params.collide_with_bodies = true
	params.collide_with_areas = false
	for hit in space.intersect_shape(params, 8):
		var body: Object = hit.get("collider")
		if body != null:
			_try_hit(body)


func _begin_attack() -> void:
	state = State.ATTACK
	attack_t = 0.0
	_hit_ids.clear()
	hitbox.position = Vector2(facing * 28.0, -40.0)
	sprite.play("attack")
	Sfx.play_varied("swing", 0.15)
	_spawn_slash()
	# small forward lunge
	velocity.x = facing * ATTACK_LUNGE


func _try_hit(target: Node) -> void:
	if not target.has_method("take_damage"):
		return
	var id := target.get_instance_id()
	if _hit_ids.has(id):
		return
	_hit_ids[id] = true
	target.take_damage(ATTACK_DAMAGE, global_position.x)
	struck.emit(target)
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
	Sfx.play("game_over", 1.0, -4.0)
	died.emit()
	var t := create_tween()
	t.parallel().tween_property(sprite, "rotation", 1.45, 0.45)
	t.parallel().tween_property(sprite, "position:y", SPRITE_OFFSET_Y + 26.0, 0.45)
	t.tween_property(sprite, "modulate", Color(1, 1, 1, 0), 0.7).set_delay(0.35)


func kill_by_pit() -> void:
	if state == State.DEAD:
		return
	hp = 0
	Game.hurt(3)
	_die()


func _post_move() -> void:
	if state == State.HURT or state == State.DEAD:
		return
	if is_on_floor():
		if state == State.JUMP or state == State.FALL:
			state = State.IDLE
			_squash = 1.0
			dust.restart()
			dust.emitting = true
	else:
		state = State.JUMP if velocity.y < 0.0 else State.FALL


func _animate(axis: float) -> void:
	match state:
		State.DEAD:
			_play_if_not("dead")
		State.HURT:
			_play_if_not("hurt")
		State.ATTACK:
			_play_if_not("attack")
		State.JUMP:
			_play_if_not("jump")
		State.FALL:
			_play_if_not("fall")
		_:
			if absf(axis) > 0.1:
				_play_if_not("walk")
			else:
				_play_if_not("idle")
	if state != State.ATTACK:
		sprite.flip_h = facing > 0


func _play_if_not(anim: String) -> void:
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
## squash, velocity lean. This is what keeps a 2-frame run from reading as a
## slide.
func _update_sprite_fx(delta: float) -> void:
	_t += delta
	_squash = maxf(_squash - delta * 7.0, 0.0)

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

	if _squash > 0.0:
		sy *= 1.0 - 0.16 * _squash
		sx *= 1.0 + 0.12 * _squash

	sprite.scale = Vector2(SPRITE_SCALE * sx, SPRITE_SCALE * sy)
	sprite.position = Vector2(0.0, SPRITE_OFFSET_Y + bob)

	if state == State.DEAD:
		return
	var lean := clampf(velocity.x / 2600.0, -0.12, 0.12)
	sprite.rotation = lean * (1.0 if is_on_floor() else 1.7)


func _spawn_slash() -> void:
	var s := Sprite2D.new()
	s.texture = SLASH_TEX
	s.position = Vector2(facing * 42.0, -48.0)
	s.z_index = 2
	s.flip_h = facing > 0
	s.scale = Vector2(0.30, 0.30)
	s.modulate = Color(0.9, 0.97, 1.0, 0.0)
	add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "modulate:a", 0.85, 0.04)
	tw.parallel().tween_property(s, "scale", Vector2(0.50, 0.50), 0.16)
	tw.tween_property(s, "modulate:a", 0.0, 0.12)
	tw.tween_callback(s.queue_free)
