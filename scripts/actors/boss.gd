extends CharacterBody2D
## A castle boss. Cycles three telegraphed attacks: ground slam, charge, and a
## fan of bones. Its health drives the bar at the top of the screen.

const BONE_SCENE := preload("res://scenes/combat/bone.tscn")

signal hp_changed(ratio: float)

const MAX_HP := 90
const SLAM_RANGE := 260.0
const CHARGE_SPEED := 330.0

@export var tier: int = 1

var hp := MAX_HP
var _dir := -1
var _state := "idle"
var _t := 1.2
var _stage := 0
var sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("zombies")
	add_to_group("bosses")
	hp = MAX_HP + tier * 30

	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheet.zombie_frames("brute")
	sprite.modulate = Color(1.25, 0.62, 0.70)
	sprite.scale = Vector2(1.45, 1.45)
	sprite.position = Vector2(0, -134)
	add_child(sprite)
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("walk"):
		sprite.play("walk")

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 120)
	shape.shape = rect
	shape.position = Vector2(0, -60)
	add_child(shape)

	collision_layer = 4
	collision_mask = 1
	hp_changed.emit(1.0)


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p == null or not is_instance_valid(p) or Game.running == false:
		return
	var dx: float = p.global_position.x - global_position.x
	_dir = 1 if dx > 0 else -1
	if sprite:
		sprite.flip_h = _dir > 0

	_t -= delta
	match _state:
		"idle":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _t <= 0.0:
				_stage = (_stage + 1) % 3
				if _stage == 0:
					_state = "slam_wind"
					_t = 0.6
				elif _stage == 1:
					_state = "charge_wind"
					_t = 0.55
				else:
					_state = "bones"
					_t = 0.35
		"slam_wind":
			velocity.x = 0.0
			if _t <= 0.0:
				_state = "slam"
				velocity.y = -520.0
				_t = 1.4
		"slam":
			if is_on_floor() and velocity.y >= 0.0 and _t < 1.2:
				_shockwave()
				_state = "idle"
				_t = 1.4
			elif _t <= 0.0:
				_state = "idle"
				_t = 1.0
		"charge_wind":
			velocity.x = 0.0
			if _t <= 0.0:
				_state = "charge"
				_t = 1.1
		"charge":
			velocity.x = _dir * CHARGE_SPEED
			if is_on_wall() or _t <= 0.0:
				_state = "idle"
				_t = 1.2
				if is_on_wall():
					_shake_camera(3.0)
		"bones":
			if _t <= 0.0:
				_fan()
				_state = "idle"
				_t = 1.6

	if not is_on_floor():
		velocity.y += 2200.0 * delta
	move_and_slide()


func _shockwave() -> void:
	_shake_camera(4.0)
	Sfx.play_varied("land", 0.2, 2.0)
	var p := get_tree().get_first_node_in_group("player")
	if p != null and is_instance_valid(p) and p.is_on_floor():
		if absf(p.global_position.x - global_position.x) < 150.0:
			if p.has_method("take_damage"):
				p.take_damage(1, global_position.x)
	# dust
	var dust := ColorRect.new()
	dust.color = Color(0.6, 0.56, 0.5, 0.5)
	dust.size = Vector2(220, 10)
	dust.position = global_position + Vector2(-110, -6)
	get_parent().add_child(dust)
	var t := create_tween()
	t.tween_property(dust, "modulate:a", 0.0, 0.4)
	t.tween_callback(dust.queue_free)


func _fan() -> void:
	for k in range(3):
		var bone: Node2D = BONE_SCENE.instantiate()
		bone.global_position = global_position + Vector2(_dir * 18, -86)
		get_parent().add_child(bone)
		var spread := (k - 1) * 90.0
		bone.velocity = Vector2(_dir * (260.0 + absf(spread) * 0.4), -420.0 + spread * 0.2)
	Sfx.play_varied("swing", 0.2, -4.0)


func _shake_camera(strength: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("shake"):
		cam.shake(strength, 0.25)


func take_damage(amount: int, from_x: float) -> void:
	hp -= amount
	hp_changed.emit(clampf(float(hp) / float(MAX_HP + tier * 30), 0.0, 1.0))
	Sfx.play_varied("z_hit", 0.1)
	if sprite:
		sprite.modulate = Color(2.6, 2.2, 2.2)
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color(1.25, 0.62, 0.70), 0.1)
	if hp <= 0:
		_die()


func _die() -> void:
	Game.add_kill()
	Game.add_exp(220 + tier * 60)
	# a boss always leaves something worth the fight
	for i in range(3):
		var PICK := load("res://scenes/pickups/pickup.tscn")
		var p: Node2D = PICK.instantiate()
		p.kind = "weapon" if i == 0 else "heart"
		p.global_position = global_position + Vector2((i - 1) * 26, -40)
		get_parent().add_child(p)
	Sfx.play("die", 1.0, 0.0)
	_shake_camera(5.0)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("toast"):
		hud.toast("BOSS DEFEATED")
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 1.0)
	t.tween_callback(queue_free)
