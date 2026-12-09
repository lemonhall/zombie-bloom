extends CanvasLayer
## Hearts, kill counter, end-of-run banner, damage flash.

@onready var kill_label: Label = $Root/Kill
@onready var center: Label = $Root/Center
@onready var sub: Label = $Root/Sub
@onready var hint: Label = $Root/Hint
@onready var flash_rect: ColorRect = $Root/Flash
@onready var hearts: Array[TextureRect] = [$Root/Heart1, $Root/Heart2, $Root/Heart3]

var _full: Texture2D
var _empty: Texture2D


func _ready() -> void:
	_full = load("res://assets/hd/ui/heart_full.png")
	_empty = load("res://assets/hd/ui/heart_empty.png")
	center.text = ""
	sub.text = ""
	flash_rect.color = Color(1, 1, 1, 0)
	hint.modulate.a = 1.0
	Game.hp_changed.connect(_on_hp)
	Game.kills_changed.connect(_on_kills)
	_on_hp(Game.hp, Game.MAX_HP)
	_on_kills(Game.kills)
	var t := create_tween()
	t.tween_interval(4.0)
	t.tween_property(hint, "modulate:a", 0.0, 1.2)


func _on_hp(hp: int, max_hp: int) -> void:
	for i in range(hearts.size()):
		if i < max_hp:
			hearts[i].visible = true
			hearts[i].texture = _full if i < hp else _empty
		else:
			hearts[i].visible = false


func _on_kills(kills: int) -> void:
	kill_label.text = "KILLS %d" % kills


func flash() -> void:
	flash_rect.color = Color(0.9, 0.2, 0.25, 0.35)
	var t := create_tween()
	t.tween_property(flash_rect, "color:a", 0.0, 0.28)


func show_end(result: String) -> void:
	if result == "dead":
		center.text = "YOU DIED"
		center.modulate = Color(0.95, 0.35, 0.4)
	else:
		center.text = "STAGE CLEAR"
		center.modulate = Color(0.7, 1.0, 0.8)
	sub.text = "press R"
