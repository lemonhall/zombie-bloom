class_name Weapons
extends RefCounted
## Main-weapon table. The three-hit combo shape lives in Player.COMBO; a
## weapon only scales damage, speed and reach, so every weapon keeps the same
## move set (Castlevania-style: one swing, many weapons).

const DATA := {
	"bat": {
		"label": "BAT",
		"dmg": 1.00,     # multiplier on the combo's damage
		"speed": 1.00,   # multiplier on wind-up / active window
		"reach": 1.00,   # multiplier on the arc
		"hit_len": 38.0, "hit_h": 44.0, "hit_off": 28.0, "hit_y_off": 0.0,
	},
	"knife": {
		"label": "KNIFE",
		"dmg": 0.60,
		"speed": 0.72,
		"reach": 0.82,
		"hit_len": 30.0, "hit_h": 40.0, "hit_off": 22.0, "hit_y_off": 0.0,
	},
	"sword": {
		"label": "SWORD",
		"dmg": 1.70,
		"speed": 1.28,
		"reach": 1.22,
		"hit_len": 48.0, "hit_h": 46.0, "hit_off": 34.0, "hit_y_off": 0.0,
	},
	"whip": {
		"label": "WHIP",
		"dmg": 1.15,
		"speed": 1.05,
		"reach": 1.00,
		"hit_len": 140.0, "hit_h": 40.0, "hit_off": 76.0, "hit_y_off": -22.0,
	},
}

const ORDER := ["bat", "knife", "sword", "whip"]


static func get_weapon(id: String) -> Dictionary:
	return DATA.get(id, DATA["bat"])


static func label(id: String) -> String:
	return String(get_weapon(id)["label"])
