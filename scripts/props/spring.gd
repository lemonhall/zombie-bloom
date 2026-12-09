extends Area2D
## Spring pad: launches her straight up, high enough to reach a ledge that is
## out of a normal jump's range.

const POWER := 1250.0

var _cool := 0.0
var _vis: ColorRect


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 18)
	shape.shape = rect
	shape.position = Vector2(0, -9)
	add_child(shape)

	_vis = ColorRect.new()
	_vis.color = Color(0.86, 0.72, 0.30, 1.0)
	_vis.size = Vector2(40, 12)
	_vis.position = Vector2(-20, -12)
	_vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vis)
	var cap := ColorRect.new()
	cap.color = Color(0.98, 0.90, 0.55, 1.0)
	cap.size = Vector2(36, 4)
	cap.position = Vector2(-18, -14)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cap)


func _physics_process(delta: float) -> void:
	if _cool > 0.0:
		_cool -= delta


func _on_body(body: Node2D) -> void:
	if not body.is_in_group("player") or _cool > 0.0:
		return
	_cool = 0.35
	body.velocity.y = -POWER
	body.state = 2  # Player.State.JUMP
	body.air_jumps = maxi(body.air_jumps, 1)
	Sfx.play_varied("jump2", 0.15, -3.0)
	var t := create_tween()
	t.tween_property(_vis, "scale:y", 0.4, 0.06)
	t.tween_property(_vis, "scale:y", 1.0, 0.14)
