class_name CastleData
extends RefCounted
## The castle: a grid of rooms, each one the size of the old single stage.
## Rooms are pure data (seeded), so a save file only needs the ids.

const TILE := 32
const GROUND_ROW := 16
const ROWS := 22

## id, grid position, display name, tier (difficulty), width in tiles
const ROOMS := [
	{"id": "hall", "x": 0, "y": 0, "name": "ENTRANCE HALL", "tier": 0, "width": 120, "seed": 1101},
	{"id": "gallery", "x": 1, "y": 0, "name": "CANDLE GALLERY", "tier": 0, "width": 130, "seed": 2202},
	{"id": "corridor", "x": 2, "y": 0, "name": "NORTH CORRIDOR", "tier": 1, "width": 140, "seed": 3303},
	{"id": "crypt", "x": 2, "y": 1, "name": "UNDER-CRYPT", "tier": 1, "width": 120, "seed": 4404},
	{"id": "church", "x": 1, "y": 1, "name": "BONE CHURCH", "tier": 2, "width": 130, "seed": 5505},
	{"id": "vault", "x": 0, "y": 1, "name": "SEALED VAULT", "tier": 3, "width": 110, "seed": 6606},
]

## left/right door targets. A door on the right of a room in row 0 can lead
## down into row 1: the doorway reads as a stair.
const LINKS := {
	"hall": {"right": "gallery"},
	"gallery": {"left": "hall", "right": "corridor"},
	"corridor": {"left": "gallery", "right": "crypt"},
	"crypt": {"left": "church"},
	"church": {"left": "vault", "right": "crypt"},
	"vault": {"right": "church"},
}

const KINDS := ["walker", "walker", "walker", "runner", "runner", "brute"]

const DROPS := ["heart", "heart", "heart", "heart", "potion", "dagger", "knife", "sword", "whip"]


static func room_ids() -> Array:
	var out: Array = []
	for r in ROOMS:
		out.append(String(r["id"]))
	return out


static func room_def(id: String, entry: String = "start") -> Dictionary:
	var meta := {}
	for r in ROOMS:
		if String(r["id"]) == id:
			meta = r
			break
	if meta.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = int(meta["seed"])
	var width := int(meta["width"])
	var tier := int(meta["tier"])
	var doors: Dictionary = LINKS.get(id, {})

	var def := {
		"id": id,
		"name": String(meta["name"]),
		"grid": Vector2i(int(meta["x"]), int(meta["y"])),
		"tier": tier,
		"width": width,
		"doors": doors,
		"entry": entry,
		"ground": [],
		"plats": [],
		"blocks": [],
		"spawns": [],
		"candles": [],
	}

	# ground runs with 2-3 tile pits
	var x := 0
	while x < width:
		var run := rng.randi_range(9, 20)
		var end: int = mini(width - 1, x + run)
		def["ground"].append([x, end])
		x = end + 1
		if x >= width - 1:
			break
		x += 3 if rng.randf() < 0.25 else 2

	# platforms
	for i in range(int(meta["width"]) / 18.0):
		var px := rng.randi_range(4, width - 9)
		var row := rng.randi_range(11, 13)
		def["plats"].append([px, row, rng.randi_range(2, 4)])

	# stone cover
	for i in rng.randi_range(1, 2 + tier):
		var bx := rng.randi_range(6, width - 8)
		def["blocks"].append([bx, 14, bx + rng.randi_range(1, 2), 15])

	# zombies: budget grows with tier
	var count := 9 + tier * 4
	for i in count:
		var zx := rng.randi_range(6, width - 6)
		var kind = KINDS[rng.randi_range(0, KINDS.size() - 1)]
		if tier >= 2 and rng.randf() < 0.35:
			kind = "brute"
		def["spawns"].append({"x": zx, "kind": kind})

	# candles: one per ~18 tiles
	var candle_n := int(width / 18.0)
	for i in candle_n:
		var cx := rng.randi_range(4, width - 5)
		var drop = DROPS[rng.randi_range(0, DROPS.size() - 1)]
		def["candles"].append({"x": cx, "drop": drop})

	return def


## Doors are placed a few tiles in from the edge so the player never spawns on
## top of them.
static func door_x(def: Dictionary, side: String) -> int:
	if side == "left":
		return 2
	return int(def["width"]) - 3


static func world_width(def: Dictionary) -> int:
	return int(def["width"]) * TILE
