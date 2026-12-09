extends Node2D
## One room. With no `def` it builds the hand-authored tutorial stage (tests and
## the traversal probe use that); with a `def` from CastleData it paints that
## room's ASCII map in the castle interior.

signal exited(side: String)

const TILE := 32
const ROWS := 22
const GROUND_ROW := 16

const T_TOP := 0
const T_FILL := 1
const T_BRICK := 2
const T_LEDGE := 3
const T_DARK := 4
const T_SLOPE_UP := 5
const T_SLOPE_DOWN := 6

const PLAYER_SCENE := preload("res://scenes/actors/player.tscn")
const ZOMBIE_SCENE := preload("res://scenes/actors/zombie.tscn")
const BONE_SCENE := preload("res://scenes/actors/bone_thrower.tscn")
const CHARGER_SCENE := preload("res://scenes/actors/charger.tscn")
const ENEMY_SCENE := preload("res://scenes/actors/enemy.tscn")
const BOSS_SCENE := preload("res://scenes/actors/boss.tscn")
const ROCK_TRAP_SCENE := preload("res://scenes/props/rock_trap.tscn")
const CANDLE_SCENE := preload("res://scenes/props/candle.tscn")
const DOOR_SCENE := preload("res://scenes/props/door.tscn")
const SAVE_SCENE := preload("res://scenes/props/save_point.tscn")
const MOVER_SCENE := preload("res://scenes/props/moving_platform.tscn")
const BRITTLE_SCENE := preload("res://scenes/props/brittle_platform.tscn")
const SPRING_SCENE := preload("res://scenes/props/spring.tscn")
const SPIKES_SCENE := preload("res://scenes/props/spikes.tscn")

const PROP_TEX := {
	"|": ["res://assets/hd/castle/props/pillar.png", Vector2(0, -150)],
	"N": ["res://assets/hd/castle/props/window.png", Vector2(0, -62)],
	"T": ["res://assets/hd/castle/props/torch.png", Vector2(0, -46)],
	"H": ["res://assets/hd/castle/props/chandelier.png", Vector2(0, 26)],
	"A": ["res://assets/hd/castle/props/altar.png", Vector2(0, -40)],
}

const CANDLES := [
	{"x": 9, "drop": "heart"}, {"x": 16, "drop": "heart"},
	{"x": 22, "drop": "heart"}, {"x": 31, "drop": "potion"},
	{"x": 40, "drop": "heart"}, {"x": 43, "drop": "knife"},
	{"x": 50, "drop": "heart"}, {"x": 57, "drop": "heart"},
	{"x": 63, "drop": "dagger"}, {"x": 71, "drop": "heart"},
	{"x": 77, "drop": "heart"}, {"x": 79, "drop": "potion"},
	{"x": 92, "drop": "heart"}, {"x": 100, "drop": "heart"},
	{"x": 95, "drop": "whip"}, {"x": 111, "drop": "sword"},
	{"x": 121, "drop": "heart"}, {"x": 124, "drop": "heart"},
]

var def: Dictionary = {}
var player: Player
var camera: Camera2D
var tiled: TileMapLayer
var exit_area: Area2D
var cols := 140
var rows := ROWS

var _cells: Dictionary = {}
var _spawns: Array = []
var _candles: Array = []
var _leaving := false
var _hatch_x := -1.0
var _floor_row := 13
var _grace := 0.45


func setup(d: Dictionary) -> void:
	def = d


func _ready() -> void:
	if def.is_empty():
		cols = 140
		rows = ROWS
		_build_tutorial()
	else:
		cols = int(def.get("width", 60))
		rows = (def["rows"] as Array).size()
		_floor_row = int(def.get("floor_row", CastleData.GROUND_ROW))
		_build_from_def()


func _process(delta: float) -> void:
	if _grace > 0.0:
		_grace -= delta
	if player == null or not is_instance_valid(player):
		return
	if player.global_position.y > rows * TILE + 32:
		player.kill_by_pit()
	if _grace <= 0.0 and _hatch_x > 0.0 and player.is_on_floor() and Input.is_action_pressed("crouch"):
		if absf(player.global_position.x - _hatch_x) < 26.0:
			_on_door_entered("down")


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
	_rect(44, 14, 46, 15, T_BRICK)
	_rect(82, 13, 85, 15, T_BRICK)
	_rect(101, 14, 102, 15, T_BRICK)
	_rect(126, 14, 131, 15, T_BRICK)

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
	_spawn_player_at(3, GROUND_ROW)
	_spawn_zombies()
	_spawn_candles()
	_build_camera()


# ------------------------------------------------------------------ authored room
func _build_from_def() -> void:
	var map: Array = def["rows"]
	var width := 0
	for line: String in map:
		width = maxi(width, line.length())
	cols = width

	# paint the ASCII map into tiles
	for y in range(map.size()):
		var line: String = map[y]
		for x in range(line.length()):
			match line[x]:
				"#":
					var above := "" if y == 0 else String(map[y - 1])[x] if x < String(map[y - 1]).length() else "."
					_cells[Vector2i(x, y)] = T_TOP if above != "#" else T_FILL
				"=":
					_cells[Vector2i(x, y)] = T_LEDGE
				"B":
					_cells[Vector2i(x, y)] = T_BRICK

	_spawns = def.get("spawns", [])
	_candles = def.get("candles", [])

	_build_tiles()
	_build_background()
	_build_props()
	_build_setpiece()
	_build_furniture()
	_build_gimmicks()
	_build_light_pools()
	_build_foreground()
	_place_coffin()
	_spawn_player_def()
	_spawn_zombies()
	_spawn_candles()
	_separate_spawns()
	_build_doors()
	_build_camera()


## Platforms and hazards authored into the room map.
##   m vertical mover   h horizontal mover   D brittle   S spring
##   ^ floor spikes     x ceiling spikes
## One large landmark per room, placed where you cannot miss it.
func _build_setpiece() -> void:
	var kind := String(def.get("setpiece", ""))
	if kind == "":
		return
	var path := "res://assets/hd/castle/setpieces/%s.png" % kind
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	var room_w := cols * TILE
	var x := int(room_w * 0.42)
	var scale_up := 1.7
	s.scale = Vector2(scale_up, scale_up)
	s.position = Vector2(x, _floor_row * TILE - tex.get_height() * scale_up)
	s.z_index = -1
	add_child(s)

	# a soft light behind it so it reads as the focus of the room
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.86, 0.55, 0.30))
	grad.set_color(1, Color(1.0, 0.86, 0.55, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 256
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var glow := Sprite2D.new()
	glow.texture = gt
	glow.position = s.position + Vector2(tex.get_width() * scale_up * 0.5, tex.get_height() * scale_up * 0.5)
	glow.scale = Vector2(2.2, 1.7)
	glow.z_index = -2
	add_child(glow)
	var t := create_tween().set_loops()
	t.tween_property(glow, "modulate:a", 0.65, 2.6)
	t.tween_property(glow, "modulate:a", 0.35, 2.6)


## Warm pools of light around every torch and candle, so a room reads as lit
## rather than evenly grey.
## Arches, vaults and girders between the wall and the play area.
func _build_structure() -> void:
	var zone := String(def.get("zone", "ground"))
	var pb := ParallaxBackground.new()
	pb.name = "Structure"
	add_child(pb)
	var layer := ParallaxLayer.new()
	layer.motion_scale = Vector2(0.55, 0.0)
	pb.add_child(layer)

	var floor_y := _floor_row * TILE
	var w := cols * TILE

	match zone:
		"upper", "ground":
			var tex: Texture2D = load("res://assets/hd/castle/structure/arch.png")
			var x := 120
			while x < w - 120:
				var s := Sprite2D.new()
				s.texture = tex
				s.centered = false
				s.position = Vector2(x, floor_y - tex.get_height())
				s.modulate = Color(0.62, 0.62, 0.70, 0.85)
				layer.add_child(s)
				x += 236
		"crypt":
			var tex: Texture2D = load("res://assets/hd/castle/structure/vault.png")
			var x := 40
			while x < w:
				var s := Sprite2D.new()
				s.texture = tex
				s.centered = false
				s.position = Vector2(x, floor_y - 4 * TILE - tex.get_height() * 0.5)
				s.modulate = Color(0.58, 0.58, 0.66, 0.9)
				layer.add_child(s)
				x += 128
		_:
			var tex: Texture2D = load("res://assets/hd/castle/structure/girder.png")
			var x := 30
			while x < w:
				var s := Sprite2D.new()
				s.texture = tex
				s.centered = false
				s.position = Vector2(x, floor_y - 9 * TILE)
				s.modulate = Color(0.60, 0.62, 0.72, 0.9)
				layer.add_child(s)
				x += 160
			var chain_tex: Texture2D = load("res://assets/hd/castle/structure/chain.png")
			var cx := 90
			while cx < w:
				var c := Sprite2D.new()
				c.texture = chain_tex
				c.centered = false
				c.position = Vector2(cx, floor_y - 10 * TILE)
				c.modulate = Color(0.5, 0.5, 0.6, 0.8)
				layer.add_child(c)
				cx += 210


## Dark columns, chains and swinging lamps in front of the play area: the layer
## that makes the room feel like it has depth.
func _build_foreground() -> void:
	var pb := ParallaxBackground.new()
	pb.name = "Foreground"
	add_child(pb)
	var layer := ParallaxLayer.new()
	layer.motion_scale = Vector2(1.3, 0.0)
	pb.add_child(layer)

	var floor_y := _floor_row * TILE
	var w := cols * TILE

	var col_tex: Texture2D = load("res://assets/hd/castle/structure/column.png")
	var x := 300
	while x < w:
		var s := Sprite2D.new()
		s.texture = col_tex
		s.centered = false
		s.position = Vector2(x, floor_y - col_tex.get_height() + 40)
		s.modulate = Color(1, 1, 1, 0.92)
		layer.add_child(s)
		x += 420

	var chain_tex: Texture2D = load("res://assets/hd/castle/structure/chain.png")
	var cx := 520
	while cx < w:
		var c := Sprite2D.new()
		c.texture = chain_tex
		c.centered = false
		c.position = Vector2(cx, floor_y - 11 * TILE)
		c.modulate = Color(1, 1, 1, 0.55)
		layer.add_child(c)
		cx += 560

	var lamp_tex: Texture2D = load("res://assets/hd/castle/structure/lamp.png")
	var lx := 700
	while lx < w:
		var lamp := Sprite2D.new()
		lamp.texture = lamp_tex
		lamp.centered = false
		lamp.position = Vector2(lx, floor_y - 8 * TILE)
		lamp.modulate = Color(1, 1, 1, 0.85)
		layer.add_child(lamp)
		var t := create_tween().set_loops()
		t.tween_property(lamp, "rotation", 0.06, 1.8).set_trans(Tween.TRANS_SINE)
		t.tween_property(lamp, "rotation", -0.06, 1.8).set_trans(Tween.TRANS_SINE)
		lx += 760


func _build_light_pools() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.80, 0.48, 0.34))
	grad.set_color(1, Color(1.0, 0.60, 0.30, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 192
	gt.height = 192
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)

	var spots: Array = []
	for p: Dictionary in def.get("props", []):
		if String(p["kind"]) == "T":
			spots.append(Vector2(int(p["x"]) * TILE + TILE * 0.5, int(p["row"]) * TILE + TILE * 0.5 - 16))
	for c: Dictionary in def.get("candles", []):
		spots.append(Vector2(int(c["x"]) * TILE + TILE * 0.5, (int(c["row"]) + 1) * TILE - 30))

	for pos in spots:
		var s := Sprite2D.new()
		s.texture = gt
		s.position = pos
		s.scale = Vector2(1.0, 1.0)
		s.z_index = 2
		s.modulate = Color(1, 1, 1, 0.85)
		add_child(s)
		var t := create_tween().set_loops()
		t.tween_property(s, "modulate:a", 0.55, 0.9 + randf() * 0.6)
		t.tween_property(s, "modulate:a", 0.95, 0.9 + randf() * 0.6)


## Small props arranged around the landmark, from the room's own vignette.
func _build_furniture() -> void:
	for f: Dictionary in def.get("furniture", []):
		var kind := String(f["kind"])
		var path := "res://assets/hd/castle/setpieces/%s.png" % kind
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path)
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.position = Vector2(int(f["x"]) * TILE + TILE * 0.5 - tex.get_width() * 0.5,
			(int(f["row"]) + 1) * TILE - tex.get_height())
		s.z_index = -1
		add_child(s)


func _build_gimmicks() -> void:
	var map: Array = def.get("rows", [])
	if map.is_empty():
		return
	for y in range(map.size()):
		var line: String = map[y]
		for x in range(line.length()):
			var ch := line[x]
			if not (ch in ["m", "h", "D", "S", "^", "x", "o"]):
				continue
			if x < 12:
				# never put a hazard or a platform on top of the spawn corner
				continue
			var pos := Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			match ch:
				"m":
					var m: Node2D = MOVER_SCENE.instantiate()
					m.position = pos
					m.travel = Vector2(0, 96)
					m.period = 3.2
					m.phase = float(x % 7) / 7.0
					add_child(m)
				"h":
					var h: Node2D = MOVER_SCENE.instantiate()
					h.position = pos
					h.travel = Vector2(112, 0)
					h.period = 4.0
					h.phase = float(y % 5) / 5.0
					add_child(h)
				"D":
					var b: Node2D = BRITTLE_SCENE.instantiate()
					b.position = pos
					add_child(b)
				"S":
					var s: Node2D = SPRING_SCENE.instantiate()
					s.position = pos
					add_child(s)
				"o":
					var rock_trap: Node2D = ROCK_TRAP_SCENE.instantiate()
					rock_trap.position = pos
					add_child(rock_trap)
				"^", "x":
					var k: Node2D = SPIKES_SCENE.instantiate()
					k.position = pos
					k.ceiling = ch == "x"
					add_child(k)


func _build_props() -> void:
	for p: Dictionary in def.get("props", []):
		var kind := String(p["kind"])
		if not PROP_TEX.has(kind):
			continue
		var entry: Array = PROP_TEX[kind]
		var s := Sprite2D.new()
		s.texture = load(String(entry[0]))
		s.centered = true
		s.position = Vector2(int(p["x"]) * TILE + TILE * 0.5, int(p["row"]) * TILE + TILE * 0.5) + entry[1]
		s.z_index = -1 if kind == "H" else 0
		add_child(s)


func _place_coffin() -> void:
	var c: Variant = def.get("coffin", null)
	if c == null:
		return
	var sp: Node2D = SAVE_SCENE.instantiate()
	sp.position = Vector2(int(c["x"]) * TILE + TILE * 0.5, (int(c["row"]) + 1) * TILE)
	add_child(sp)


func _ground(x0: int, x1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(GROUND_ROW, ROWS):
			_cells[Vector2i(x, y)] = T_TOP if y == GROUND_ROW else T_FILL


func _plat(x: int, row: int, w: int) -> void:
	for i in range(w):
		_cells[Vector2i(x + i, row)] = T_LEDGE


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
	var zone := String(def.get("zone", "ground"))
	var zone_atlas := "res://assets/hd/castle/zones/%s/atlas.png" % zone
	src.texture = load(zone_atlas if ResourceLoader.exists(zone_atlas) else "res://assets/hd/castle/tiles/atlas.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	var full := PackedVector2Array([
		Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])
	var slab := PackedVector2Array([
		Vector2(-16, -16), Vector2(16, -16), Vector2(16, -6), Vector2(-16, -6)])
	for i in range(5):
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	for i in range(5):
		var td := src.get_tile_data(Vector2i(i, 0), 0)
		if i == T_LEDGE:
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, slab)
			td.set_collision_polygon_one_way(0, 0, true)
		elif i != T_DARK:
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, full)
	return ts


# ------------------------------------------------------------------ background
func _build_background() -> void:
	var pb := ParallaxBackground.new()
	pb.name = "Background"
	add_child(pb)

	var sky := ParallaxLayer.new()
	sky.motion_scale = Vector2.ZERO
	var wall := TextureRect.new()
	var zone := String(def.get("zone", "ground"))
	var zone_wall := "res://assets/hd/castle/zones/%s/wall.png" % zone
	wall.texture = load(zone_wall if ResourceLoader.exists(zone_wall) else "res://assets/hd/castle/bg/wall.png")
	wall.size = Vector2(640, 360)
	# the palette is baked into the per-floor wall art
	wall.modulate = Color.WHITE
	sky.add_child(wall)
	pb.add_child(sky)

	var far := ParallaxLayer.new()
	far.motion_scale = Vector2(0.25, 0.0)
	var far_sprite := Sprite2D.new()
	far_sprite.texture = load("res://assets/hd/castle/bg/far_wall.png")
	far_sprite.centered = false
	far_sprite.position = Vector2(0, 120)
	far_sprite.modulate = Color(0.55, 0.55, 0.68, 0.55)
	far.add_child(far_sprite)
	pb.add_child(far)


# ------------------------------------------------------------------ actors
func _spawn_player_at(tile_x: int, tile_row: int) -> void:
	player = PLAYER_SCENE.instantiate()
	player.global_position = Vector2(tile_x * TILE + TILE * 0.5, tile_row * TILE)
	add_child(player)
	player.invuln = 1.2
	player.died.connect(_on_player_died)
	player.shook.connect(_on_player_shook)


## Nearest column with solid floor to `start`, walking in `dir`. Templates are
## not always perfectly rectangular, and landing past the end of the floor is a
## death sentence.
func _floor_col(start: int, dir: int) -> int:
	var rows: Array = def.get("rows", [])
	if rows.size() <= CastleData.GROUND_ROW:
		return start
	var line: String = rows[CastleData.GROUND_ROW]
	var c := clampi(start, 1, line.length() - 2)
	for i in range(24):
		if c > 0 and c < line.length() and line[c] == "#":
			return c
		c += dir
		c = clampi(c, 1, line.length() - 2)
	return start


## Spawn column that is on solid floor AND at least 6 tiles away from the door
## on that side, or she spawns inside the doorway and bounces room to room.
func _spawn_col(side: String) -> int:
	var doors: Dictionary = def.get("doors", {})
	if side != "left" and side != "right":
		return _floor_col(6, 1)
	var dir := 1 if side == "left" else -1
	var col := _floor_col(cols - 6 if side == "right" else 6, dir)
	if doors.has(side):
		var door_x := _floor_col(CastleData.door_x(def, side), dir)
		if absi(col - door_x) < 7:
			# step inward, away from the wall, not into it
			var inward := door_x + (8 if side == "left" else -8)
			col = _floor_col(inward, dir)
	return col


func _spawn_player_def() -> void:
	var entry := String(def.get("entry", "start"))
	var shaft_x := int(def.get("shaft_x", 5))
	if entry == "right":
		_spawn_player_at(_spawn_col("right"), int(def.get("player_row", 10)))
		player.facing = -1
	elif entry == "left":
		_spawn_player_at(_spawn_col("left"), int(def.get("player_row", 10)))
		player.facing = 1
	elif entry == "up":
		# arrived from the floor below: start at the bottom of the shaft
		_spawn_player_at(shaft_x, _floor_row - 2)
	elif entry == "down":
		# arrived from above: a few tiles down, clear of the up-door
		_spawn_player_at(shaft_x, 5)
	else:
		_spawn_player_at(int(def.get("player_x", 2)), int(def.get("player_row", 10)))


func _spawn_zombies() -> void:
	var tier := int(def.get("tier", 0))
	var zone := String(def.get("zone", "ground"))
	for s: Dictionary in _spawns:
		var spawn_kind := String(s["kind"])
		var z: Node2D
		if spawn_kind == "bone":
			z = BONE_SCENE.instantiate()
		elif spawn_kind == "charger":
			z = CHARGER_SCENE.instantiate()
		elif spawn_kind == "roster":
			# the balance tool already decided who lives here, based on the level
			# the player is expected to have on first arrival
			z = ENEMY_SCENE.instantiate()
			var plan: Array = RoomSpawns.enemies_for(String(def.get("id", "")))
			if not plan.is_empty():
				z.enemy_id = String(plan[int(s.get("seed", 0)) % plan.size()])
			else:
				var rng := RandomNumberGenerator.new()
				rng.seed = int(s.get("seed", 1)) + 7919
				z.enemy_id = Enemies.pick_for_zone(zone, rng, 2 + tier * 3)
		else:
			z = ZOMBIE_SCENE.instantiate()
			z.kind = spawn_kind
		z.tier = tier
		z.global_position = Vector2(int(s["x"]) * TILE + TILE * 0.5, int(s.get("row", 12)) * TILE)
		add_child(z)


## Nobody may start on top of the player, or she enters the room already hurt.
## Boss rooms hold one boss instead of the normal horde.
func _spawn_boss(tier: int) -> void:
	var boss: Node2D = BOSS_SCENE.instantiate()
	boss.tier = tier
	boss.global_position = Vector2(cols * TILE * 0.7, (_floor_row - 1) * TILE)
	add_child(boss)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_boss"):
		hud.show_boss(String(def.get("name", "BOSS")), 1.0)
		boss.hp_changed.connect(func(r: float) -> void: hud.update_boss(r))


func _separate_spawns() -> void:
	if player == null:
		return
	for z in get_children():
		if not z.is_in_group("zombies"):
			continue
		var dx: float = z.global_position.x - player.global_position.x
		if absf(dx) < 96.0:
			var push := 128.0 if dx >= 0.0 else -128.0
			var nx: float = clampf(z.global_position.x + push, 48.0, (cols - 2) * TILE)
			z.global_position.x = nx


func _spawn_candles() -> void:
	for c: Dictionary in _candles:
		var k: Node2D = CANDLE_SCENE.instantiate()
		k.drop = String(c["drop"])
		k.global_position = Vector2(int(c["x"]) * TILE + TILE * 0.5, (int(c.get("row", 12))) * TILE)
		add_child(k)


func _build_doors() -> void:
	var doors: Dictionary = def.get("doors", {})
	var shaft_x := int(def.get("shaft_x", 5))
	for side: String in doors:
		var d: Node2D = DOOR_SCENE.instantiate()
		if side == "down":
			# deliberate descent: stand on the hatch and press DOWN. A plain
			# distance check beats an Area2D here, which is fragile to being
			# built during a physics callback.
			_hatch_x = shaft_x * TILE + TILE * 0.5
			var hatch := ColorRect.new()
			hatch.color = Color(0.30, 0.48, 0.85, 0.22)
			hatch.size = Vector2(26, 8)
			hatch.position = Vector2(_hatch_x - 13, _floor_row * TILE - 4)
			hatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(hatch)
			continue
		match side:
			"up":
				# top of the shaft: climb the ledges to reach it
				d.position = Vector2(shaft_x * TILE + TILE * 0.5, 2 * TILE)
			"down":
				# the hole at the bottom of the shaft
				d.position = Vector2(shaft_x * TILE + TILE * 0.5, (CastleData.GROUND_ROW + 1) * TILE)
			_:
				var dir := -1 if side == "right" else 1
				var x := _floor_col(CastleData.door_x(def, side), dir)
				d.position = Vector2(x * TILE + TILE * 0.5, _floor_row * TILE)
		add_child(d)
		d.entered.connect(_on_door_entered.bind(side))


func _on_door_entered(side: String) -> void:
	if OS.get_cmdline_user_args().has("--trace"):
		print("[room] door side=", side, " leaving=", _leaving, " room=", def.get("id", "?"))
	if _leaving or _grace > 0.0:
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
	camera.limit_bottom = rows * TILE
	camera.position = Vector2(player.global_position.x + 60, player.global_position.y - 30)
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
