extends Node
## Global run state. One stage per run in M0; reload_current_scene() restarts.

signal hp_changed(hp: int, max_hp: int)
signal kills_changed(kills: int)
signal run_ended(result: String)  # "dead" | "clear"

const MAX_HP := 3

var hp: int = MAX_HP
var kills: int = 0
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
	# gamepad: d-pad + A/B
	var pad := {"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
		"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "crouch": JOY_BUTTON_DPAD_DOWN}
	for action: String in pad:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		var jb := InputEventJoypadButton.new()
		jb.button_index = pad[action]
		InputMap.action_add_event(action, jb)


func reset() -> void:
	hp = MAX_HP
	kills = 0
	running = true
	result = ""
	hp_changed.emit(hp, MAX_HP)
	kills_changed.emit(kills)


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


func add_kill() -> void:
	kills += 1
	kills_changed.emit(kills)


func clear() -> void:
	if not running:
		return
	running = false
	result = "clear"
	run_ended.emit(result)
