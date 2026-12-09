extends Area2D
class_name Door
## A doorway at a room edge. Walking into it asks the castle to load the
## neighbouring room; the door itself knows nothing about the target.

signal entered

@export var label_text := ""


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body)

	var glow := ColorRect.new()
	glow.name = "Glow"
	glow.color = Color(0.95, 0.72, 0.32, 0.16)
	glow.size = Vector2(30, 104)
	glow.position = Vector2(-15, -104)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var t := create_tween().set_loops()
	t.tween_property(glow, "color:a", 0.30, 1.2)
	t.tween_property(glow, "color:a", 0.08, 1.2)

	var frame := ColorRect.new()
	frame.color = Color(0.06, 0.05, 0.09, 0.55)
	frame.size = Vector2(34, 108)
	frame.position = Vector2(-17, -106)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	glow.z_index = 1

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(34, 104)
	shape.shape = rect
	shape.position = Vector2(0, -52)
	add_child(shape)


func _on_body(body: Node2D) -> void:
	if body.is_in_group("player"):
		entered.emit()
