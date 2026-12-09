class_name SpriteSheet
extends RefCounted
## HD frame loading. The heroine is a smooth illustration, the zombies are
## generated silhouettes; both are assembled here so no .tscn carries frames.
##
## Naming:  assets/hd/hero/hero_<anim>[_NN].png
##          assets/hd/zombie/<kind>_NN.png   (NN = walk frames)

const HERO_DIR := "res://assets/hd/hero"
const ZOMBIE_DIR := "res://assets/hd/zombie"
const ZOMBIE_WALK_FRAMES := 6


static func hero_frames(weapon: String = "bat") -> SpriteFrames:
	var idle: Texture2D = _tex(HERO_DIR + "/hero_bare_idle.png")
	var attack_frames: Array = _seq(HERO_DIR + "/hero_attack", 4, idle)
	match weapon:
		"sword":
			idle = _tex(HERO_DIR + "/hero_sword_idle.png")
			attack_frames = _seq(HERO_DIR + "/hero_sword_attack", 2, idle)
		"knife":
			idle = _tex(HERO_DIR + "/hero_knife_idle.png")
			attack_frames = _seq(HERO_DIR + "/hero_knife_attack", 2, idle)
		"whip":
			idle = _tex(HERO_DIR + "/hero_whip_idle.png")
			attack_frames = _seq(HERO_DIR + "/hero_whip_attack", 2, idle)
	var sf := SpriteFrames.new()
	_clear(sf)
	# Non-attack states use the bare-handed poses; the held weapon is drawn as a
	# separate sprite, so every weapon looks right in every pose.
	_add(sf, "idle", _seq(HERO_DIR + "/hero_bare_idle", 2, idle), 4.0, true)
	_add(sf, "walk", _seq(HERO_DIR + "/bare_run", 2, idle), 11.0, true)
	_add(sf, "jump", _seq(HERO_DIR + "/bare_jump", 2, idle), 8.0, false)
	_add(sf, "fall", _seq(HERO_DIR + "/bare_fall", 2, idle), 8.0, false)
	_add(sf, "attack", attack_frames, 16.0, false)
	_add(sf, "kick", _seq(HERO_DIR + "/bare_kick", 2, idle), 12.0, false)
	_add(sf, "crouch", _seq(HERO_DIR + "/bare_crouch", 2, idle), 6.0, false)
	_add(sf, "sweep", _seq(HERO_DIR + "/bare_sweep", 2, idle), 12.0, false)
	_add(sf, "throw", _seq(HERO_DIR + "/hero_throw", 2, idle), 10.0, false)
	_add(sf, "hurt", _seq(HERO_DIR + "/bare_hurt", 2, idle), 6.0, false)
	_add(sf, "dead", _seq(HERO_DIR + "/bare_hurt", 2, idle), 4.0, false)
	return sf


static func zombie_frames(kind: String) -> SpriteFrames:
	var walk := _seq("%s/%s" % [ZOMBIE_DIR, kind], ZOMBIE_WALK_FRAMES, null)
	var sf := SpriteFrames.new()
	_clear(sf)
	if walk.is_empty():
		push_warning("no frames for zombie kind '%s'" % kind)
		return sf
	_add(sf, "idle", [walk[0], walk[1]], 2.0, true)
	_add(sf, "walk", walk, 8.0, true)
	_add(sf, "attack", [walk[2], walk[3], walk[4]], 10.0, true)
	_add(sf, "hurt", [walk[0]], 4.0, false)
	_add(sf, "dead", [walk[5]], 4.0, false)
	return sf


static func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	push_warning("missing texture: " + path)
	return null


## Loads <base>_00..NN (or a single <base>.png when count == 1); falls back.
static func _seq(base: String, count: int, fallback: Texture2D) -> Array:
	var out: Array = []
	for i in range(count):
		var p := "%s_%02d.png" % [base, i]
		if ResourceLoader.exists(p):
			out.append(load(p))
	if out.is_empty() and fallback != null:
		out.append(fallback)
	return out


static func _clear(sf: SpriteFrames) -> void:
	if sf.has_animation("default"):
		sf.remove_animation("default")


static func _add(sf: SpriteFrames, name: String, frames: Array, fps: float, loop: bool) -> void:
	if frames.is_empty():
		return
	sf.add_animation(name)
	sf.set_animation_speed(name, fps)
	sf.set_animation_loop(name, loop)
	for f: Texture2D in frames:
		if f != null:
			sf.add_frame(name, f)
	# a texture-less animation breaks playback, so mirror the first one
	if sf.get_frame_count(name) == 0:
		sf.remove_animation(name)


const SKELETON_DIR := "res://assets/hd/skeleton"


## Bone thrower frames: idle, throw, hurt, dead.
static func skeleton_frames() -> SpriteFrames:
	var f := _seq(SKELETON_DIR + "/bone", 6, null)
	var sf := SpriteFrames.new()
	_clear(sf)
	if f.is_empty():
		push_warning("no skeleton frames")
		return sf
	_add(sf, "idle", [f[0], f[1]], 2.0, true)
	_add(sf, "throw", [f[2], f[3]], 9.0, false)
	_add(sf, "hurt", [f[4]], 6.0, false)
	_add(sf, "dead", [f[5]], 4.0, false)
	return sf
