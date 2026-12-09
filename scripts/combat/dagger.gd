extends Area2D
class_name Dagger
## Thrown sub-weapon. Costs one heart, flies flat, hurts the first thing it hits.

const SPEED := 430.0
const DAMAGE := 3
const LIFETIME := 1.0

var dir := 1.0
var _dead := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("projectiles")
	collision_layer = 8
	collision_mask = 4
	sprite.flip_h = dir < 0
	body_entered.connect(_on_body)
	var t := get_tree().create_timer(LIFETIME)
	t.timeout.connect(_expire)


func _physics_process(delta: float) -> void:
	position.x += dir * SPEED * delta


func _on_body(body: Node2D) -> void:
	if _dead:
		return
	if body.has_method("take_damage"):
		body.take_damage(DAMAGE, global_position.x)
		dealt()
	else:
		dealt()


func dealt() -> void:
	if _dead:
		return
	_dead = true
	set_deferred("monitoring", false)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.1)
	t.tween_callback(queue_free)


func _expire() -> void:
	if is_instance_valid(self) and not _dead:
		dead_free()


func dead_free() -> void:
	if not is_instance_valid(self):
		return
	_dead = true
	queue_free()
