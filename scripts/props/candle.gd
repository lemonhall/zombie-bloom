extends Area2D
class_name Candle
## Castlevania candle: one slash breaks it and it drops something. Sits on the
## enemy physics layer so the player's attack query finds it.

@export var drop: String = "heart"

const PICKUP_SCENE := preload("res://scenes/pickups/pickup.tscn")
const TEX_A := preload("res://assets/hd/items/candle_0.png")
const TEX_B := preload("res://assets/hd/items/candle_1.png")

var _broken := false
var _flip := 0.0
var _t := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("candles")
	collision_layer = 4
	collision_mask = 0
	_t = randf() * 0.4


func _process(delta: float) -> void:
	if _broken:
		return
	_t += delta
	if _t >= 0.12:
		_t = 0.0
		_flip = 1.0 - _flip
		sprite.texture = TEX_A if _flip < 0.5 else TEX_B


func take_damage(_amount: int, _from_x: float) -> void:
	if _broken:
		return
	_broken = true
	collision_layer = 0
	sprite.visible = false
	Sfx.play_varied("hit", 0.25, -2.0)
	var p: Node2D = PICKUP_SCENE.instantiate()
	if drop == "weapon":
		p.kind = "weapon"
	p.kind = drop
	p.global_position = global_position + Vector2(0, -6)
	get_parent().add_child(p)
	# candle debris
	var dust := CPUParticles2D.new()
	dust.texture = load("res://assets/hd/fx/dust.png")
	dust.position = global_position + Vector2(0, -18)
	dust.amount = 8
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.lifetime = 0.4
	dust.direction = Vector2(0, -1)
	dust.spread = 60.0
	dust.initial_velocity_min = 40.0
	dust.initial_velocity_max = 110.0
	dust.gravity = Vector2(0, 520)
	dust.z_index = 3
	get_parent().add_child(dust)
	dust.emitting = true
	dust.finished.connect(dust.queue_free)
	queue_free()
