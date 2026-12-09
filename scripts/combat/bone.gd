extends Area2D
## A thrown bone: arcs toward where the player stood, hurts on contact, and
## shatters on the floor.

const DAMAGE := 1

var velocity := Vector2.ZERO
var _life := 3.0
var _spin := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	shape.shape = circle
	add_child(shape)

	for i in range(3):
		var seg := ColorRect.new()
		seg.color = Color(0.92, 0.90, 0.80, 1.0)
		seg.size = Vector2(12, 4)
		seg.position = Vector2(-6, -2 + i * 4 - 4)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(seg)


func launch(to: Vector2, _facing: int) -> void:
	# 45 degree lob that reaches the target x in about 0.9 s
	var dx := to.x
	var t := 0.9
	velocity = Vector2(dx / t, -420.0)


func _physics_process(delta: float) -> void:
	_life -= delta
	velocity.y += 1500.0 * delta
	position += velocity * delta
	_spin += delta * 8.0
	rotation = _spin
	if _life <= 0.0 or global_position.y > 900.0:
		queue_free()
	# shatter on the floor
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 10), 1)
	if not space.intersect_ray(q).is_empty():
		_shatter()


func _on_body(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if body.has_method("take_damage"):
		body.take_damage(DAMAGE, global_position.x)
	_shatter()


func _shatter() -> void:
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.12)
	t.tween_callback(queue_free)
