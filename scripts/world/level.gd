extends Node2D
## One room. With no `def` it builds the hand-authored tutorial stage (used by
## the test harnesses); with a `def` from CastleData it builds that room.

signal exited(side: String)

const TILE := 32
const ROWS := 22
const GROUND_ROW := 16

const T_GRASS := 0
const T_DIRT := 1
const T_STONE := 2
const T_PLANK := 3

const PLAYER_SCENE := preload("res://scenes/actors/player.tscn")
const ZOMBIE_SCENE := preload("res://scenes/actors/zombie.tscn")
const CANDLE_SCENE := preload("res://scenes/props/candle.tscn")

const DOOR_SCENE := preload("res://scenes/props/door.tscn")

## Tutorial layout: candles only (the rest of the layout is hardcoded).
const CANDLES := [
	{"x": 9, "drop": "heart"},
	{"x": 16, "drop": "heart"},
	{"x": 22, "drop": "heart"},
	{"x": 31, "drop": "potion"},
	{"x": 40, "drop": "heart"},
	{"x": 43, "drop": "knife"},
	{"x": 50, "drop": "heart"},
	{"x": 57, "drop": "heart"},
	{"x": 63, "drop": "dagger"},
	{"x": 71, "drop": "heart"},
	{"x": 77, "drop": "heart"},
	{"x": 79, "drop": "potion"},
	{"x": 92, "drop": "heart"},
	{"x": 100, "drop": "heart"},
	{"x": 95, "drop": "whip"},
	{"x": 111, "drop": "sword"},
	{"x": 121, "drop": "heart"},
	{"x": 124, "drop": "heart"},
]

var def: Dictionary = {}
var player: Player
var camera: Camera2D
var tiled: TileMapLayer
var exit_area: Area2D
var cols := 140

var _cells: Dictionary = {}
var _spawns: Array = []
var _candles: Array = []
var _leaving := false


func setup(d: Dictionary) -> void:
	def = d


func _ready() -> void:
	if def.is_empty():
		cols = 140
		_build_tutorial()
	else:
		cols = int(def.get("width", 120))
		_build_from_def()


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if player.global_position.y > ROWS * TILE + 32:
		player.kill_by_pit()


# ------------------------------------------------------------------ tutorial
func _build_tutorial() -> void:
	_ground(0, 17)
	_ground(20, 34)
	_ground(37, 52)
	_ground(55, 72)
	_ground(75, 95)
	_ground(98, 139)

	_plat(6, 13, 4)
	_plat(24, 13, 3)
	_plat(28, 11, 3)
	_plat(41, 13, 4)
	_plat(58, 13, 4)
	_plat(64, 11, 5)
	_plat(69, 13, 4)
	_plat(79, 13, 3)
	_plat(88, 11, 4)
	_plat(104, 13, 3)
	_plat(110, 11, 4)
	_plat(116, 13, 4)

	_rect(44, 14, 46, 15, T_STONE)
	_rect(82, 13, 85, 15, T_STONE)
	_rect(101, 14, 102, 15, T_STONE)
	_rect(126, 14, 131, 15, T_STONE)

	_spawns = [
		{"x": 12, "kind": "walker"}, {"x": 15, "kind": "walker"},
		{"x": 24, "kind": "runner"}, {"x": 29, "kind": "walker"},
		{"x": 33, "kind": "brute"}, {"x": 41, "kind": "walker"},
		{"x": 47, "kind": "runner"}, {"x": 50, "kind": "walker"},
		{"x": 60, "kind": "walker"}, {"x": 67, "kind": "runner"},
		{"x": 71, "kind": "walker"}, {"x": 80, "kind": "walker"},
		{"x": 86, "kind": "brute"}, {"x": 90, "kind": "walker"},
		{"x": 100, "kind": "runner"}, {"x": 107, "kind": "walker"},
		{"x": 113, "kind": "brute"}, {"x": 119, "kind": "walker"},
		{"x": 124, "kind": "runner"}, {"x": 130, "kind": "walker"},
	]
	_candles = CANDLES

	_build_tiles()
	_build_background()
	_build_exit()
	_spawn_player_at(3)
	_spawn_zombies()
	_spawn_candles()
	_build_camera()


# ------------------------------------------------------------------ castle room
func _build_from_def() -> void:
	for run: Array in def.get("ground", []):
		_ground(int(run[0]), int(run[1]))
	for p: Array in def.get("plats", []):
		_plat(int(p[0]), int(p[1]), int(p[2]))
	for b: Array in def.get("blocks", []):
		_rect(int(b[0]), int(b[1]), int(b[2]), int(b[3]), T_STONE)

	_spawns = def.get("spawns", [])
	_candles = def.get("candles", [])

	_build_tiles()
	_build_background()
	_spawn_player_entry()
	_spawn_zombies()
	_spawn_candles()
	_build_doors()
	_build_camera()


# ------------------------------------------------------------------ layout
func _ground(x0: int, x1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(GROUND_ROW, ROWS):
			_cells[Vector2i(x, y)] = T_GRASS if y == GROUND_ROW else T_DIRT


func _plat(x: int, row: int, w: int) -> void:
	for i in range(w):
		_cells[Vector2i(x + i, row)] = T_PLANK


func _rect(x0: int, y0: int, x1: int, y1: int, tile: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			_cells[Vector2i(x, y)] = tile


# ------------------------------------------------------------------ tiles
func _build_tiles() -> void:
	tiled = TileMapLayer.new()
	tiled.name = "Tiles"
	tiled.tile_set = _make_tileset()
	add_child(tiled)
	for c: Vector2i in _cells:
		tiled.set_cell(c, 0, Vector2i(int(_cells[c]), 0))


func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/hd/tiles/terrain_hd.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	var full := PackedVector2Array([
		Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])
	var slab := PackedVector2Array([
		Vector2(-16, -16), Vector2(16, -16), Vector2(16, -6), Vector2(-16, -6)])
	for i in range(4):
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	for i in range(4):
		var td := src.get_tile_data(Vector2i(i, 0), 0)
		td.add_collision_polygon(0)
		if i == T_PLANK:
			td.set_collision_polygon_points(0, 0, slab)
			td.set_collision_polygon_one_way(0, 0, true)
		else:
			td.set_collision_polygon_points(0, 0, full)
	return ts


# ------------------------------------------------------------------ background
func _build_background() -> void:
	var pb := ParallaxBackground.new()
	pb.name = "Background"
	add_child(pb)

	var sky := ParallaxLayer.new()
	sky.motion_scale = Vector2.ZERO
	var grad := Gradient.new()
	grad.set_color(0, Color("#080a18"))
	grad.set_color(1, Color("#231a35"))
	grad.add_point(0.55, Color("#141731"))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 640
	gt.height = 360
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var sky_rect := TextureRect.new()
	sky_rect.texture = gt
	sky_rect.size = Vector2(640, 360)
	sky.add_child(sky_rect)
	pb.add_child(sky)

	var stars := ParallaxLayer.new()
	stars.motion_scale = Vector2.ZERO
	var stars_rect := TextureRect.new()
	stars_rect.texture = load("res://assets/hd/bg/stars.png")
	stars_rect.size = Vector2(640, 360)
	stars.add_child(stars_rect)
	pb.add_child(stars)

	var far := ParallaxLayer.new()
	far.motion_scale = Vector2(0.10, 0.0)
	var far_sprite := Sprite2D.new()
	far_sprite.texture = load("res://assets/hd/bg/far.png")
	far_sprite.centered = false
	far_sprite.position = Vector2(0, 40)
	far_sprite.modulate = Color(0.62, 0.67, 0.88, 0.92)
	far.add_child(far_sprite)
	pb.add_child(far)

	var mid := ParallaxLayer.new()
	mid.motion_scale = Vector2(0.20, 0.0)
	var mid_sprite := Sprite2D.new()
	mid_sprite.texture = load("res://assets/hd/bg/mid.png")
	mid_sprite.centered = false
	mid_sprite.position = Vector2(0, 186)
	mid_sprite.modulate = Color(0.50, 0.55, 0.78, 0.92)
	mid.add_child(mid_sprite)
	pb.add_child(mid)


# ------------------------------------------------------------------ actors
func _spawn_player_at(tile_x: int) -> void:
	player = PLAYER_SCENE.instantiate()
	player.global_position = Vector2(tile_x * TILE, GROUND_ROW * TILE)
	add_child(player)
	player.died.connect(_on_player_died)
	player.shook.connect(_on_player_shook)


## Entering through a door puts her just inside the opposite wall.
func _spawn_player_entry() -> void:
	var entry := String(def.get("entry", "start"))
	if entry == "right":
		_spawn_player_at(cols - 5)
		player.facing = -1
	else:
		_spawn_player_at(4)
		if entry == "left":
			player.facing = 1


func _spawn_zombies() -> void:
	var tier := int(def.get("tier", 0))
	for s: Dictionary in _spawns:
		var z: Node2D = ZOMBIE_SCENE.instantiate()
		z.kind = String(s["kind"])
		z.tier = tier
		z.global_position = Vector2(int(s["x"]) * TILE + TILE * 0.5, GROUND_ROW * TILE)
		add_child(z)


func _spawn_candles() -> void:
	for c: Dictionary in _candles:
		var k: Node2D = CANDLE_SCENE.instantiate()
		k.drop = String(c["drop"])
		k.global_position = Vector2(int(c["x"]) * TILE + TILE * 0.5, GROUND_ROW * TILE)
		add_child(k)


func _build_doors() -> void:
	var doors: Dictionary = def.get("doors", {})
	for side: String in doors:
		var x := int(doors.get(side + "_x", CastleData.door_x(def, side)))
		var d: Node2D = DOOR_SCENE.instantiate()
		d.position = Vector2(x * TILE + TILE * 0.5, GROUND_ROW * TILE)
		add_child(d)
		d.entered.connect(_on_door_entered.bind(side))


func _on_door_entered(side: String) -> void:
	if _leaving:
		return
	_leaving = true
	exited.emit(side)


func _build_exit() -> void:
	exit_area = Area2D.new()
	exit_area.name = "Exit"
	exit_area.position = Vector2(134 * TILE + 16, GROUND_ROW * TILE - 44)
	exit_area.collision_layer = 0
	exit_area.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(36, 88)
	shape.shape = rect
	exit_area.add_child(shape)
	add_child(exit_area)

	var glow := ColorRect.new()
	glow.name = "Glow"
	glow.color = Color(0.55, 0.95, 0.75, 0.16)
	glow.size = Vector2(32, 88)
	glow.position = Vector2(-16, -44)
	exit_area.add_child(glow)
	var t := create_tween().set_loops()
	t.tween_property(glow, "color:a", 0.34, 1.1)
	t.tween_property(glow, "color:a", 0.10, 1.1)

	exit_area.body_entered.connect(_on_exit_body)


func _build_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.set_script(load("res://scripts/world/camera_rig.gd"))
	add_child(camera)
	camera.limit_left = 0
	camera.limit_right = cols * TILE
	camera.limit_top = 0
	camera.limit_bottom = ROWS * TILE
	camera.position = Vector2(3 * TILE + 60, GROUND_ROW * TILE - 30)
	camera.make_current()
	camera.follow(player)


func _on_exit_body(body: Node2D) -> void:
	if body == player:
		Sfx.play("clear", 1.0, -2.0)
		Game.clear()


func _on_player_died() -> void:
	if camera and camera.has_method("shake"):
		camera.shake(3.0, 0.35)


func _on_player_shook(strength: float) -> void:
	if camera and camera.has_method("shake"):
		camera.shake(strength, 0.18)
