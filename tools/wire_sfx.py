"""Wire the new SFX set and the crouch sweep into gameplay."""
import io

P = r"E:\development\zombie-bloom"
E = []


def edit(rel, old, new):
    E.append((rel, old, new))


# ---------------------------------------------------------------- sfx table
edit("scripts/autoload/sfx.gd",
     '''const STREAMS := {
	"jump": "res://assets/audio/Jump.wav",
	"swing": "res://assets/audio/Hit3.wav",
	"hit": "res://assets/audio/Hit1.wav",
	"hurt": "res://assets/audio/Explosion2.wav",
	"kill": "res://assets/audio/Kill.wav",
	"groan": "res://assets/audio/zombie_groan.wav",
	"zombie_die": "res://assets/audio/zombie_die.wav",
	"game_over": "res://assets/audio/GameOver.wav",
}''',
     '''const STREAMS := {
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
	"z_hit": "res://assets/sfx/z_hit.wav",
	"z_die": "res://assets/sfx/z_die.wav",
	"groan": "res://assets/audio/zombie_groan.wav",
}''')

# ---------------------------------------------------------------- player
edit("scripts/actors/player.gd",
     '''const CROUCH_ATTACK := {"time": 0.24, "from": 0.05, "to": 0.14, "dmg": 3, "lunge": 56.0,
	"arc": 0.30, "arc_y": -22.0, "arc_rot": 0.0, "anim": "crouch", "hit_y": -20.0}''',
     '''const CROUCH_ATTACK := {"time": 0.30, "from": 0.06, "to": 0.17, "dmg": 3, "lunge": 95.0,
	"arc": 0.34, "arc_y": -18.0, "arc_rot": 0.0, "anim": "sweep", "hit_y": -16.0}''')

edit("scripts/actors/player.gd",
     '''	body_shape.position.y = -target * 0.5
	if on and is_on_floor():
		_squash = maxf(_squash, 0.5)''',
     '''	body_shape.position.y = -target * 0.5''')

edit("scripts/actors/player.gd",
     '''	air_jumps -= 1
	state = State.JUMP
	Sfx.play_varied("jump", 0.22)''',
     '''	air_jumps -= 1
	state = State.JUMP
	Sfx.play_varied("jump2", 0.08)''')

edit("scripts/actors/player.gd",
     '''			_squash = 1.0
			air_jumps = AIR_JUMPS
			dust.restart()''',
     '''			_squash = 1.0
			air_jumps = AIR_JUMPS
			Sfx.play_varied("land", 0.12, -3.0)
			dust.restart()''')

edit("scripts/actors/player.gd",
     '''	sprite.play(String(_cfg["anim"]))
	_spawn_slash(_cfg)
	Sfx.play_varied("swing", 0.15)''',
     '''	sprite.play(String(_cfg["anim"]))
	_spawn_slash(_cfg)
	if step < 0:
		Sfx.play_varied("sweep", 0.12)
	elif step == 2:
		Sfx.play_varied("swing_heavy", 0.08)
	else:
		Sfx.play_varied("swing", 0.15)''')

edit("scripts/actors/player.gd",
     '''	target.take_damage(int(_cfg.get("dmg", 2)), global_position.x)
	struck.emit(target)
	Sfx.play_varied("hit", 0.15)''',
     '''	target.take_damage(int(_cfg.get("dmg", 2)), global_position.x)
	struck.emit(target)
	if _cfg == CROUCH_ATTACK:
		Sfx.play_varied("sweep", 0.10, 2.0)
	elif _combo == 2:
		Sfx.play_varied("kick", 0.10)
	else:
		Sfx.play_varied("hit", 0.15)''')

edit("scripts/actors/player.gd",
     '''	Sfx.play("game_over", 1.0, -4.0)''',
     '''	Sfx.play("die", 1.0, -2.0)''')

# ---------------------------------------------------------------- zombie
edit("scripts/actors/zombie.gd",
     '''	state = State.DEAD
	Game.add_kill()
	Sfx.play_varied("zombie_die", 0.1)''',
     '''	state = State.DEAD
	Game.add_kill()
	Sfx.play_varied("z_die", 0.1)''')

edit("scripts/actors/zombie.gd",
     '''	hp -= amount
	_hurt_flash = 0.10''',
     '''	hp -= amount
	_hurt_flash = 0.10
	Sfx.play_varied("z_hit", 0.18)''')

# ---------------------------------------------------------------- level
edit("scripts/world/level.gd",
     '''func _on_exit_body(body: Node2D) -> void:
	if body == player:
		Game.clear()''',
     '''func _on_exit_body(body: Node2D) -> void:
	if body == player:
		Sfx.play("clear", 1.0, -2.0)
		Game.clear()''')

# ---------------------------------------------------------------- sprite sheet
edit("scripts/util/sprite_sheet.gd",
     '''	_add(sf, "crouch", _seq(HERO_DIR + "/hero_crouch", 2, idle), 6.0, false)''',
     '''	_add(sf, "crouch", _seq(HERO_DIR + "/hero_crouch", 2, idle), 6.0, false)
	_add(sf, "sweep", _seq(HERO_DIR + "/hero_sweep", 2, idle), 12.0, false)''')


def main() -> int:
    bad = 0
    for rel, old, new in E:
        path = P + "\\" + rel.replace("/", "\\")
        with io.open(path, encoding="utf-8") as f:
            text = f.read()
        n = text.count(old)
        if n != 1:
            print(f"SKIP {rel}: {n} matches")
            bad += 1
            continue
        with io.open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text.replace(old, new))
    print(f"applied {len(E) - bad}/{len(E)}")
    return 1 if bad else 0


raise SystemExit(main())
