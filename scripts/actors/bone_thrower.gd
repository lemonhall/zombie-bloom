extends CharacterBody2D
## Bone thrower: stands still, faces the player and lobs a bone in an arc.
## The counter is to close the distance or use the whip.

const BONE_SCENE := preload("res://scenes/combat/bone.tscn")
const THROW_INTERVAL := 1.7
const RANGE := 520.0
const WALK := 34.0

@export var tier: int = 0

var hp := 4
var _cool := 0.7
var _facing := -1
var sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("zombies")
	add_to_group("bone_throwers")
	hp = 4 + tier

	# a pale silhouette keeps the enemy language but reads as "skeleton"
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheet.skeleton_frames()
	sprite.modulate = Color(1, 1, 1)
	# 0.8 of a 116 px canvas, feet on the floor line
	sprite.scale = Vector2(0.8, 0.8)
	sprite.position = Vector2(0, -40)
	add_child(sprite)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")
	elif sprite.sprite_frames != null and sprite.sprite_frames.get_animation_names().size() > 0:
		sprite.play(sprite.sprite_frames.get_animation_names()[0])

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22, 64)
	shape.shape = rect
	shape.position = Vector2(0, -32)
	add_child(shape)

	collision_layer = 4
	collision_mask = 1


func _physics_process(delta: float) -> void:
	_cool -= delta
	var p := get_tree().get_first_node_in_group("player")
	if p == null or not is_instance_valid(p):
		return
	var dx: float = p.global_position.x - global_position.x
	var dy: float = absf(p.global_position.y - global_position.y)
	_facing = 1 if dx > 0 else -1
	if sprite:
		# the art faces right by default, so it flips when she is on the left
		sprite.flip_h = _facing < 0

	if _cool <= 0.0 and absf(dx) < RANGE and dy < 160.0:
		_cool = THROW_INTERVAL
		_throw(p)

	# gravity only: he does not chase
	if not is_on_floor():
		velocity.y += 1800.0 * delta
		move_and_slide()


func _throw(target: Node2D) -> void:
	var bone: Node2D = BONE_SCENE.instantiate()
	# spawn in world space at hand height; as a child it appeared at his feet and
	# died on the first frame, so you never saw it fly
	get_parent().add_child(bone)
	bone.global_position = global_position + Vector2(_facing * 20, -86)
	bone.floor_y = global_position.y + 6.0
	bone.aim_at(target.global_position + Vector2(0, -34))
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("throw"):
		sprite.play("throw")
	Sfx.play_varied("swing", 0.2, -6.0)


func take_damage(amount: int, from_x: float) -> void:
	hp -= amount
	Sfx.play_varied("z_hit", 0.1)
	if sprite:
		sprite.modulate = Color(2.2, 2.2, 2.0)
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color(0.92, 0.94, 0.86), 0.12)
	velocity.x = 40.0 if from_x > global_position.x else -40.0
	if hp <= 0:
		_die()


func _die() -> void:
	Game.add_kill()
	Game.add_exp(18 + tier * 6)
	_drop()
	Sfx.play_varied("z_die", 0.08)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(queue_free)


func _drop() -> void:
	if randf() > 0.3:
		return
	var PICK := load("res://scenes/pickups/pickup.tscn")
	var p: Node2D = PICK.instantiate()
	p.kind = "heart"
	p.global_position = global_position + Vector2(0, -24)
	get_parent().add_child(p)
