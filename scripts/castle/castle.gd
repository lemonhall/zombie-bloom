extends Node
class_name Castle
## Owns the current room of the 120-room castle. Walking through a door frees
## the room and builds the neighbour, which is also what respawns every enemy.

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


func start(id: String = "", restore_visited: Array = []) -> void:
	visited.clear()
	for v in restore_visited:
		visited[String(v)] = true
	_busy = false
	if id == "":
		id = String(CastleMap.entrance()["id"])
	_enter(id, "start")


func retry() -> void:
	_enter(current_id, entry_dir)


func room_name_of(id: String) -> String:
	var r := CastleMap.by_id(id)
	return String(r.get("name", id))


func _enter(id: String, entry: String) -> void:
	if OS.get_cmdline_user_args().has("--trace"):
		print("[castle] enter ", id, " entry=", entry)
	if current != null and is_instance_valid(current):
		remove_child(current)
		current.queue_free()
		current = null

	var meta := CastleMap.by_id(id)
	if meta.is_empty():
		push_error("no such room: " + id)
		return

	var def := RoomTemplates.build(meta, entry)
	var room: Node2D = ROOM_SCENE.instantiate()
	room.setup(def)
	add_child(room)
	current = room
	current_id = id
	entry_dir = entry
	visited[id] = true
	room.exited.connect(_on_room_exit)
	room_changed.emit(id, String(meta["name"]))
	map_changed.emit()
	_busy = false


func _on_room_exit(side: String) -> void:
	if _busy:
		return
	var meta := CastleMap.by_id(current_id)
	var links: Dictionary = meta.get("links", {})
	if OS.get_cmdline_user_args().has("--trace"):
		print("[castle] exit side=", side, " from=", current_id, " links=", links.keys())
	if not links.has(side):
		return
	var target := String(links[side])
	_busy = true
	var entry: String = String({"right": "left", "left": "right", "up": "up", "down": "down"}.get(side, "start"))
	Sfx.play_varied("pickup", 0.05, -6.0)
	# the door fires inside a physics callback; building a room there would add
	# collision shapes mid-flush
	call_deferred("_enter", target, String(entry))
	if OS.get_cmdline_user_args().has("--trace"):
		print("[castle] deferred to ", target)
