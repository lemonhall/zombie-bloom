extends Node
## Global run state: HP, kills, hearts (sub-weapon ammo), current weapon and
## sub-weapon. One stage per run in M0; reload_current_scene() restarts.

signal hp_changed(hp: int, max_hp: int)
signal kills_changed(kills: int)
signal hearts_changed(hearts: int)
signal weapon_changed(id: String)
signal sub_changed(id: String)
signal run_ended(result: String)  # "dead" | "clear"

const MAX_HP := 5
const START_HP := 3
const MAX_HEARTS := 99

var hp: int = START_HP
var kills: int = 0
var hearts: int = 0
var weapon: String = "bat"
var owned: Array[String] = ["bat"]
var sub: String = ""
var running: bool = true
var result: String = ""


func _enter_tree() -> void:
	_register_input()


func _register_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE, KEY_W, KEY_UP, KEY_Z],
		"attack": [KEY_J, KEY_K, KEY_X],
		"swap": [KEY_Q],
		"sub": [KEY_L],
		"crouch": [KEY_S, KEY_DOWN],
		"restart": [KEY_R],
		"pause": [KEY_ESCAPE],
	}
	for action: String in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key: int in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	# gamepad: d-pad + face buttons
	var pad := {"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
		"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "sub": JOY_BUTTON_Y,
		"crouch": JOY_BUTTON_DPAD_DOWN, "swap": JOY_BUTTON_LEFT_SHOULDER}
	for action: String in pad:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		var jb := InputEventJoypadButton.new()
		jb.button_index = pad[action]
		InputMap.action_add_event(action, jb)


func reset() -> void:
	hp = START_HP
	kills = 0
	hearts = 0
	weapon = "bat"
	owned = ["bat"]
	sub = ""
	running = true
	result = ""
	hp_changed.emit(hp, MAX_HP)
	kills_changed.emit(kills)
	hearts_changed.emit(hearts)
	weapon_changed.emit(weapon)
	sub_changed.emit(sub)


func hurt(amount: int = 1) -> bool:
	if not running:
		return false
	hp = max(0, hp - amount)
	hp_changed.emit(hp, MAX_HP)
	if hp == 0:
		running = false
		result = "dead"
		run_ended.emit(result)
	return true


func heal(amount: int = 1) -> bool:
	if hp >= MAX_HP:
		return false
	hp = mini(MAX_HP, hp + amount)
	hp_changed.emit(hp, MAX_HP)
	return true


func add_kill() -> void:
	kills += 1
	kills_changed.emit(kills)


func add_hearts(n: int) -> void:
	hearts = clampi(hearts + n, 0, MAX_HEARTS)
	hearts_changed.emit(hearts)


func spend_heart() -> bool:
	if hearts <= 0:
		return false
	add_hearts(-1)
	return true


func set_weapon(id: String) -> void:
	weapon = id
	if not owned.has(id):
		owned.append(id)
	weapon_changed.emit(weapon)


## Picking a weapon up equips it and adds it to the wheel.
func add_weapon(id: String) -> void:
	set_weapon(id)


## Q cycles through every weapon picked up so far.
func cycle_weapon() -> void:
	if owned.size() <= 1:
		return
	var i := owned.find(weapon)
	if i < 0:
		i = 0
	set_weapon(owned[(i + 1) % owned.size()])


func set_sub(id: String) -> void:
	sub = id
	sub_changed.emit(sub)


func clear() -> void:
	if not running:
		return
	running = false
	result = "clear"
	run_ended.emit(result)
