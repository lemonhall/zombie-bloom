extends Sprite2D
## Whip lash: six frames from coiled to fully extended, then it vanishes.
## Spawned as a child of the player so it follows her for its short life.

const DUR := 0.26
const SCALE := 0.85

var _t := 0.0
var _frames: Array[Texture2D] = []


func _ready() -> void:
	z_index = 3
	scale = Vector2(SCALE, SCALE)
	centered = false
	for i in range(6):
		var p := "res://assets/hd/items/whip_%d.png" % i
		if ResourceLoader.exists(p):
			_frames.append(load(p))
	if not _frames.is_empty():
		texture = _frames[0]
		# the braid sits on the frame's vertical centre line; put that line on the grip
		offset = Vector2(0.0, -_frames[0].get_height() * 0.5)


func _process(delta: float) -> void:
	_t += delta
	if _frames.is_empty():
		queue_free()
		return
	var k := clampf(_t / DUR, 0.0, 1.0)
	var idx := int(k * _frames.size())
	texture = _frames[mini(idx, _frames.size() - 1)]
	if _t >= DUR:
		queue_free()
