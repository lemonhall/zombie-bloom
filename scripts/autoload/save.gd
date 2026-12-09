extends Node
## Save rooms only: nothing writes the file except a save coffin, matching the
## GBA games where you had to find a save point.

const PATH := "user://zombie_bloom.save.json"

var pending_room := ""


func has_save() -> bool:
	return FileAccess.file_exists(PATH)


func write(room_id: String, visited: Dictionary) -> bool:
	var data := {
		"version": 1,
		"room": room_id,
		"level": Game.level,
		"exp": Game.exp,
		"max_hp": Game.max_hp,
		"hp": Game.hp,
		"hearts": Game.hearts,
		"weapon": Game.weapon,
		"owned": Game.owned,
		"visited": visited.keys(),
		"saved_at": Time.get_datetime_string_from_system(),
	}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func read() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


## Push the saved numbers into Game; the caller decides which room to open.
func apply_to_game() -> String:
	var d := read()
	if d.is_empty():
		return ""
	Game.level = int(d.get("level", 1))
	Game.exp = int(d.get("exp", 0))
	Game.max_hp = int(d.get("max_hp", 5))
	Game.hp = int(d.get("hp", Game.max_hp))
	Game.hearts = int(d.get("hearts", 0))
	Game.owned = ["bat"]
	for w in d.get("owned", ["bat"]):
		if not Game.owned.has(String(w)):
			Game.owned.append(String(w))
	Game.weapon = String(d.get("weapon", "bat"))
	if not Game.owned.has(Game.weapon):
		Game.owned.append(Game.weapon)
	Game.hp_changed.emit(Game.hp, Game.max_hp)
	Game.hearts_changed.emit(Game.hearts)
	Game.weapon_changed.emit(Game.weapon)
	Game.exp_changed.emit(Game.exp, Game.exp_to_next(), Game.level)
	return String(d.get("room", ""))


func saved_visited() -> Array:
	var d := read()
	return d.get("visited", [])


func wipe() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
