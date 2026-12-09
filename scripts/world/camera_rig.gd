extends Camera2D
## Follows the girl with look-ahead and a shake hook. Limits come from the level.

var target: Node2D = null
var look_ahead := 26.0
var smooth := 9.0
var _shake := 0.0
var _shake_t := 0.0
var _shake_total := 1.0


func _ready() -> void:
	position_smoothing_enabled = false
	ignore_rotation = true


func follow(node: Node2D) -> void:
	target = node
	if target:
		global_position = target.global_position + Vector2(0, -18)


func shake(strength: float, duration: float = 0.18) -> void:
	_shake = strength
	_shake_t = duration
	_shake_total = maxf(duration, 0.001)


func _process(delta: float) -> void:
	if target == null:
		return
	var dir := 1.0
	if "facing" in target:
		dir = float(target.facing)
	var desired := target.global_position + Vector2(dir * look_ahead, -14)
	# never lag so far that the girl leaves the frame
	var next_pos := global_position.lerp(desired, 1.0 - exp(-smooth * delta))
	global_position = next_pos

	if _shake_t > 0.0:
		_shake_t = maxf(_shake_t - delta, 0.0)
		var k := _shake_t / _shake_total
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * k
	else:
		offset = Vector2.ZERO
