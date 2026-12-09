extends Area2D
## Ceiling trap: walk under it and a rock comes down. It shakes first, so a
## careful player can step back out.

const ROCK_SCENE := preload("res://scenes/props/falling_rock.tscn")
const COOLDOWN := 3.2

var _armed := true
var _inside := false
var _timer := 0.0
var _hint: ColorRect


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 120)
	shape.shape = rect
	shape.position = Vector2(0, 40)
	add_child(shape)

	_hint = ColorRect.new()
	_hint.color = Color(0.30, 0.26, 0.24, 0.55)
	_hint.size = Vector2(30, 16)
	_hint.position = Vector2(-15, -8)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and _armed:
		_inside = true
		_timer = 0.45


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_inside = false


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _hint:
			_hint.position.x = -15 + sin(_timer * 60.0) * 3.0
		if _timer <= 0.0:
			_drop()
			_armed = false


func _drop() -> void:
	var rock: Node2D = ROCK_SCENE.instantiate()
	rock.global_position = global_position + Vector2(0, 24)
	get_parent().add_child(rock)
	Sfx.play_varied("land", 0.25, -6.0)
	await get_tree().create_timer(COOLDOWN).timeout
	_armed = true
	if _hint:
		_hint.position.x = -15
