extends Node
class_name Castle
## Owns the current room. Walking through a door frees the room and builds the
## neighbour, which is also what makes every enemy respawn on re-entry.

signal room_changed(id: String, room_name: String)
signal map_changed

const ROOM_SCENE := preload("res://scenes/world/level_01.tscn")

var current: Node2D = null
var current_id := ""
var entry_dir := "start"
var visited: Dictionary = {}

var _busy := false


func _ready() -> void:
	add_to_group("castle")


func start(id: String = "hall", restore_visited: Array = []) -> void:
	visited.clear()
	for v in restore_visited:
		visited[String(v)] = true
	_busy = false
	_enter(id, "start")


func retry() -> void:
	## Death: rebuild the same room and leave the player at its entrance.
	_enter(current_id, entry_dir)


func _enter(id: String, entry: String) -> void:
	if current != null and is_instance_valid(current):
		remove_child(current)
		current.queue_free()
		current = null

	var d := CastleData.room_def(id, entry)
	if d.is_empty():
		push_error("no such room: " + id)
		return

	var room: Node2D = ROOM_SCENE.instantiate()
	room.setup(d)
	add_child(room)
	current = room
	current_id = id
	entry_dir = entry
	visited[id] = true
	room.exited.connect(_on_room_exit)
	room_changed.emit(id, String(d["name"]))
	map_changed.emit()
	_busy = false


func _on_room_exit(side: String) -> void:
	if _busy:
		return
	var d := CastleData.room_def(current_id)
	var doors: Dictionary = d.get("doors", {})
	if not doors.has(side):
		return
	var target := String(doors[side])
	if target == "":
		return
	_busy = true
	var entry := "left" if side == "right" else "right"
	Sfx.play_varied("pickup", 0.05, -6.0)
	# the door fires from a physics callback; building a room there would add
	# collision shapes mid-flush
	call_deferred("_enter", target, entry)


func room_name_of(id: String) -> String:
	for r in CastleData.ROOMS:
		if String(r["id"]) == id:
			return String(r["name"])
	return id
