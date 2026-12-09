extends Area2D
class_name Pickup
## Dropped item. Touching it applies the effect; hearts are sub-weapon ammo,
## potions heal, weapons swap the main weapon, the dagger unlocks the sub.

@export var kind: String = "heart"

const TEX := {
	"heart": preload("res://assets/hd/items/pickup_heart.png"),
	"potion": preload("res://assets/hd/items/pickup_potion.png"),
	"dagger": preload("res://assets/hd/items/pickup_dagger.png"),
	"bat": preload("res://assets/hd/items/pickup_bat.png"),
	"knife": preload("res://assets/hd/items/pickup_knife.png"),
	"sword": preload("res://assets/hd/items/pickup_sword.png"),
	"whip": preload("res://assets/hd/items/pickup_whip.png"),
}

var _t := 0.0
var _taken := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("pickups")
	sprite.texture = TEX.get(kind, TEX["heart"])
	body_entered.connect(_on_body)
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	sprite.position.y = sin(_t * 3.2) * 2.0


func _on_body(body: Node2D) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	_apply()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(queue_free)


func _apply() -> void:
	match kind:
		"heart":
			Game.add_hearts(1)
			Sfx.play_varied("pickup", 0.06)
		"potion":
			if Game.heal(1):
				var hud := get_tree().get_first_node_in_group("hud")
				if hud and hud.has_method("popup_heal"):
					hud.popup_heal()
				Sfx.play_varied("pickup", 0.04)
			else:
				Game.add_hearts(3)
				Sfx.play_varied("pickup", 0.06)
		"dagger":
			Game.set_sub("dagger")
			Game.add_hearts(5)
			Sfx.play_varied("pickup", 0.02)
		"weapon":
			# a weapon candle hands over the next weapon she does not own yet
			var next_w := Game.next_weapon()
			if next_w != "":
				Game.add_weapon(next_w)
				Sfx.play_varied("clear", 1.05, -3.0)
			else:
				Game.add_hearts(4)
				Sfx.play_varied("pickup", 0.06)
		_:
			if Weapons.DATA.has(kind):
				Game.add_weapon(kind)
				Sfx.play_varied("pickup", 0.0)
