extends CanvasLayer
## Hearts (HP), heart ammo, current weapon and sub-weapon.

@onready var kill_label: Label = $Root/Kill
@onready var center: Label = $Root/Center
@onready var sub: Label = $Root/Sub
@onready var hint: Label = $Root/Hint
@onready var flash_rect: ColorRect = $Root/Flash
@onready var ammo: Label = $Root/Ammo
@onready var weapon: Label = $Root/Weapon
@onready var sub_weapon: Label = $Root/SubWeapon
@onready var toast_label: Label = $Root/Toast

var _first_weapon := true
@onready var hearts: Array[TextureRect] = [
	$Root/Heart1, $Root/Heart2, $Root/Heart3, $Root/Heart4, $Root/Heart5,
]

var _full: Texture2D
var _empty: Texture2D


func _ready() -> void:
	add_to_group("hud")
	_full = load("res://assets/hd/ui/heart_full.png")
	_empty = load("res://assets/hd/ui/heart_empty.png")
	center.text = ""
	sub.text = ""
	flash_rect.color = Color(1, 1, 1, 0)
	hint.modulate.a = 1.0
	Game.hp_changed.connect(_on_hp)
	Game.kills_changed.connect(_on_kills)
	Game.hearts_changed.connect(_on_hearts)
	Game.weapon_changed.connect(_on_weapon)
	Game.sub_changed.connect(_on_sub)
	_on_hp(Game.hp, Game.MAX_HP)
	_on_kills(Game.kills)
	_on_hearts(Game.hearts)
	_on_weapon(Game.weapon)
	_on_sub(Game.sub)
	var t := create_tween()
	t.tween_interval(6.0)
	t.tween_property(hint, "modulate:a", 0.0, 1.2)


func _on_hp(hp: int, max_hp: int) -> void:
	for i in range(hearts.size()):
		if i < max_hp and i < max_hp:
			hearts[i].visible = true
			hearts[i].texture = _full if i < hp else _empty
		else:
			hearts[i].visible = false


func _on_kills(kills: int) -> void:
	kill_label.text = "KILLS %d" % kills


func _on_hearts(n: int) -> void:
	ammo.text = "x %d" % n
	ammo.modulate = Color(1, 1, 1, 1) if n > 0 else Color(1, 1, 1, 0.55)


func _on_weapon(id: String) -> void:
	weapon.text = Weapons.label(id)
	if _first_weapon:
		_first_weapon = false
		return
	toast("EQUIPPED: " + Weapons.label(id))


func _on_sub(id: String) -> void:
	sub_weapon.text = "SUB: DAGGER" if id != "" else ""


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(1.1)
	t.tween_property(toast_label, "modulate:a", 0.0, 0.5)


func flash() -> void:
	flash_rect.color = Color(0.9, 0.2, 0.25, 0.35)
	var t := create_tween()
	t.tween_property(flash_rect, "color:a", 0.0, 0.28)


func popup_heal() -> void:
	flash_rect.color = Color(0.45, 1.0, 0.55, 0.18)
	var t := create_tween()
	t.tween_property(flash_rect, "color:a", 0.0, 0.35)


func show_end(result: String) -> void:
	if result == "dead":
		center.text = "YOU DIED"
		center.modulate = Color(0.95, 0.35, 0.4)
	else:
		center.text = "STAGE CLEAR"
		center.modulate = Color(0.7, 1.0, 0.8)
	sub.text = "press R"
