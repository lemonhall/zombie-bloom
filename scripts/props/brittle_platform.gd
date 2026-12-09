extends AnimatableBody2D
## Steps on it and it gives way: 0.4 s of warning, then it falls apart and comes
## back after 2.6 s. Forces you to keep moving instead of standing around.

@export var size := Vector2(56, 12)
@export var warn_time := 0.4
@export var respawn_time := 2.6

var _t := -1.0
var _gone := false
var _body: CollisionShape2D
var _vis: ColorRect
var _shake := 0.0


func _ready() -> void:
	var body := StaticBody2D.new()
	_body = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_body.shape = rect
	body.add_child(_body)
	add_child(body)

	_vis = ColorRect.new()
	_vis.color = Color(0.50, 0.44, 0.36, 1.0)
	_vis.size = size
	_vis.position = -size * 0.5
	_vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vis)
	var edge := ColorRect.new()
	edge.color = Color(0.72, 0.64, 0.48, 1.0)
	edge.size = Vector2(size.x, 3)
	edge.position = -size * 0.5
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)


func _physics_process(delta: float) -> void:
	if _gone:
		_t -= delta
		if _t <= 0.0:
			_gone = false
			_t = -1.0
			_vis.visible = true
			_body.set_deferred("disabled", false)
			_vis.position = -size * 0.5
		return

	var player := get_tree().get_first_node_in_group("player")
	var standing := false
	if player != null and is_instance_valid(player):
		var dx: float = absf(player.global_position.x - global_position.x)
		var dy: float = player.global_position.y - global_position.y
		standing = dx < size.x * 0.5 + 8.0 and dy > -14.0 and dy < 14.0 and player.velocity.y >= -1.0

	if _t < 0.0:
		if standing:
			_t = warn_time
	else:
		_t -= delta
		_shake += delta * 40.0
		_vis.position = -size * 0.5 + Vector2(sin(_shake) * 1.5, 0)
		if _t <= 0.0:
			_gone = true
			_t = respawn_time
			_vis.visible = false
			_body.set_deferred("disabled", true)
