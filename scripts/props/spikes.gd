extends Area2D
## Spikes. Touching them costs a hit point and throws her back.
## `ceiling` flips them to hang from above.

@export var width := 32.0
@export var ceiling := false

var _cool := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 18)
	shape.shape = rect
	shape.position = Vector2(0, 8 if ceiling else -8)
	add_child(shape)

	# little triangles, drawn once
	for i in range(int(width / 16.0)):
		var tri := Polygon2D.new()
		var x := -width * 0.5 + 8 + i * 16
		if ceiling:
			tri.polygon = PackedVector2Array([Vector2(x - 7, -16), Vector2(x + 7, -16), Vector2(x, 0)])
		else:
			tri.polygon = PackedVector2Array([Vector2(x - 7, 0), Vector2(x + 7, 0), Vector2(x, 14)])
		tri.color = Color(0.74, 0.76, 0.80, 1.0)
		add_child(tri)
		var base := ColorRect.new()
		base.color = Color(0.34, 0.34, 0.38, 1.0)
		base.size = Vector2(width, 4)
		base.position = Vector2(-width * 0.5, -20 if ceiling else 12)
		base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(base)


func _physics_process(delta: float) -> void:
	if _cool > 0.0:
		_cool -= delta


func _on_body(body: Node2D) -> void:
	if not body.is_in_group("player") or _cool > 0.0:
		return
	_cool = 0.8
	# the player's damage entry point is take_damage(amount, from_x)
	if body.has_method("take_damage"):
		body.take_damage(1, global_position.x)
