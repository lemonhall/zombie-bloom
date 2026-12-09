extends Area2D
## The bottom of a shaft: she only descends when she deliberately presses DOWN
## while standing on the hatch, so running across the room cannot drop her.

signal entered

var _inside := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 72)
	shape.shape = rect
	shape.position = Vector2(0, -18)
	add_child(shape)

	var hint := ColorRect.new()
	hint.color = Color(0.35, 0.55, 0.9, 0.12)
	hint.size = Vector2(28, 60)
	hint.position = Vector2(-14, -60)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_inside = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_inside = false


func _process(_delta: float) -> void:
	if _inside and Input.is_action_pressed("crouch"):
		_inside = false
		entered.emit()
