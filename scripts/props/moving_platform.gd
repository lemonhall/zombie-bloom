extends AnimatableBody2D
## A platform that slides between two points. `sync_to_physics` keeps the player
## riding it instead of sliding off.

@export var travel := Vector2(96, 0)
@export var period := 3.0
@export var phase := 0.0
@export var size := Vector2(64, 12)

var _t := 0.0
var _origin := Vector2.ZERO


func _ready() -> void:
	_origin = position
	sync_to_physics = true
	_t = phase * period

	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	add_child(body)

	var vis := ColorRect.new()
	vis.color = Color(0.42, 0.40, 0.38, 1.0)
	vis.size = size
	vis.position = -size * 0.5
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vis)
	var edge := ColorRect.new()
	edge.color = Color(0.62, 0.60, 0.55, 1.0)
	edge.size = Vector2(size.x, 3)
	edge.position = -size * 0.5
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)


func _physics_process(delta: float) -> void:
	_t += delta
	var k := 0.5 - 0.5 * cos(TAU * _t / maxf(period, 0.1))
	position = _origin + travel * k
