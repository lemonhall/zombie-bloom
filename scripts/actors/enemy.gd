extends CharacterBody2D
## One enemy driven by its roster entry.
##
## 30 motion patterns and 28 attack patterns; the roster assigns each of the 100
## enemies its own unused pairing.

const BONE_SCENE := preload("res://scenes/combat/bone.tscn")

@export var enemy_id: String = ""
@export var tier: int = 0

var data: Dictionary = {}
var hp := 3
var _t := 0.0
var _cool := 0.8
var _dir := -1
var _phase := 0.0
var _anchor := Vector2.ZERO
var _state := "idle"
var _timer := 0.0
var _flying := false
var _frames: Array = []
var sprite: Sprite2D


func _ready() -> void:
	add_to_group("zombies")
	# a mutable copy: the roster is a const table and some behaviours tweak it
	data = Enemies.by_id(enemy_id).duplicate()
	if data.is_empty():
		data = Enemies.LIST[0].duplicate()
	hp = int(data["hp"]) + tier
	_flying = bool(data.get("flying", false))
	_anchor = position
	_phase = randf() * TAU

	sprite = Sprite2D.new()
	for i in range(3):
		var p := "res://assets/hd/enemies/%s_%02d.png" % [String(data["id"]), i]
		if ResourceLoader.exists(p):
			_frames.append(load(p))
	if not _frames.is_empty():
		sprite.texture = _frames[0]
	sprite.scale = Vector2(0.85, 0.85)
	sprite.position = Vector2(0, -30)
	add_child(sprite)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 40)
	shape.shape = rect
	shape.position = Vector2(0, -20)
	add_child(shape)

	collision_layer = 4
	collision_mask = 0 if _flying else 1


func _physics_process(delta: float) -> void:
	_t += delta
	_cool -= delta
	var p := get_tree().get_first_node_in_group("player")
	if p == null or not is_instance_valid(p):
		return
	var dx: float = p.global_position.x - global_position.x
	var dy: float = p.global_position.y - global_position.y
	var engaged: bool = absf(dx) < 340.0
	if not engaged:
		# out of range: only idle drift, so a room does not all rush at once
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		velocity.y = 0.0 if _flying else velocity.y
		_gravity(delta)
		move_and_slide()
		return
	_dir = 1 if dx > 0 else -1
	if sprite:
		sprite.flip_h = _dir < 0
		if _frames.size() > 1:
			sprite.texture = _frames[int(_t * 6.0) % _frames.size()]

	_motion(String(data["motion"]), delta, p, dx, dy)
	move_and_slide()
	_attack(String(data["attack"]), p, dx)


# ------------------------------------------------------------------ motion
func _motion(kind: String, delta: float, p: Node2D, dx: float, dy: float) -> void:
	var sp := float(data["speed"])
	match kind:
		"patrol":
			velocity.x = _dir * sp * 0.6
			_gravity(delta)
		"chase":
			velocity.x = _dir * sp
			_gravity(delta)
		"fly_sine":
			velocity.x = _dir * sp * 0.8
			velocity.y = sin(_t * 3.0 + _phase) * 60.0
		"hover":
			velocity.x = sin(_t * 1.2 + _phase) * sp * 0.5
			velocity.y = sin(_t * 2.2 + _phase) * 30.0
		"hop":
			_gravity(delta)
			if is_on_floor():
				velocity.y = -420.0
				velocity.x = _dir * sp * 0.8
		"roll":
			velocity.x = _dir * sp
			_gravity(delta)
			if sprite:
				sprite.rotation += delta * 8.0 * _dir
		"dash":
			_gravity(delta)
			if _state == "idle":
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
				if _cool <= 0.0:
					_state = "wind"
					_timer = 0.35
			elif _state == "wind":
				_timer -= delta
				velocity.x = 0.0
				if _timer <= 0.0:
					_state = "run"
					_timer = 0.55
			else:
				_timer -= delta
				velocity.x = _dir * sp * 2.4
				if _timer <= 0.0 or is_on_wall():
					_state = "idle"
					_cool = 1.5
		"teleport":
			_gravity(delta)
			if _cool <= 0.0:
				_cool = 2.6
				global_position = p.global_position + Vector2(-_dir * 90.0, 0)
		"orbit":
			velocity = Vector2(cos(_t * 2.0 + _phase), sin(_t * 2.0 + _phase)) * sp * 0.8
		"ceiling":
			velocity = Vector2.ZERO
			if absf(dx) < 90.0 and _cool <= 0.0:
				_cool = 3.0
				velocity.y = 520.0
		"mimic":
			_gravity(delta)
			velocity.x = -dx * 1.2
		"swim":
			velocity.x = _dir * sp
			velocity.y = sin(_t * 4.0 + _phase) * 40.0
		"burrow":
			_gravity(delta)
			velocity.x = _dir * sp * 0.4
			if _cool <= 0.0 and absf(dx) < 110.0:
				_cool = 3.4
				velocity.y = -470.0
		"leap":
			_gravity(delta)
			if is_on_floor():
				velocity.y = -700.0
				velocity.x = _dir * sp * 1.3
		"charge_line":
			_gravity(delta)
			if is_on_wall():
				_dir = -_dir
			velocity.x = _dir * sp * 2.0
		"patrol_vertical":
			velocity = Vector2(0, sin(_t * 1.8 + _phase) * sp * 0.9)
		"drift":
			velocity = Vector2(cos(_t * 0.7 + _phase) * sp * 0.4, sin(_t * 0.9 + _phase) * sp * 0.4)
		"zigzag":
			velocity.x = _dir * sp
			velocity.y = sin(_t * 5.0) * 90.0
		"follow_ground":
			_gravity(delta)
			velocity.x = _dir * sp
			if is_on_floor() and is_on_wall():
				velocity.y = -520.0
		"spin_move":
			velocity.x = _dir * sp * 0.9
			_gravity(delta)
			if sprite:
				sprite.rotation += delta * 6.0
		"pendulum":
			velocity.x = cos(_t * 2.4 + _phase) * sp
			velocity.y = sin(_t * 2.4 + _phase) * sp * 0.4
		"rise":
			velocity.x = sin(_t * 1.5 + _phase) * sp * 0.4
			velocity.y = -sp * 0.7
			if global_position.y < _anchor.y - 220.0:
				global_position.y = _anchor.y + 40.0
		"creep":
			velocity.x = _dir * sp * 0.35
			_gravity(delta)
		"ricochet":
			velocity.x = _dir * sp
			velocity.y = sin(_t * 3.3 + _phase) * 120.0
			if is_on_wall():
				_dir = -_dir
		"circle8":
			velocity.x = cos(_t * 2.0 + _phase) * sp * 0.9
			velocity.y = sin(_t * 4.0 + _phase) * sp * 0.6
		"phase":
			_gravity(delta)
			if _cool <= 0.0:
				_cool = 3.0
				modulate.a = 0.25
				global_position = p.global_position + Vector2(-_dir * 120.0, 0)
			else:
				modulate.a = lerpf(modulate.a, 1.0, delta * 3.0)
			velocity.x = _dir * sp * 0.5
		"backstep":
			_gravity(delta)
			velocity.x = -_dir * sp * 0.5 if absf(dx) < 120.0 else _dir * sp * 0.8
		"strafe":
			velocity.x = -_dir * sp * 0.6 if absf(dx) < 160.0 else _dir * sp
			_gravity(delta)
		"sink":
			velocity.y = 120.0 if fmod(_t, 3.0) < 1.6 else -140.0
			velocity.x = sin(_t * 1.4 + _phase) * sp * 0.5
		"wave_walk":
			velocity.x = _dir * sp
			velocity.y = sin(_t * 4.5) * 40.0
			if not _flying:
				_gravity(delta)
		_:
			_gravity(delta)


func _gravity(delta: float) -> void:
	if not _flying and not is_on_floor():
		velocity.y += 2000.0 * delta
	elif is_on_floor():
		velocity.y = 0.0


# ------------------------------------------------------------------ attack
func _attack(kind: String, p: Node2D, dx: float) -> void:
	var near := global_position.distance_to(p.global_position + Vector2(0, -24)) < 36.0
	match kind:
		"contact":
			if near:
				_hit(p)
		"none":
			pass
		"spin":
			if near:
				_hit(p)
		"tail_sweep":
			if absf(dx) < 60.0:
				_hit(p)
		"heel_drop":
			if near and velocity.y > 200.0:
				_hit(p)
		_:
			if _cool > 0.0:
				return
			var dist: float = absf(dx)
			match kind:
				"shot":
					if dist < 420.0:
						_cool = 1.9
						_fire(p, 0.0)
				"lob":
					if dist < 460.0:
						_cool = 2.2
						_fire(p, 0.0, true)
				"spread3":
					if dist < 380.0:
						_cool = 2.4
						_fire(p, 0.0)
						_fire(p, 0.35)
						_fire(p, -0.35)
				"spread5":
					if dist < 360.0:
						_cool = 2.8
						for k in range(-2, 3):
							_fire(p, k * 0.3)
				"bomb":
					if dist < 300.0:
						_cool = 2.6
						_fire(p, 0.0, true)
				"beam":
					if dist < 520.0:
						_cool = 3.0
						_fire(p, 0.0, false, 1.8)
				"summon":
					if dist < 400.0:
						_cool = 6.0
						_summon()
				"spawn_minion":
					if dist < 380.0:
						_cool = 5.0
						_summon()
				"ground_wave":
					if dist < 300.0:
						_cool = 2.8
						_fire(p, 0.0, true)
				"fire_ring":
					if dist < 260.0:
						_cool = 3.2
						for k in range(6):
							var ang := TAU * k / 6.0
							_fire_dir(Vector2(cos(ang), sin(ang)) * 220.0)
				"homing":
					if dist < 420.0:
						_cool = 2.6
						_fire(p, 0.0)
				"boomerang":
					if dist < 400.0:
						_cool = 3.0
						_fire(p, 0.0)
				"laser_telegraph":
					if dist < 520.0:
						_cool = 3.4
						_fire(p, 0.0, false, 2.0)
				"mortar":
					if dist < 460.0:
						_cool = 3.0
						_fire(p, 0.0, true)
				"mirror_shot":
					if dist < 400.0:
						_cool = 2.2
						_fire(p, 0.0)
						_fire_dir(Vector2(-_dir * 300.0, -240.0))
				"web":
					if dist < 360.0:
						_cool = 2.6
						_fire(p, 0.0)
				"poison_cloud":
					if dist < 260.0:
						_cool = 3.4
						_fire_dir(Vector2(0, -90))
				"ice_shard":
					if dist < 420.0:
						_cool = 2.4
						_fire(p, 0.0)
				"curse":
					if dist < 300.0:
						_cool = 4.0
						_fire(p, 0.0)
				"spikes":
					if dist < 90.0:
						_cool = 2.2
						_hit(p)
				"heal":
					if _cool <= 0.0 and hp < int(data["hp"]):
						_cool = 5.0
						hp = mini(int(data["hp"]), hp + 2)
				"shield":
					if _cool <= 0.0:
						_cool = 4.5
						modulate = Color(1.2, 1.2, 1.6)
						var t := create_tween()
						t.tween_property(self, "modulate", Color.WHITE, 0.8)
				"rage":
					if _cool <= 0.0:
						_cool = 3.0
						data["speed"] = int(float(data["speed"]) * 1.15)
				"drop_spike":
					if dist < 200.0:
						_cool = 2.4
						_fire_dir(Vector2(0, 240.0))
				"arc_shot":
					if dist < 440.0:
						_cool = 2.3
						_fire(p, 0.2, true)
				"tri_lob":
					if dist < 440.0:
						_cool = 2.9
						_fire(p, 0.0, true)
						_fire(p, 0.5, true)
						_fire(p, -0.5, true)
				"counter":
					if near:
						_hit(p)
					elif dist < 300.0:
						_cool = 2.5
						_fire(p, 0.0)


func _fire(target: Node2D, spread: float, lob: bool = false, speed_scale: float = 1.0) -> void:
	var b: Node2D = BONE_SCENE.instantiate()
	get_parent().add_child(b)
	b.global_position = global_position + Vector2(_dir * 14, -34)
	var aim: Vector2 = target.global_position + Vector2(0, -34) + Vector2(spread * 260.0, -spread * 120.0)
	b.floor_y = global_position.y + 6.0
	if b.has_method("aim_at"):
		b.aim_at(aim)
		if lob:
			b.velocity.y -= 150.0
		if speed_scale != 1.0:
			b.velocity *= speed_scale
	b.add_to_group("enemy_shots")
	Sfx.play_varied("swing", 0.2, -9.0)


func _fire_dir(v: Vector2) -> void:
	var b: Node2D = BONE_SCENE.instantiate()
	get_parent().add_child(b)
	b.global_position = global_position + Vector2(0, -34)
	b.floor_y = global_position.y + 400.0
	b._life = 1.6
	b.velocity = v
	b.add_to_group("enemy_shots")


func _summon() -> void:
	var e: Node2D = load("res://scenes/actors/enemy.tscn").instantiate()
	e.enemy_id = enemy_id
	e.position = position + Vector2(_dir * 40, -16)
	get_parent().add_child(e)
	Sfx.play_varied("pickup", 0.1, -6.0)


func _hit(p: Node2D) -> void:
	if p.has_method("take_damage"):
		p.take_damage(int(data.get("damage", 1)), global_position.x)


func take_damage(amount: int, from_x: float) -> void:
	hp -= amount
	Sfx.play_varied("z_hit", 0.12)
	if sprite:
		sprite.modulate = Color(2.4, 2.2, 2.0)
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color.WHITE, 0.12)
	velocity.x = 90.0 if from_x > global_position.x else -90.0
	if hp <= 0:
		_die()


func _die() -> void:
	Game.add_kill()
	Game.add_exp(int(data.get("exp", 10)))
	if randf() < 0.28:
		var PICK := load("res://scenes/pickups/pickup.tscn")
		var p: Node2D = PICK.instantiate()
		p.kind = "heart"
		p.global_position = global_position + Vector2(0, -20)
		get_parent().add_child(p)
	Sfx.play_varied("z_die", 0.08)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(queue_free)
