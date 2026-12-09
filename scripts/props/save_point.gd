extends Area2D
## The save coffin. Walk into it and press UP to write the save file, exactly
## like the GBA save rooms — no saving anywhere else.

const PROMPT := "PRESS UP TO SAVE"

var _inside := false
var _label: Label


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var s := Sprite2D.new()
	s.texture = load("res://assets/hd/castle/props/coffin.png")
	s.position = Vector2(0, -15)
	add_child(s)

	var glow := ColorRect.new()
	glow.color = Color(0.55, 0.72, 1.0, 0.10)
	glow.size = Vector2(64, 40)
	glow.position = Vector2(-32, -40)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var t := create_tween().set_loops()
	t.tween_property(glow, "color:a", 0.26, 1.4)
	t.tween_property(glow, "color:a", 0.06, 1.4)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(72, 56)
	shape.shape = rect
	shape.position = Vector2(0, -24)
	add_child(shape)

	_label = Label.new()
	_label.text = PROMPT
	_label.position = Vector2(-70, -86)
	_label.size = Vector2(140, 20)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("shadow_offset_x", 2)
	_label.add_theme_constant_override("shadow_offset_y", 2)
	_label.visible = false
	add_child(_label)


func _process(_delta: float) -> void:
	if not _inside:
		return
	if Input.is_action_just_pressed("interact"):
		var castle := get_tree().get_first_node_in_group("castle")
		var room_id := ""
		var visited: Dictionary = {}
		if castle != null:
			room_id = castle.current_id
			visited = castle.visited
		if Save.write(room_id, visited):
			Sfx.play("clear", 1.2, -1.0)
			flash_hud()
			_toast("SAVED")
		else:
			_toast("SAVE FAILED")


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_inside = true
		_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_inside = false
		_label.visible = false


func _toast(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("toast"):
		hud.toast(text)


func flash_hud() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("popup_heal"):
		hud.popup_heal()
