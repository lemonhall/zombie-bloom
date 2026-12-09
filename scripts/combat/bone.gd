extends Node2D
## A thrown bone, aimed with a real ballistic arc at where she stands.
## Plain Node2D with distance-based hits: an Area2D kept dying on its spawn
## frame against the floor, so you never saw it fly.

const DAMAGE := 1
const GRAVITY := 1400.0
const HIT_RADIUS := 30.0
const FLIGHT_TIME := 0.72

var velocity := Vector2.ZERO
var floor_y := 999999.0
var _life := 2.5
var _spin := 0.0
var _done := false


func _ready() -> void:
	z_index = 6
	add_to_group("bones")
	var s := Sprite2D.new()
	s.texture = load("res://assets/hd/castle/fx/bone.png")
	add_child(s)


## Lob it so it reaches `target` in FLIGHT_TIME seconds.
func aim_at(target: Vector2) -> void:
	var t := FLIGHT_TIME
	velocity.x = (target.x - global_position.x) / t
	velocity.y = (target.y - global_position.y) / t - 0.5 * GRAVITY * t


func _physics_process(delta: float) -> void:
	if _done:
		return
	_life -= delta
	velocity.y += GRAVITY * delta
	position += velocity * delta
	_spin += delta * 11.0
	rotation = _spin

	var p := get_tree().get_first_node_in_group("player")
	if p != null and is_instance_valid(p):
		if global_position.distance_to(p.global_position + Vector2(0, -34)) < HIT_RADIUS:
			if p.has_method("take_damage"):
				p.take_damage(DAMAGE, global_position.x)
			_finish()
			return

	if _life <= 0.0 or global_position.y >= floor_y:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.15)
	t.tween_callback(queue_free)
