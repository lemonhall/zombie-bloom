class_name RoomTemplates
extends RefCounted
## Placeholder layouts for the 120 named rooms.
##
## Every room in CastleMap must be walkable NOW; the per-room hand-drawn art
## comes later. A room picks a template by kind + theme, gets a vertical shaft
## if the castle map links it up or down, then enemy count follows the depth.
##
## legend matches CastleData:  #  floor   =  one-way ledge   B  masonry
##                            P  start   z/r/b  enemies    c/q/w  candles
##                            C  save coffin   A  altar   | T N H  props

const SHAFT_X := 5
const FLOOR_ROW := 13

const TEMPLATES := {
	"corridor": [
		"BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
		"B......................................B",
		"B...N........H...............N.........B",
		"B......................................B",
		"B......=====.........=====.............B",
		"B......................................B",
		"B..c................q.............c....B",
		"B......................................B",
		"B........=====...........=====.........B",
		"B......................................B",
		"B..P.....z......r...........z......r...B",
		"B......................................B",
		"B......................................B",
		"B#########...##########...#############B",
		"B#########...##########...#############B",
		"B#########...##########...#############B",
	],
	"hall": [
		"BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
		"B......................................................B",
		"B..N..........H.................H............N.........B",
		"B......................................................B",
		"B.......====..........====...........====..............B",
		"B......................................................B",
		"B..c.................c.................q..........c....B",
		"B......................................................B",
		"B..........|.....====........====.....|................B",
		"B......................................................B",
		"B..P......z...........z....r..........z.........r......B",
		"B....T.......................................T.........B",
		"B......................................................B",
		"B##########......#########.......#########........#####B",
		"B##########......#########.......#########........#####B",
		"B##########......#########.......#########........#####B",
	],
	"crypt": [
		"BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
		"B..............................................B",
		"BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
		"B.........T........................T...........B",
		"B......====............====....................B",
		"B..............................................B",
		"B..c................q.................c........B",
		"B..............................................B",
		"B..........=====...........====................B",
		"B..............................................B",
		"B..P....b.........z....r........b.......z......B",
		"B..............................................B",
		"B..............................................B",
		"B##########....##########.....#################B",
		"B##########....##########.....#################B",
		"B##########....##########.....#################B",
	],
	"save": [
		"BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
		"B......................................B",
		"B...N...H................H.......N.....B",
		"B......................................B",
		"B.......====..........====.............B",
		"B......................................B",
		"B..c..............q...............c....B",
		"B......................................B",
		"B............|.......|.................B",
		"B......................................B",
		"B..P.......z...................r.......B",
		"B..............C.......................B",
		"B......................................B",
		"B#############.....##########.....#####B",
		"B#############.....##########.....#####B",
		"B#############.....##########.....#####B",
	],
	"boss": [
		"BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
		"B..................................B",
		"B..N.......H............H......N...B",
		"B..................................B",
		"B........====........====..........B",
		"B..................................B",
		"B..c.........................c.....B",
		"B..................................B",
		"B.........A............A...........B",
		"B..................................B",
		"B..P.......b...........b...........B",
		"B.......T................T.........B",
		"B..................................B",
		"B##################################B",
		"B##################################B",
		"B##################################B",
	],
}

## theme -> props drawn at fixed slots
const THEME_PROPS := {
	"bone": ["N", "|", "T", "N"],
	"water": ["T", "N", "|", "N"],
	"book": ["N", "|", "N", "|"],
	"brass": ["H", "N", "H", "N"],
	"cloth": ["N", "H", "|", "N"],
	"iron": ["|", "T", "|", "T"],
	"candle": ["H", "N", "T", "N"],
	"food": ["|", "T", "|", "N"],
	"garden": ["N", "T", "N", "|"],
	"stone": ["|", "T", "N", "|"],
}

const DEPTH_TIER := {"tower": 0, "upper": 1, "ground": 1, "crypt": 2, "abyss": 3}


static func template_for(room: Dictionary) -> String:
	var kind := String(room["kind"])
	if kind == "save":
		return "save"
	if kind == "boss":
		return "boss"
	match String(room["theme"]):
		"bone", "water":
			return "crypt"
		"book", "cloth", "candle":
			return "hall"
		_:
			return "corridor"


static func build(room: Dictionary, entry: String) -> Dictionary:
	var tpl := template_for(room)
	var rows: Array = []
	for line: String in TEMPLATES[tpl]:
		rows.append(line)

	var links: Dictionary = room["links"]
	var needs_shaft := links.has("up") or links.has("down")
	if needs_shaft:
		_add_shaft(rows)
	_add_coffin(rows, String(room["kind"]))
	_add_theme_props(rows, String(room["theme"]))
	_add_enemies(rows, room)

	# every row must end on the same wall column, otherwise doors and spawns land
	# past the end of the floor
	var width: int = 0
	for r: String in rows:
		width = maxi(width, r.length())
	for i in range(rows.size()):
		var line: String = rows[i]
		if line.length() < width:
			line = line + ".".repeat(width - line.length())
		line = line.substr(0, width - 1) + "B"
		rows[i] = line

	return {
		"id": String(room["id"]),
		"name": String(room["name"]),
		"zone": String(room["zone"]),
		"theme": String(room["theme"]),
		"tier": int(DEPTH_TIER.get(String(room["zone"]), 1)),
		"width": width,
		"rows": rows,
		"doors": links,
		"entry": entry,
		"player_x": 3,
		"player_row": 10,
		"shaft_x": SHAFT_X,
		"has_shaft": needs_shaft,
		"spawns": _parse(rows, "zr b"),
		"candles": _parse_candles(rows),
		"props": _parse_props(rows),
		"coffin": _find(rows, "C"),
	}


static func _add_shaft(rows: Array) -> void:
	# a column of ledges you can climb, with a hole in the floor at the bottom
	for y in [11, 8, 5, 2]:
		rows[y] = _poke(rows[y], SHAFT_X - 1, "===")
	for y in range(3, FLOOR_ROW):
		rows[y] = _poke(rows[y], SHAFT_X, ".")
	# the floor stays solid: descending is a deliberate DOWN press on the hatch,
	# otherwise anyone walking across would fall into the shaft and die


static func _add_coffin(rows: Array, kind: String) -> void:
	if kind != "save":
		return
	rows[11] = _poke(rows[11], 20, "C")


static func _add_theme_props(rows: Array, theme: String) -> void:
	var set: Array = THEME_PROPS.get(theme, THEME_PROPS["stone"])
	var slots := [10, 22, 34, 44]
	for i in range(mini(slots.size(), set.size())):
		var x: int = slots[i]
		if x >= rows[10].length() - 2:
			continue
		rows[10] = _poke(rows[10], x, String(set[i]))


static func _add_enemies(rows: Array, room: Dictionary) -> void:
	var depth := int(DEPTH_TIER.get(String(room["zone"]), 1))
	var count := 3 + depth * 2 + (2 if String(room["kind"]) == "boss" else 0)
	var width: int = rows[10].length()
	var kinds := ["z", "z", "r", "b"]
	var placed := 0
	var x := 8
	while placed < count and x < width - 6:
		if rows[10][x] == ".":
			rows[10] = _poke(rows[10], x, String(kinds[placed % kinds.size()]))
			placed += 1
		x += 4
	# pad the enemy row with quiet space so it does not look like a wall of enemies
	return


static func _poke(line: String, x: int, text: String) -> String:
	if x < 0 or x >= line.length():
		return line
	var chars := line.split("")
	var out := ""
	for i in range(line.length()):
		out += text if i >= x and i < x + text.length() else line[i]
	return out


static func _find(rows: Array, ch: String) -> Variant:
	for y in range(rows.size()):
		var line: String = rows[y]
		var x := line.find(ch)
		if x >= 0:
			return {"x": x, "row": y}
	return null


static func _parse(rows: Array, _chars: String) -> Array:
	var out: Array = []
	for y in range(rows.size()):
		var line: String = rows[y]
		for x in range(line.length()):
			var ch := line[x]
			if ch == "z" or ch == "r" or ch == "b":
				var kind: String = String({"z": "walker", "r": "runner", "b": "brute"}[ch])
				out.append({"x": x, "row": y, "kind": String(kind)})
	return out


static func _parse_candles(rows: Array) -> Array:
	var out: Array = []
	for y in range(rows.size()):
		var line: String = rows[y]
		for x in range(line.length()):
			var ch := line[x]
			if ch == "c" or ch == "q" or ch == "w":
				var drop: String = String({"c": "heart", "q": "potion", "w": "whip"}[ch])
				out.append({"x": x, "row": y - 1, "drop": String(drop)})
	return out


static func _parse_props(rows: Array) -> Array:
	var out: Array = []
	for y in range(rows.size()):
		var line: String = rows[y]
		for x in range(line.length()):
			var ch := line[x]
			if ch in ["|", "T", "N", "H", "A"]:
				out.append({"x": x, "row": y, "kind": ch})
	return out
