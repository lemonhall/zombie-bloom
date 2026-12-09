"""One-shot migration from the 320x180 pixel build to the 640x360 HD build."""
import io
import sys

P = r"E:\development\zombie-bloom"

EDITS = [
    # ---------------------------------------------------------- player
    ("scripts/actors/player.gd", "const WALK_SPEED := 92.0", "const WALK_SPEED := 190.0"),
    ("scripts/actors/player.gd", "const GROUND_ACCEL := 900.0", "const GROUND_ACCEL := 1900.0"),
    ("scripts/actors/player.gd", "const GROUND_FRICTION := 1300.0", "const GROUND_FRICTION := 2600.0"),
    ("scripts/actors/player.gd", "const AIR_ACCEL := 620.0", "const AIR_ACCEL := 1300.0"),
    ("scripts/actors/player.gd", "const GRAVITY_UP := 980.0", "const GRAVITY_UP := 2150.0"),
    ("scripts/actors/player.gd", "const GRAVITY_DOWN := 1280.0", "const GRAVITY_DOWN := 2750.0"),
    ("scripts/actors/player.gd", "const MAX_FALL := 400.0", "const MAX_FALL := 860.0"),
    ("scripts/actors/player.gd", "const JUMP_VELOCITY := -352.0", "const JUMP_VELOCITY := -730.0"),
    ("scripts/actors/player.gd", "const ATTACK_LUNGE := 46.0", "const ATTACK_LUNGE := 96.0"),
    ("scripts/actors/player.gd", "const KNOCKBACK := Vector2(170.0, -150.0)", "const KNOCKBACK := Vector2(330.0, -310.0)"),
    ("scripts/actors/player.gd", "hitbox.position = Vector2(facing * 13.0, -13.0)", "hitbox.position = Vector2(facing * 28.0, -40.0)"),
    ("scripts/actors/player.gd", "hitbox.position.x = facing * 13.0", "hitbox.position.x = facing * 28.0"),
    # ---------------------------------------------------------- zombie
    ("scripts/actors/zombie.gd", "const GRAVITY := 1250.0", "const GRAVITY := 2600.0"),
    ("scripts/actors/zombie.gd", "const MAX_FALL := 420.0", "const MAX_FALL := 900.0"),
    ("scripts/actors/zombie.gd", "const SIGHT_RANGE := 118.0", "const SIGHT_RANGE := 250.0"),
    ("scripts/actors/zombie.gd", "const SIGHT_HEIGHT := 34.0", "const SIGHT_HEIGHT := 80.0"),
    ("scripts/actors/zombie.gd", "const BITE_RANGE := 20.0", "const BITE_RANGE := 44.0"),
    ("scripts/actors/zombie.gd", "const BITE_HEIGHT := 18.0", "const BITE_HEIGHT := 40.0"),
    ("scripts/actors/zombie.gd",
     '"walker": {"hp": 3, "speed": 26.0, "patrol": 16.0, "damage": 1}',
     '"walker": {"hp": 3, "speed": 54.0, "patrol": 30.0, "damage": 1}'),
    ("scripts/actors/zombie.gd",
     '"runner": {"hp": 2, "speed": 50.0, "patrol": 12.0, "damage": 1}',
     '"runner": {"hp": 2, "speed": 104.0, "patrol": 24.0, "damage": 1}'),
    ("scripts/actors/zombie.gd",
     '"brute": {"hp": 8, "speed": 18.0, "patrol": 10.0, "damage": 1}',
     '"brute": {"hp": 8, "speed": 38.0, "patrol": 20.0, "damage": 1}'),
    ("scripts/actors/zombie.gd", "velocity.x = push * 130.0", "velocity.x = push * 260.0"),
    ("scripts/actors/zombie.gd", "velocity.y = -70.0", "velocity.y = -140.0"),
    # ---------------------------------------------------------- hud
    ("scripts/ui/hud.gd", 'load("res://assets/ui/heart_full.png")', 'load("res://assets/hd/ui/heart_full.png")'),
    ("scripts/ui/hud.gd", 'load("res://assets/ui/heart_empty.png")', 'load("res://assets/hd/ui/heart_empty.png")'),
    # ---------------------------------------------------------- level
    ("scripts/world/level.gd", "const TILE := 16", "const TILE := 32"),
    ("scripts/world/level.gd", 'load("res://assets/tiles/terrain.png")', 'load("res://assets/hd/tiles/terrain_hd.png")'),
    ("scripts/world/level.gd",
     '\tvar full := PackedVector2Array([\n\t\tVector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])',
     '\tvar full := PackedVector2Array([\n\t\tVector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])'),
    ("scripts/world/level.gd",
     '\tvar slab := PackedVector2Array([\n\t\tVector2(-8, -8), Vector2(8, -8), Vector2(8, -3), Vector2(-8, -3)])',
     '\tvar slab := PackedVector2Array([\n\t\tVector2(-16, -16), Vector2(16, -16), Vector2(16, -6), Vector2(-16, -6)])'),
    ("scripts/world/level.gd", 'load("res://assets/bg/stars.png")', 'load("res://assets/hd/bg/stars.png")'),
    ("scripts/world/level.gd", 'load("res://assets/bg/far.png")', 'load("res://assets/hd/bg/far.png")'),
    ("scripts/world/level.gd", 'load("res://assets/bg/mid.png")', 'load("res://assets/hd/bg/mid.png")'),
    ("scripts/world/level.gd", "sky_rect.size = Vector2(320, 180)", "sky_rect.size = Vector2(640, 360)"),
    ("scripts/world/level.gd", "stars_rect.size = Vector2(320, 180)", "stars_rect.size = Vector2(640, 360)"),
    ("scripts/world/level.gd", "gt.width = 320", "gt.width = 640"),
    ("scripts/world/level.gd", "gt.height = 180", "gt.height = 360"),
    ("scripts/world/level.gd", "far_sprite.position = Vector2(0, 34)", "far_sprite.position = Vector2(0, 60)"),
    ("scripts/world/level.gd", "mid_sprite.position = Vector2(0, 72)", "mid_sprite.position = Vector2(0, 150)"),
    ("scripts/world/level.gd", "z.global_position = Vector2(int(s[\"x\"]) * TILE + 8, GROUND_ROW * TILE)", "z.global_position = Vector2(int(s[\"x\"]) * TILE + TILE * 0.5, GROUND_ROW * TILE)"),
    ("scripts/world/level.gd", "exit_area.position = Vector2(134 * TILE + 8, GROUND_ROW * TILE - 24)", "exit_area.position = Vector2(134 * TILE + 16, GROUND_ROW * TILE - 44)"),
    ("scripts/world/level.gd", "rect.size = Vector2(18, 44)", "rect.size = Vector2(36, 88)"),
    ("scripts/world/level.gd", "glow.size = Vector2(16, 44)", "glow.size = Vector2(32, 88)"),
    ("scripts/world/level.gd", "glow.position = Vector2(-8, -22)", "glow.position = Vector2(-16, -44)"),
]


def main() -> int:
    failed = 0
    for rel, old, new in EDITS:
        path = f"{P}\\{rel.replace('/', chr(92))}"
        with io.open(path, encoding="utf-8") as f:
            text = f.read()
        n = text.count(old)
        if n != 1:
            print(f"SKIP  {rel}: {n} matches for {old[:60]!r}")
            failed += 1
            continue
        text = text.replace(old, new)
        with io.open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
    print(f"applied {len(EDITS) - failed}/{len(EDITS)}")
    return 1 if failed else 0


sys.exit(main())
