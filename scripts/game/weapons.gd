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
	},
	"knife": {
		"label": "KNIFE",
		"dmg": 0.60,
		"speed": 0.72,
		"reach": 0.82,
	},
	"sword": {
		"label": "SWORD",
		"dmg": 1.70,
		"speed": 1.28,
		"reach": 1.22,
	},
}

const ORDER := ["bat", "knife", "sword"]


static func get_weapon(id: String) -> Dictionary:
	return DATA.get(id, DATA["bat"])


static func label(id: String) -> String:
	return String(get_weapon(id)["label"])
