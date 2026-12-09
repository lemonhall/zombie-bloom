extends CanvasLayer
## HP bar, level + exp bar, heart ammo, weapon, sub-weapon, kills.

@onready var kill_label: Label = $Root/Kill
@onready var center: Label = $Root/Center
@onready var sub: Label = $Root/Sub
@onready var hint: Label = $Root/Hint
@onready var flash_rect: ColorRect = $Root/Flash
@onready var ammo: Label = $Root/Ammo
@onready var weapon: Label = $Root/Weapon
@onready var sub_weapon: Label = $Root/SubWeapon
@onready var toast_label: Label = $Root/Toast
@onready var hp_fill: ColorRect = $Root/HpBar/Fill
@onready var hp_text: Label = $Root/HpBar/Value
@onready var exp_fill: ColorRect = $Root/ExpBar/Fill
@onready var level_label: Label = $Root/Level
@onready var room_label: Label = $Root/Room
@onready var boss_bar: Control = $Root/BossBar
@onready var boss_fill: ColorRect = $Root/BossBar/Fill
@onready var boss_name: Label = $Root/BossBar/Name

const HP_W := 150.0
const EXP_W := 150.0

var _first_weapon := true


func _ready() -> void:
	add_to_group("hud")
	center.text = ""
	sub.text = ""
	flash_rect.color = Color(1, 1, 1, 0)
	boss_bar.visible = false
	hint.modulate.a = 1.0
	Game.hp_changed.connect(_on_hp)
	Game.kills_changed.connect(_on_kills)
	Game.hearts_changed.connect(_on_hearts)
	Game.weapon_changed.connect(_on_weapon)
	Game.sub_changed.connect(_on_sub)
	Game.exp_changed.connect(_on_exp)
	Game.level_up.connect(_on_level_up)
	_on_hp(Game.hp, Game.max_hp)
	_on_kills(Game.kills)
	_on_hearts(Game.hearts)
	_on_weapon(Game.weapon)
	_on_sub(Game.sub)
	_on_exp(Game.exp, Game.exp_to_next(), Game.level)
	var t := create_tween()
	t.tween_interval(7.0)
	t.tween_property(hint, "modulate:a", 0.0, 1.2)


func set_room(text: String) -> void:
	room_label.text = text


func _on_hp(hp: int, mx: int) -> void:
	var ratio := 0.0 if mx <= 0 else clampf(float(hp) / float(mx), 0.0, 1.0)
	hp_fill.size = Vector2(HP_W * ratio, 10.0)
	hp_text.text = "%d / %d" % [hp, mx]


func _on_exp(e: int, need: int, lv: int) -> void:
	var base := Game.exp_total(lv)
	var ratio := 0.0 if need <= 0 else clampf(float(e - base) / float(need), 0.0, 1.0)
	exp_fill.size = Vector2(EXP_W * ratio, 5.0)
	level_label.text = "LV %d" % lv


func _on_level_up(lv: int) -> void:
	toast("LEVEL UP  ->  LV %d" % lv)
	Sfx.play("clear", 1.15, -3.0)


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
	if result == "":
		center.text = ""
		sub.text = ""
		return
	if result == "dead":
		center.text = "YOU DIED"
		center.modulate = Color(0.95, 0.35, 0.4)
	else:
		center.text = "STAGE CLEAR"
		center.modulate = Color(0.7, 1.0, 0.8)
	sub.text = "press R"

## Boss health bar across the top of the screen.
func show_boss(name: String, ratio: float) -> void:
	boss_bar.visible = true
	boss_name.text = name
	boss_fill.size = Vector2(420.0 * clampf(ratio, 0.0, 1.0), 8.0)


func update_boss(ratio: float) -> void:
	boss_fill.size = Vector2(420.0 * clampf(ratio, 0.0, 1.0), 8.0)


func hide_boss() -> void:
	boss_bar.visible = false