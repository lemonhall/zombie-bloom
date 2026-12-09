extends Area2D
## The rock itself: falls, hurts on contact, and breaks on the floor.

const DAMAGE := 1

var velocity := Vector2.ZERO


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body)

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	shape.shape = circle
	add_child(shape)

	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(-12, -10), Vector2(4, -13), Vector2(13, -2),
		Vector2(10, 10), Vector2(-6, 12), Vector2(-13, 2)])
	body.color = Color(0.36, 0.34, 0.36, 1.0)
	add_child(body)
	var hi := Polygon2D.new()
	hi.polygon = PackedVector2Array([Vector2(-8, -8), Vector2(2, -10), Vector2(6, -4)])
	hi.color = Color(0.52, 0.50, 0.52, 1.0)
	add_child(hi)


func _physics_process(delta: float) -> void:
	velocity.y += 2100.0 * delta
	position += velocity * delta
	rotation += delta * 3.0
	if global_position.y > 1200.0:
		queue_free()
		return
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 16), 1)
	if not space.intersect_ray(q).is_empty():
		_shatter()


func _on_body(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if body.has_method("take_damage"):
		body.take_damage(DAMAGE, global_position.x)
	_shatter()


func _shatter() -> void:
	set_deferred("monitoring", false)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.6, 0.4), 0.12)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
	t.tween_callback(queue_free)
