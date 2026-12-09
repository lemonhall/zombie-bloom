extends CharacterBody2D
## Armoured charger: patrols, then rushes at her. Hitting a wall stuns it for a
## moment, which is the opening to hit back.

const PATROL := 46.0
const CHARGE := 250.0
const SIGHT := 340.0
const STUN_TIME := 0.9

@export var tier: int = 0

var hp := 10
var _dir := -1
var _stun := 0.0
var _charging := false
var sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("zombies")
	add_to_group("chargers")
	hp = 10 + tier * 3

	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheet.zombie_frames("brute")
	sprite.modulate = Color(0.72, 0.74, 0.86)
	sprite.scale = Vector2(0.5, 0.5)
	sprite.position = Vector2(0, -49)
	add_child(sprite)
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("walk"):
		sprite.play("walk")

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 64)
	shape.shape = rect
	shape.position = Vector2(0, -32)
	add_child(shape)

	collision_layer = 4
	collision_mask = 1


func _physics_process(delta: float) -> void:
	if _stun > 0.0:
		_stun -= delta
		velocity.x = 0.0
		_gravity(delta)
		move_and_slide()
		return

	var p := get_tree().get_first_node_in_group("player")
	var target_x: float = p.global_position.x if (p != null and is_instance_valid(p)) else global_position.x
	var dx: float = target_x - global_position.x
	var dy: float = absf(p.global_position.y - global_position.y) if (p != null and is_instance_valid(p)) else 999.0

	_charging = absf(dx) < SIGHT and dy < 90.0
	if _charging:
		_dir = 1 if dx > 0 else -1
		velocity.x = _dir * CHARGE
	else:
		velocity.x = _dir * PATROL
		if is_on_wall():
			_dir = -_dir

	if sprite:
		sprite.flip_h = _dir > 0

	_gravity(delta)
	move_and_slide()

	# running into a wall at charge speed stuns it
	if _charging and is_on_wall():
		_stun = STUN_TIME
		_charging = false
		Sfx.play_varied("hit", 0.2, -4.0)
		var cam := get_viewport().get_camera_2d()
		if cam and cam.has_method("shake"):
			cam.shake(2.5, 0.2)


func _gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += 2000.0 * delta
	else:
		velocity.y = 0.0


func take_damage(amount: int, from_x: float) -> void:
	hp -= amount
	Sfx.play_varied("z_hit", 0.12)
	if sprite:
		sprite.modulate = Color(2.4, 2.2, 2.0)
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color(0.72, 0.74, 0.86), 0.12)
	velocity.x = 90.0 if from_x > global_position.x else -90.0
	if hp <= 0:
		_die()


func _die() -> void:
	Game.add_kill()
	Game.add_exp(34 + tier * 8)
	if randf() < 0.4:
		var PICK := load("res://scenes/pickups/pickup.tscn")
		var p: Node2D = PICK.instantiate()
		p.kind = "heart"
		p.global_position = global_position + Vector2(0, -24)
		get_parent().add_child(p)
	Sfx.play_varied("z_die", 0.06)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.45)
	t.tween_callback(queue_free)
