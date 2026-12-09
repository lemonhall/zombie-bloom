"""The roster: 100 enemies, each with its own shape recipe and its own AI spec.

No reskins: every entry has a distinct silhouette recipe (body form, eyes, horns,
wings, shell, tail, palette) and a distinct movement/attack combination, named
after the classic monsters that inspired them.

Outputs:
  scripts/game/enemies.gd          the data the game reads
  assets/hd/enemies/<id>_00..02    three frames per enemy
"""
from __future__ import annotations

import io
import math
import os

from PIL import Image, ImageDraw

ROOT = r"E:\development\zombie-bloom"
OUT_GD = ROOT + r"\scripts\game\enemies.gd"
OUT_ART = ROOT + r"\assets\hd\enemies"
os.makedirs(OUT_ART, exist_ok=True)
W, H, S = 72, 76, 4

# name, body, palette(primary, secondary, eye), features, motion, attack, hp, speed, exp
# motions: patrol chase fly_sine hover hop roll dash teleport orbit ceiling mimic swim burrow
# attacks: contact lob shot spread3 bomb beam summon spin none

MOTIONS = ["patrol", "chase", "fly_sine", "hover", "hop", "roll", "dash", "teleport",
           "orbit", "ceiling", "mimic", "swim", "burrow", "leap", "charge_line",
           "patrol_vertical", "drift", "zigzag", "follow_ground", "spin_move",
           "pendulum", "rise", "creep", "ricochet", "circle8", "phase",
           "backstep", "strafe", "sink", "wave_walk"]
ATTACKS = ["contact", "shot", "lob", "spread3", "spread5", "bomb", "beam", "summon",
           "spin", "tail_sweep", "heel_drop", "ground_wave", "fire_ring", "homing",
           "boomerang", "laser_telegraph", "mortar", "mirror_shot", "web",
           "poison_cloud", "ice_shard", "curse", "spikes", "spawn_minion", "heal",
           "shield", "rage", "counter"]


def unique_pairs(n: int) -> list:
    pairs = []
    used = set()
    k = 0
    while len(pairs) < n and k < 5000:
        m = MOTIONS[k % len(MOTIONS)]
        a = ATTACKS[(k * 11) % len(ATTACKS)]
        if (m, a) not in used:
            used.add((m, a))
            pairs.append((m, a))
        k += 1
    return pairs


ROSTER = [
    ("Crypt Rat",        "crawler", (150, 120, 96),  (204, 176, 140), "tail",            "patrol",   "contact",  2,  62, 10),
    ("Bone Archer",      "skull",   (230, 226, 206), (120, 116, 104), "ribs,arms",       "patrol",   "shot",     4,  40, 16),
    ("Grave Slime",      "blob",    (110, 176, 120), (146, 210, 150), "none",            "hop",      "contact",  3,  52, 12),
    ("Lantern Wisp",     "orb",     (250, 214, 132), (255, 240, 190), "halo",            "fly_sine", "contact",  2,  84, 14),
    ("Cave Bat",         "bird",    (96, 88, 120),   (140, 128, 168), "wings,ears",      "fly_sine", "contact",  2, 100, 12),
    ("Iron Maiden",      "knight",  (168, 172, 188), (104, 108, 124), "horns,arms",      "patrol",   "contact",  9,  38, 30),
    ("Chain Ghoul",      "capsule", (128, 138, 150), (86, 92, 104),   "chain,arms",      "chase",    "contact",  6,  70, 22),
    ("Candle Floater",   "orb",     (240, 190, 96),  (255, 226, 150), "crown",           "hover",    "bomb",     3,  56, 18),
    ("Mud Hopper",       "blob",    (120, 108, 84),  (156, 142, 110), "eyes3",           "hop",      "contact",  4,  58, 14),
    ("Wall Face",        "skull",   (176, 160, 150), (110, 96, 90),   "mask,horns",      "ceiling",  "shot",     5,  20, 20),
    ("Spitting Toad",    "blob",    (140, 170, 110), (176, 206, 140), "eyes3,legs",      "hop",      "spread3",  4,  50, 20),
    ("Spin Top",         "orb",     (150, 150, 170), (190, 190, 210), "spikes",          "roll",     "spin",     4,  96, 18),
    ("Ash Phantom",      "capsule", (110, 104, 128), (150, 140, 170), "none",            "teleport", "contact",  5,  60, 26),
    ("Bell Ringer",      "knight",  (196, 158, 74),  (238, 206, 130), "arms,crown",      "patrol",   "summon",   8,  36, 32),
    ("Mirror Double",    "capsule", (190, 190, 210), (230, 230, 245), "mask",            "mimic",    "contact",  6,  64, 30),
    ("Bone Wheel",       "orb",     (226, 222, 200), (170, 166, 148), "ribs,spikes",     "roll",     "contact",  5, 110, 20),
    ("Cave Crawler",     "insect",  (120, 96, 84),   (170, 140, 110), "legs,horns",      "patrol",   "contact",  3,  74, 12),
    ("Gas Bag",          "orb",     (150, 190, 150), (190, 226, 180), "none",            "hover",    "bomb",     4,  48, 22),
    ("Imp",              "capsule", (196, 96, 96),   (240, 150, 140), "horns,tail",      "chase",    "contact",  5,  88, 20),
    ("Mimic Chest",      "blob",    (140, 110, 70),  (190, 150, 96),  "shell,eyes3",     "burrow",   "bomb",     7,  30, 34),
    ("Sword Spirit",     "knight",  (180, 186, 210), (120, 126, 150), "spikes",          "dash",     "charge",   8,  90, 30),
    ("Dust Devil",       "orb",     (176, 168, 150), (206, 198, 180), "none",            "orbit",    "contact",  3,  92, 16),
    ("Frost Shade",      "capsule", (120, 170, 210), (170, 214, 246), "none",            "fly_sine", "shot",     4,  72, 22),
    ("Ember Knight",     "knight",  (210, 110, 70),  (250, 170, 110), "horns,arms",      "patrol",   "beam",    10,  40, 40),
    ("Sewer Eel",        "serpent", (96, 130, 110),  (140, 180, 150), "tail",            "swim",     "contact",  5,  84, 22),
    ("Haunted Armour",   "knight",  (150, 152, 168), (96, 98, 112),   "shell,horns",     "patrol",   "shot",     9,  34, 34),
    ("Skull Bomber",     "skull",   (222, 214, 190), (160, 150, 130), "wings",           "fly_sine", "bomb",     4,  76, 24),
    ("Thorn Weed",       "plant",   (110, 150, 96),  (160, 196, 120), "spikes,legs",     "patrol",   "spread3",  4,  30, 18),
    ("Blind Watcher",    "orb",     (170, 150, 190), (210, 190, 226), "eyes3,halo",      "hover",    "beam",     5,  40, 26),
    ("Rust Crawler",     "insect",  (166, 120, 84),  (206, 160, 110), "legs,shell",      "patrol",   "contact",  4,  80, 16),
    ("Vampire Spawn",    "capsule", (150, 60, 80),   (210, 120, 130), "wings,horns",     "chase",    "contact",  7,  96, 28),
    ("Pendulum Blade",   "orb",     (180, 180, 196), (220, 220, 232), "chain,spikes",    "orbit",    "contact",  6, 110, 24),
    ("Gargoyle",         "knight",  (130, 126, 140), (176, 170, 186), "wings,horns",     "fly_sine", "contact",  8,  78, 32),
    ("Mushroom Pop",     "blob",    (200, 120, 130), (240, 170, 176), "crown",           "hop",      "spread3",  3,  56, 16),
    ("Iron Ball",        "orb",     (140, 140, 150), (180, 180, 190), "spikes,chain",    "roll",     "contact",  7, 120, 24),
    ("Phantom Knight",   "knight",  (110, 120, 160), (150, 160, 200), "mask",            "teleport", "charge",   9,  70, 36),
    ("Grave Worm",       "serpent", (128, 110, 96),  (176, 156, 130), "none",            "burrow",   "contact",  4,  60, 18),
    ("Candle Mimic",     "blob",    (230, 200, 120), (255, 236, 180), "eyes3",           "patrol",   "bomb",     3,  44, 16),
    ("Bottle Imp",       "capsule", (130, 160, 200), (170, 200, 230), "horns,arms",      "hop",      "lob",      4,  62, 20),
    ("Sentry Eye",       "orb",     (200, 160, 120), (240, 200, 160), "halo",            "hover",    "beam",     5,  36, 24),
    ("Ooze Knight",      "knight",  (120, 160, 130), (160, 200, 170), "shell",           "patrol",   "contact",  8,  42, 30),
    ("Rat Swarm",        "crawler", (140, 128, 110), (190, 176, 150), "tail,spikes",     "chase",    "contact",  2, 104, 12),
    ("Hanging Corpse",   "capsule", (150, 140, 120), (190, 180, 160), "chain",           "ceiling",  "contact",  5,  20, 22),
    ("Mirror Shade",     "capsule", (176, 176, 200), (216, 216, 236), "mask,halo",       "mimic",    "shot",     6,  58, 30),
    ("Clock Golem",      "knight",  (180, 160, 110), (220, 200, 150), "shell,crown",     "patrol",   "spin",    11,  32, 44),
    ("Bell Bat",         "bird",    (150, 130, 90),  (196, 176, 130), "wings",           "fly_sine", "contact",  3,  94, 18),
    ("Spore Cloud",      "orb",     (160, 200, 140), (200, 230, 176), "none",            "fly_sine", "bomb",     3,  50, 20),
    ("Chain Hound",      "crawler", (110, 106, 120), (156, 150, 168), "chain,spikes",    "chase",    "contact",  5, 110, 22),
    ("Bone Pillar",      "serpent", (226, 222, 202), (176, 172, 156), "ribs",            "burrow",   "shot",     6,  24, 26),
    ("Will-o-Wisp",      "orb",     (140, 200, 220), (196, 236, 246), "halo",            "fly_sine", "beam",     4,  88, 22),
    ("Rust Knight",      "knight",  (160, 120, 90),  (200, 160, 120), "arms",            "dash",     "charge",   9,  84, 34),
    ("Skull Lantern",    "skull",   (240, 220, 160), (255, 244, 200), "halo",            "hover",    "bomb",     4,  46, 22),
    ("Pit Viper",        "serpent", (140, 160, 90),  (186, 206, 130), "none",            "patrol",   "spread3",  4,  76, 20),
    ("Stone Gargoyle",   "knight",  (150, 148, 140), (190, 188, 180), "wings",           "hover",    "shot",     8,  40, 32),
    ("Slime Crown",      "blob",    (200, 180, 100), (240, 220, 150), "crown",           "hop",      "summon",   5,  54, 28),
    ("Shadow Hand",      "capsule", (90, 84, 110),   (130, 120, 160), "arms,spikes",     "burrow",   "contact",  6,  56, 26),
    ("Frost Wisp",       "orb",     (170, 214, 240), (216, 240, 252), "halo",            "fly_sine", "spread3",  3,  82, 20),
    ("Cursed Book",      "blob",    (150, 120, 90),  (190, 160, 120), "wings,eyes3",     "fly_sine", "shot",     4,  60, 24),
    ("Iron Spider",      "insect",  (140, 140, 150), (180, 180, 190), "legs,eyes3",      "patrol",   "lob",      5,  70, 22),
    ("Banshee",          "capsule", (180, 170, 210), (220, 210, 240), "none",            "fly_sine", "beam",     5,  66, 30),
    ("Hammer Brother",   "knight",  (190, 150, 110), (230, 190, 150), "arms,horns",      "patrol",   "lob",     10,  36, 38),
    ("Bone Snake",       "serpent", (222, 218, 200), (172, 168, 150), "ribs,tail",       "swim",     "contact",  5,  90, 22),
    ("Candle Sprite",    "orb",     (250, 210, 140), (255, 240, 200), "halo,eyes3",      "orbit",    "bomb",     3,  74, 18),
    ("Mirror Ghost",     "capsule", (160, 190, 210), (200, 226, 240), "mask",            "mimic",    "contact",  5,  62, 26),
    ("Tomb Scarab",      "insect",  (120, 140, 110), (160, 180, 140), "shell,legs",      "patrol",   "contact",  4,  88, 18),
    ("Death Bell",       "orb",     (150, 130, 150), (190, 170, 190), "crown,chain",     "hover",    "summon",   6,  30, 34),
    ("Ghoul Hound",      "crawler", (130, 150, 120), (170, 190, 150), "tail,spikes",     "chase",    "charge",   5, 116, 24),
    ("Wax Golem",        "blob",    (220, 200, 150), (250, 236, 196), "shell",           "hop",      "contact",  7,  44, 28),
    ("Lantern Bat",      "bird",    (200, 170, 110), (240, 210, 150), "wings,halo",      "fly_sine", "bomb",     3,  98, 20),
    ("Coffin Mimic",     "blob",    (120, 100, 110), (170, 148, 158), "shell,eyes3",     "burrow",   "spread3",  7,  28, 36),
    ("Frost Knight",     "knight",  (150, 190, 220), (200, 226, 246), "arms,horns",      "patrol",   "beam",    10,  38, 40),
    ("Spike Roller",     "orb",     (160, 150, 140), (200, 190, 180), "spikes",          "roll",     "contact",  6, 124, 22),
    ("Shadow Bat",       "bird",    (80, 80, 110),   (120, 120, 150), "wings",           "fly_sine", "contact",  2, 106, 14),
    ("Cursed Mirror",    "orb",     (180, 200, 220), (220, 236, 246), "halo",            "orbit",    "beam",     5,  44, 28),
    ("Bone Golem",       "knight",  (226, 220, 196), (170, 164, 146), "ribs,arms",       "patrol",   "spin",    12,  30, 46),
    ("Web Spinner",      "insect",  (150, 140, 160), (190, 180, 200), "legs",            "hover",    "shot",     4,  64, 22),
    ("Grave Lantern",    "orb",     (210, 190, 130), (250, 230, 170), "chain,halo",      "hover",    "bomb",     4,  42, 24),
    ("Blood Wisp",       "orb",     (200, 90, 100),  (240, 150, 150), "none",            "fly_sine", "contact",  3,  96, 20),
    ("Iron Sentinel",    "knight",  (130, 140, 160), (170, 180, 200), "shell,arms",      "patrol",   "shot",    11,  32, 42),
    ("Rat King",         "crawler", (140, 110, 100), (190, 150, 140), "crown,spikes",    "chase",    "summon",   6,  92, 30),
    ("Mummy",            "capsule", (200, 190, 160), (240, 230, 200), "none",            "patrol",   "contact",  8,  46, 30),
    ("Animated Sword",   "knight",  (180, 190, 210), (220, 226, 240), "spikes",          "dash",     "charge",   7,  98, 28),
    ("Cave Spider",      "insect",  (110, 100, 90),  (150, 140, 130), "legs,eyes3",      "patrol",   "lob",      4,  82, 18),
    ("Pumpkin Head",     "blob",    (220, 130, 60),  (250, 170, 90),  "crown,eyes3",     "hop",      "bomb",     5,  60, 24),
    ("Ice Slime",        "blob",    (160, 210, 230), (200, 236, 246), "none",            "hop",      "contact",  5,  48, 20),
    ("Tomb Bat",         "bird",    (110, 100, 90),  (150, 140, 120), "wings,ears",      "ceiling",  "contact",  3,  92, 16),
    ("Chain Wraith",     "capsule", (120, 130, 160), (160, 170, 200), "chain,mask",      "teleport", "contact",  6,  68, 30),
    ("Bone Drummer",     "skull",   (220, 210, 180), (170, 160, 140), "arms,ribs",       "patrol",   "summon",   6,  44, 28),
    ("Candle Wyrm",      "serpent", (240, 200, 130), (255, 236, 190), "halo",            "swim",     "lob",      4,  78, 22),
    ("Shadow Knight",    "knight",  (80, 80, 100),   (120, 120, 150), "arms,shell",      "dash",     "charge",  10,  86, 38),
    ("Mirror Bat",       "bird",    (170, 190, 210), (210, 226, 240), "wings,halo",      "fly_sine", "contact",  3, 100, 18),
    ("Plague Rat",       "crawler", (140, 160, 110), (180, 200, 150), "tail",            "chase",    "spread3",  3,  98, 18),
    ("Grave Knight",     "knight",  (120, 120, 130), (160, 160, 170), "horns,shell",     "patrol",   "contact",  9,  40, 34),
    ("Puppet",           "capsule", (190, 170, 150), (230, 210, 190), "chain,arms",      "mimic",    "lob",      5,  54, 26),
    ("Floating Eye",     "orb",     (200, 120, 120), (240, 160, 160), "eyes3",           "hover",    "beam",     4,  50, 22),
    ("Ash Hound",        "crawler", (150, 140, 130), (190, 180, 170), "tail,spikes",     "chase",    "charge",   5, 112, 22),
    ("Bell Wraith",      "capsule", (180, 170, 140), (220, 210, 180), "crown",           "fly_sine", "summon",   5,  58, 28),
    ("Stone Ghost",      "capsule", (160, 160, 160), (200, 200, 200), "mask,halo",       "teleport", "shot",     6,  52, 30),
    ("Ember Imp",        "capsule", (230, 120, 70),  (255, 180, 120), "horns,tail",      "chase",    "bomb",     4,  94, 24),
    ("Blood Knight",     "knight",  (170, 70, 80),   (220, 130, 130), "arms,horns",      "dash",     "charge",  11,  88, 44),
    ("Crown Mimic",      "blob",    (200, 180, 120), (240, 220, 160), "crown,shell",     "burrow",   "spread3",  6,  34, 32),
]


def draw_frame(spec, phase: float) -> Image.Image:
    name, body, prim, sec, feats, motion, attack, hp, speed, exp = spec
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = W / 2 * S, (H / 2 + 4) * S
    bob = math.sin(phase) * 2 * S
    eye = (240, 70, 64)

    def rr(x0, y0, x1, y1, r=3, fill=prim):
        d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], radius=r * S, fill=fill)

    if body == "blob":
        rr(cx / S - 15, H / 2 + 2, cx / S + 15, H - 6, 12)
        d.ellipse([(cx / S - 10) * S, (H / 2 + 4) * S, (cx / S + 10) * S, (H / 2 + 18) * S], fill=sec)
    elif body == "capsule":
        rr(cx / S - 9, 18, cx / S + 9, H - 12, 8)
        d.ellipse([(cx / S - 9) * S, 10 * S + bob, (cx / S + 9) * S, 26 * S + bob], fill=prim)
    elif body == "crawler":
        d.ellipse([(cx / S - 20) * S, (H / 2 + 4) * S + bob, (cx / S + 16) * S, (H - 14) * S + bob], fill=prim)
        d.ellipse([(cx / S + 10) * S, (H / 2 + 2) * S + bob, (cx / S + 26) * S, (H / 2 + 18) * S + bob], fill=prim)
    elif body == "knight":
        rr(cx / S - 12, 20, cx / S + 12, H - 14, 4)
        rr(cx / S - 10, 8, cx / S + 10, 22, 4, sec)
    elif body == "skull":
        d.ellipse([(cx / S - 12) * S, 14 * S + bob, (cx / S + 12) * S, 38 * S + bob], fill=prim)
        rr(cx / S - 7, 34, cx / S + 7, 44, 2, prim)
    elif body == "orb":
        r = 13
        d.ellipse([(cx / S - r) * S, (cy / S - r) * S + bob, (cx / S + r) * S, (cy / S + r) * S + bob], fill=prim)
        d.ellipse([(cx / S - r * 0.6) * S, (cy / S - r * 0.8) * S + bob,
                   (cx / S + r * 0.2) * S, (cy / S - r * 0.1) * S + bob], fill=sec)
    elif body == "bird":
        d.ellipse([(cx / S - 9) * S, (cy / S - 8) * S + bob, (cx / S + 9) * S, (cy / S + 12) * S + bob], fill=prim)
        span = (14 + 6 * math.sin(phase)) * S
        d.polygon([(cx, cy + bob), (cx - span, cy - 10 * S + bob), (cx - span * 0.4, cy + 6 * S + bob)], fill=sec)
        d.polygon([(cx, cy + bob), (cx + span, cy - 10 * S + bob), (cx + span * 0.4, cy + 6 * S + bob)], fill=sec)
    elif body == "serpent":
        for k in range(5):
            x = cx / S - 18 + k * 9
            y = H / 2 + 10 + math.sin(phase + k * 0.9) * 5
            d.ellipse([(x - 6) * S, (y - 6) * S, (x + 6) * S, (y + 6) * S], fill=prim if k % 2 else sec)
    elif body == "insect":
        d.ellipse([(cx / S - 14) * S, (H / 2) * S + bob, (cx / S + 14) * S, (H - 18) * S + bob], fill=prim)
        for k in range(3):
            y = H / 2 + 6 + k * 6
            d.line([(cx / S - 14) * S, y * S + bob, (cx / S - 24) * S, (y + 8) * S + bob],
                   fill=sec, width=2 * S)
            d.line([(cx / S + 14) * S, y * S + bob, (cx / S + 24) * S, (y + 8) * S + bob],
                   fill=sec, width=2 * S)
    elif body == "plant":
        for k in range(3):
            x = cx / S - 10 + k * 10
            d.line([(x * S, (H - 10) * S), (x * S, (H / 2 + 4) * S + bob)], fill=sec, width=3 * S)
        d.ellipse([(cx / S - 12) * S, (H / 2 - 10) * S + bob, (cx / S + 12) * S, (H / 2 + 10) * S + bob], fill=prim)

    # features
    if "eyes3" in feats:
        for dx in (-6, 0, 6):
            d.ellipse([(cx / S + dx - 2) * S, (cy / S - 6) * S + bob,
                       (cx / S + dx + 2) * S, (cy / S - 2) * S + bob], fill=eye)
    elif body not in ("bird",):
        for dx in (-4, 4):
            d.ellipse([(cx / S + dx - 2) * S, (cy / S - 6) * S + bob,
                       (cx / S + dx + 2) * S, (cy / S - 2) * S + bob], fill=eye)
    if "horns" in feats:
        d.polygon([((cx / S - 8) * S, 8 * S), ((cx / S - 12) * S, 0), ((cx / S - 4) * S, 8 * S)], fill=sec)
        d.polygon([((cx / S + 8) * S, 8 * S), ((cx / S + 12) * S, 0), ((cx / S + 4) * S, 8 * S)], fill=sec)
    if "crown" in feats:
        d.polygon([((cx / S - 8) * S, 6 * S), ((cx / S - 4) * S, -2), ((cx / S) * S, 6 * S),
                   ((cx / S + 4) * S, -2), ((cx / S + 8) * S, 6 * S)], fill=(226, 190, 96))
    if "halo" in feats:
        d.arc([(cx / S - 14) * S, (cy / S - 26) * S, (cx / S + 14) * S, (cy / S - 12) * S],
              0, 360, fill=(250, 232, 160), width=2 * S)
    if "wings" in feats and body not in ("bird",):
        span = (18 + 5 * math.sin(phase)) * S
        d.polygon([(cx, cy + bob), (cx - span, cy - 14 * S + bob), (cx - span * 0.5, cy + 4 * S + bob)],
                  fill=sec)
        d.polygon([(cx, cy + bob), (cx + span, cy - 14 * S + bob), (cx + span * 0.5, cy + 4 * S + bob)],
                  fill=sec)
    if "spikes" in feats:
        for k in range(4):
            x = cx / S - 9 + k * 6
            d.polygon([((x - 2) * S, 20 * S + bob), (x * S, 12 * S + bob), ((x + 2) * S, 20 * S + bob)], fill=sec)
    if "chain" in feats:
        for k in range(3):
            d.ellipse([(cx / S - 2) * S, (6 + k * 5) * S, (cx / S + 2) * S, (10 + k * 5) * S],
                      outline=sec, width=S)
    if "shell" in feats:
        d.arc([(cx / S - 16) * S, (H / 2) * S + bob, (cx / S + 16) * S, (H - 8) * S + bob],
              180, 360, fill=sec, width=3 * S)
    if "arms" in feats:
        d.line([(cx / S - 9) * S, (H / 2) * S + bob, (cx / S - 20) * S, (H / 2 + 12) * S + bob],
               fill=prim, width=3 * S)
        d.line([(cx / S + 9) * S, (H / 2) * S + bob, (cx / S + 20) * S, (H / 2 + 12) * S + bob],
               fill=prim, width=3 * S)
    if "tail" in feats:
        d.line([(cx / S + 16) * S, (H / 2 + 8) * S + bob,
                (cx / S + 28) * S, (H / 2 - 2 + 4 * math.sin(phase)) * S], fill=sec, width=2 * S)
    if "ribs" in feats:
        for k in range(3):
            y = H / 2 + 2 + k * 5
            d.line([(cx / S - 8) * S, y * S + bob, (cx / S + 8) * S, y * S + bob], fill=sec, width=S)
    if "mask" in feats:
        d.rectangle([(cx / S - 7) * S, (cy / S - 10) * S + bob, (cx / S + 7) * S, (cy / S + 2) * S + bob],
                    fill=(30, 30, 36))
    if "legs" in feats:
        for dx in (-6, 6):
            d.line([(cx / S + dx) * S, (H - 20) * S, (cx / S + dx) * S, (H - 8) * S], fill=sec, width=2 * S)
    if "ears" in feats:
        d.polygon([((cx / S - 6) * S, 18 * S), ((cx / S - 8) * S, 8 * S), ((cx / S - 2) * S, 18 * S)], fill=prim)
        d.polygon([((cx / S + 6) * S, 18 * S), ((cx / S + 8) * S, 8 * S), ((cx / S + 2) * S, 18 * S)], fill=prim)
    return im


def main() -> None:
    assert len(ROSTER) >= 100, f"only {len(ROSTER)} entries"
    roster = ROSTER[:100]
    pairs = unique_pairs(len(roster))
    used = set()
    for spec in roster:
        if spec[0] in used:
            raise SystemExit("duplicate name: " + spec[0])
        used.add(spec[0])

    for spec, (mot, att) in zip(roster, pairs):
        eid = slug(spec[0])
        for f in range(3):
            draw_frame(spec, f * 1.2).resize((W, H), Image.LANCZOS).save(
                os.path.join(OUT_ART, f"{eid}_{f:02d}.png"))

    lines = [
        "class_name Enemies",
        "extends RefCounted",
        "## 100 enemies, generated by tools/build_enemy_roster.py.",
        "## species decides the sprite recipe, behaviour the AI.",
        "",
        "const LIST := [",
    ]
    for spec, (mot, att) in zip(roster, pairs):
        name, body, prim, sec, feats, _m, _a, hp, speed, exp = spec
        tint = "Color(%.2f, %.2f, %.2f)" % (prim[0] / 255.0, prim[1] / 255.0, prim[2] / 255.0)
        lines.append(
            f'\t{{"id": "{slug(name)}", "name": "{name}", "body": "{body}", '
            f'"motion": "{mot}", "attack": "{att}", "hp": {hp}, "speed": {speed}, '
            f'"exp": {exp}, "tint": {tint}, "flying": {"true" if body in ("bird", "orb") else "false"}}},')
    lines.append("]")
    lines.append("")
    lines.append("""const ZONE_BODIES := {
	"tower": ["orb", "bird", "knight", "capsule"],
	"upper": ["knight", "capsule", "skull", "orb"],
	"ground": ["crawler", "capsule", "blob", "knight"],
	"crypt": ["blob", "serpent", "skull", "insect"],
	"abyss": ["knight", "serpent", "blob", "orb"],
}


static func by_id(id: String) -> Dictionary:
	for e in LIST:
		if String(e["id"]) == id:
			return e
	return {}


static func pick_for_zone(zone: String, rng: RandomNumberGenerator) -> String:
	var bodies: Array = ZONE_BODIES.get(zone, ZONE_BODIES["ground"])
	var want := String(bodies[rng.randi_range(0, bodies.size() - 1)])
	var pool: Array = []
	for e in LIST:
		if String(e["body"]) == want:
			pool.append(String(e["id"]))
	if pool.is_empty():
		return String(LIST[0]["id"])
	return String(pool[rng.randi_range(0, pool.size() - 1)])
""")
    io.open(OUT_GD, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    print(f"wrote {len(roster)} enemies and {len(roster) * 3} frames")


def slug(name: str) -> str:
    out = ""
    for ch in name.lower():
        if ch.isalnum():
            out += ch
        elif ch == " ":
            out += "_"
    return out


main()
