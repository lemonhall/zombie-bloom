extends Node
## Tiny pooled SFX player. Non-positional, pitched for variety.

const STREAMS := {
	"jump": "res://assets/audio/Jump.wav",
	"swing": "res://assets/audio/Hit3.wav",
	"hit": "res://assets/audio/Hit1.wav",
	"hurt": "res://assets/audio/Explosion2.wav",
	"kill": "res://assets/audio/Kill.wav",
	"groan": "res://assets/audio/zombie_groan.wav",
	"zombie_die": "res://assets/audio/zombie_die.wav",
	"game_over": "res://assets/audio/GameOver.wav",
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


func play_varied(sound: String, spread: float = 0.12) -> void:
	play(sound, 1.0 + randf_range(-spread, spread))
