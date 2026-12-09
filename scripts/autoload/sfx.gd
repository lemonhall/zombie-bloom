extends Node
## Tiny pooled SFX player. Non-positional, pitched for variety.

const STREAMS := {
	"jump": "res://assets/sfx/jump.wav",
	"jump2": "res://assets/sfx/jump2.wav",
	"land": "res://assets/sfx/land.wav",
	"swing": "res://assets/sfx/swing.wav",
	"swing_heavy": "res://assets/sfx/swing_heavy.wav",
	"sweep": "res://assets/sfx/sweep.wav",
	"hit": "res://assets/sfx/hit.wav",
	"kick": "res://assets/sfx/kick.wav",
	"hurt": "res://assets/sfx/hurt.wav",
	"die": "res://assets/sfx/die.wav",
	"clear": "res://assets/sfx/clear.wav",
	"pickup": "res://assets/sfx/pickup.wav",
	"z_hit": "res://assets/sfx/z_hit.wav",
	"z_die": "res://assets/sfx/z_die.wav",
	"groan": "res://assets/audio/zombie_groan.wav",
}

const POOL := 10

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _cache: Dictionary = {}
var muted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	for key: String in STREAMS:
		_cache[key] = load(STREAMS[key])


func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if muted or not _cache.has(sound) or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _cache[sound]
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.volume_db = volume_db
	p.play()


func play_varied(sound: String, spread: float = 0.12, volume_db: float = 0.0) -> void:
	play(sound, 1.0 + randf_range(-spread, spread), volume_db)
