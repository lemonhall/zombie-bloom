extends CharacterBody2D
class_name Zombie
## Shambler / runner / brute. Patrols, notices the girl, winds up, bites.
## Takes damage from the player's slash, dies with blood and a kill count.

enum State { IDLE, PATROL, CHASE, WINDUP, BITE, RECOVER, HURT, DEAD }

const GRAVITY := 2600.0
const MAX_FALL := 900.0
const SIGHT_RANGE := 250.0
const SIGHT_HEIGHT := 80.0
const BITE_RANGE := 44.0
const BITE_HEIGHT := 40.0
const WINDUP_TIME := 0.34
const BITE_TIME := 0.12
const RECOVER_TIME := 0.72

const KIND := {
	"walker": {"hp": 3, "speed": 54.0, "patrol": 30.0, "damage": 1},
	"runner": {"hp": 2, "speed": 104.0, "patrol": 24.0, "damage": 1},
	"brute": {"hp": 8, "speed": 38.0, "patrol": 20.0, "damage": 1},
}

const PICKUP_SCENE := preload("res://scenes/pickups/pickup.tscn")

@export var kind: String = "walker"
@export var tier: int = 0

var state: State = State.PATROL
var hp: int = 3
var speed := 26.0
var patrol_speed := 16.0
var damage := 1

var _dir := 1
var _state_t := 0.0
var _patrol_min := 0.0
var _patrol_max := 0.0
var _player: Node2D = null
var _hurt_flash := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var body_shape: CollisionShape2D = $Body
@onready var blood: CPUParticles2D = $Blood
@onready var shadow: Sprite2D = $Shadow


func _ready() -> void:
	add_to_group("zombies")
	var cfg: Dictionary = KIND.get(kind, KIND["walker"])
	hp = int(cfg["hp"]) + tier * 2
	speed = float(cfg["speed"])
	patrol_speed = float(cfg["patrol"])
	damage = int(cfg["damage"])
	sprite.sprite_frames = SpriteSheet.zombie_frames(kind)
	sprite.play("idle")
	var h := 100.0
	if sprite.sprite_frames.get_animation_names().has("idle") \
			and sprite.sprite_frames.get_frame_count("idle") > 0:
		h = sprite.sprite_frames.get_frame_texture("idle", 0).get_height()
	var s: float = {"walker": 0.86, "runner": 0.80, "brute": 1.02}.get(kind, 0.86)
	sprite.scale = Vector2(s, s)
	sprite.position = Vector2(0, -h * s * 0.5)
	$Bite.position.y = -h * s * 0.45
	_patrol_min = global_position.x - 52.0
	_patrol_max = global_position.x + 52.0
	_dir = 1 if randf() > 0.5 else -1


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_apply_gravity(delta)
		move_and_slide()
		return

	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	sprite.modulate = Color(1.0 + _hurt_flash * 3.0, 1.0 + _hurt_flash * 2.0, 1.0 + _hurt_flash * 2.0, 1.0)

	_apply_gravity(delta)
	_player = _find_player()

	match state:
		State.PATROL:
			_tick_patrol(delta)
		State.CHASE:
			_tick_chase(delta)
		State.WINDUP:
			_tick_windup(delta)
		State.BITE:
			_tick_bite(delta)
		State.RECOVER:
			_state_t -= delta
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			if _state_t <= 0.0:
				state = State.CHASE
		State.HURT:
			_state_t -= delta
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			if _state_t <= 0.0:
				state = State.CHASE

	move_and_slide()
	if is_on_floor():
		_check_ledge()
	_animate()
	shadow.modulate.a = 0.5 if is_on_floor() else 0.2


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)


func _find_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	var p: Node2D = players[0]
	if absf(p.global_position.y - global_position.y) > 64.0:
		return null
	return p


func _sees_player() -> bool:
	if _player == null:
		return false
	var dx := _player.global_position.x - global_position.x
	var dy := _player.global_position.y - global_position.y
	return absf(dx) < SIGHT_RANGE and absf(dy) < SIGHT_HEIGHT


func _tick_patrol(delta: float) -> void:
	if _sees_player():
		state = State.CHASE
		if randf() > 0.6:
			Sfx.play_varied("groan", 0.10)
		return
	velocity.x = _dir * patrol_speed
	if global_position.x < _patrol_min:
		_dir = 1
	elif global_position.x > _patrol_max:
		_dir = -1
	if is_on_wall():
		_dir *= -1


func _tick_chase(delta: float) -> void:
	if _player == null or not _sees_player():
		if _player == null:
			state = State.PATROL
			return
	var dx := _player.global_position.x - global_position.x
	if absf(dx) < BITE_RANGE and absf(_player.global_position.y - global_position.y) < BITE_HEIGHT:
		state = State.WINDUP
		_state_t = WINDUP_TIME
		velocity.x = 0.0
		sprite.play("attack")
		return
	_dir = 1 if dx > 0.0 else -1
	velocity.x = _dir * speed


func _tick_windup(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	_state_t -= delta
	if _state_t <= 0.0:
		state = State.BITE
		_state_t = BITE_TIME
		_do_bite()


func _tick_bite(delta: float) -> void:
	velocity.x = 0.0
	_state_t -= delta
	if _state_t <= 0.0:
		state = State.RECOVER
		_state_t = RECOVER_TIME


func _do_bite() -> void:
	if _player == null:
		return
	var dx := _player.global_position.x - global_position.x
	var dy := _player.global_position.y - global_position.y
	if absf(dx) < BITE_RANGE + 6.0 and absf(dy) < BITE_HEIGHT + 4.0:
		if _player.has_method("take_damage"):
			_player.take_damage(damage, global_position.x)


func _check_ledge() -> void:
	# Do not walk off a ledge while patrolling; chasers may fall.
	if state != State.PATROL:
		return
	var probe := Vector2(_dir * 22.0, 16.0)
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, -6), global_position + probe, 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		_dir *= -1
		velocity.x = _dir * patrol_speed


func take_damage(amount: int, from_x: float) -> void:
	if state == State.DEAD:
		return
	hp -= amount
	_hurt_flash = 0.10
	Sfx.play_varied("z_hit", 0.18)
	blood.restart()
	blood.emitting = true
	var push := 1.0 if global_position.x > from_x else -1.0
	velocity.x = push * 260.0
	if state != State.DEAD:
		velocity.y = -140.0
	state = State.HURT
	_state_t = 0.16
	sprite.play("hurt")
	if hp <= 0:
		_die()


func _die() -> void:
	state = State.DEAD
	Game.add_kill()
	Game.add_exp(_exp_value())
	Sfx.play_varied("z_die", 0.1)
	blood.restart()
	blood.emitting = true
	sprite.play("dead")
	sprite.flip_v = true
	body_shape.set_deferred("disabled", true)
	collision_layer = 0
	collision_mask = 0
	shadow.visible = false
	_drop_loot()
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 0.0, 0.7).set_delay(0.25)
	t.tween_callback(queue_free)


## EXP scales with the room tier, so deeper rooms are worth farming.
func _exp_value() -> int:
	var base: int = int({"walker": 12, "runner": 16, "brute": 40}.get(kind, 12))
	return int(base) + tier * 6


func _drop_loot() -> void:
	var roll := randf()
	var drop := ""
	if roll < 0.25:
		drop = "heart"
	elif roll < 0.33:
		drop = "potion"
	if drop == "":
		return
	var p: Node2D = PICKUP_SCENE.instantiate()
	p.kind = drop
	p.global_position = global_position + Vector2(0, -34)
	get_parent().add_child(p)


func _animate() -> void:
	match state:
		State.DEAD:
			return
		State.HURT:
			pass
		State.WINDUP, State.BITE:
			if sprite.animation != "attack":
				sprite.play("attack")
		_:
			var moving := absf(velocity.x) > 4.0
			if moving:
				if sprite.animation != "walk":
					sprite.play("walk")
			elif sprite.animation != "idle":
				sprite.play("idle")
	if state != State.WINDUP and state != State.BITE and state != State.HURT:
		sprite.flip_h = _dir < 0
