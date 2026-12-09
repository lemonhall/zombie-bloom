"""Give every one of the 100 enemies its own motion x attack pairing."""
from __future__ import annotations

import io
import re

P = r"E:\development\zombie-bloom\tools\build_enemy_roster.py"

PAIR_BLOCK = '''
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
        a = ATTACKS[(k // len(MOTIONS) + k * 7) % len(ATTACKS)]
        if (m, a) not in used:
            used.add((m, a))
            pairs.append((m, a))
        k += 1
    return pairs

'''


def main() -> None:
    t = io.open(P, encoding="utf-8").read()
    if "def unique_pairs" not in t:
        t = t.replace("ROSTER = [", PAIR_BLOCK + "\nROSTER = [", 1)

    t = t.replace(
        '    assert len(ROSTER) >= 100, f"only {len(ROSTER)} entries"\n    roster = ROSTER[:100]',
        '    assert len(ROSTER) >= 100, f"only {len(ROSTER)} entries"\n'
        '    roster = ROSTER[:100]\n    pairs = unique_pairs(len(roster))')

    t = t.replace(
        "    for spec in roster:\n        eid = slug(spec[0])",
        "    for spec, (mot, att) in zip(roster, pairs):\n        eid = slug(spec[0])")

    t = t.replace(
        "    for spec in roster:\n        name, body, prim, sec, feats, motion, attack, hp, speed, exp = spec",
        "    for spec, (mot, att) in zip(roster, pairs):\n"
        "        name, body, prim, sec, feats, _m, _a, hp, speed, exp = spec")

    t = t.replace('f\'"motion": "{motion}", "attack": "{attack}", "hp": {hp}, "speed": {speed}, \'',
                  'f\'"motion": "{mot}", "attack": "{att}", "hp": {hp}, "speed": {speed}, \'')
    t = t.replace('"hp": {hp}, "speed": {speed}, "exp": {exp}',
                  '"hp": {hp}, "speed": {speed}, "exp": {exp}')

    io.open(P, "w", encoding="utf-8", newline="\n").write(t)
    print("patched roster generator")


main()
