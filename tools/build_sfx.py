"""Synthesise the game's SFX set so it matches the art instead of 8-bit blips.

Everything is generated from noise + oscillators with envelopes; no samples
borrowed from packs. 44.1 kHz mono 16-bit WAV.
"""
from __future__ import annotations

import os
import wave

import numpy as np

OUT = r"E:\development\zombie-bloom\assets\sfx"
os.makedirs(OUT, exist_ok=True)

SR = 44100


def t_axis(dur: float) -> np.ndarray:
    return np.linspace(0.0, dur, int(SR * dur), endpoint=False)


def env(n: int, attack: float, decay: float, curve: float = 2.0) -> np.ndarray:
    a = max(1, int(SR * attack))
    d = max(1, n - a)
    up = np.linspace(0.0, 1.0, a)
    down = np.linspace(1.0, 0.0, d) ** curve
    return np.concatenate([up, down])[:n] * np.exp(-decay * np.linspace(0, 1, n))


def noise(n: int) -> np.ndarray:
    return np.random.default_rng(7).normal(0.0, 1.0, n)


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    """One-pole lowpass; cutoff in Hz."""
    a = np.exp(-2.0 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(x.size):
        acc = (1.0 - a) * x[i] + a * acc
        y[i] = acc
    return y


def highpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    return x - lowpass(x, cutoff)


def sweep_noise(dur: float, f0: float, f1: float, q: float = 1.2) -> np.ndarray:
    """State-variable bandpass sliding from f0 to f1 (real band, not hiss)."""
    n = int(SR * dur)
    x = noise(n)
    out = np.zeros(n)
    low = 0.0
    band = 0.0
    for i in range(n):
        k = i / max(1, n - 1)
        fc = f0 * (f1 / f0) ** k
        f = 2.0 * np.sin(np.pi * min(fc, SR / 6.0) / SR)
        high = x[i] - low - q * band
        band += f * high
        low += f * band
        out[i] = band
    return out / (np.max(np.abs(out)) + 1e-9)

def tone(dur: float, f0: float, f1: float, shape: str = "sine") -> np.ndarray:
    n = int(SR * dur)
    k = np.linspace(0.0, 1.0, n)
    phase = 2.0 * np.pi * np.cumsum(f0 * (f1 / f0) ** k) / SR
    if shape == "sine":
        return np.sin(phase)
    if shape == "tri":
        return 2.0 * np.abs(2.0 * ((phase / (2 * np.pi)) % 1.0) - 1.0) - 1.0
    return np.sign(np.sin(phase)) * 0.7


def mix(*parts: np.ndarray) -> np.ndarray:
    n = max(p.size for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:p.size] += p
    return out


def save(name: str, x: np.ndarray, peak: float = 0.85) -> None:
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * peak
    # 4 ms fade in/out to avoid clicks
    f = int(SR * 0.004)
    if x.size > 2 * f:
        x[:f] *= np.linspace(0, 1, f)
        x[-f:] *= np.linspace(1, 0, f)
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"  {name:16s} {x.size / SR:5.2f}s  {os.path.getsize(path) // 1024:4d} KB")


def main() -> None:
    print("building sfx")

    # swing: air whoosh, mid band sweeping down
    n = int(SR * 0.20)
    sw = sweep_noise(0.20, 1800.0, 620.0) * env(n, 0.004, 0.4, 1.6)
    save("swing", sw * 0.6)

    # heavy swing: lower, longer
    n = int(SR * 0.30)
    hw = sweep_noise(0.30, 1300.0, 340.0) * env(n, 0.006, 0.5, 1.4)
    save("swing_heavy", hw * 0.75)

    # hit: transient click + body thump
    n = int(SR * 0.18)
    click = highpass(noise(n), 1400.0) * env(n, 0.001, 0.9, 3.0) * 0.8
    thump = tone(0.18, 180.0, 70.0, "sine") * env(n, 0.002, 0.35, 2.0)
    body = lowpass(noise(n), 900.0) * env(n, 0.002, 0.7, 2.0) * 0.6
    save("hit", lowpass(mix(click * 0.45, thump * 0.35, body * 1.6), 6500.0))

    # kick: fatter, with a crack
    n = int(SR * 0.32)
    crack = highpass(noise(n), 1100.0) * env(n, 0.001, 1.2, 3.5)
    boom = tone(0.32, 120.0, 45.0, "sine") * env(n, 0.003, 0.30, 1.6)
    grit = lowpass(noise(n), 1400.0) * env(n, 0.004, 0.5, 1.8) * 0.7
    save("kick", lowpass(mix(crack * 0.5, boom * 0.5, grit * 1.5), 6000.0))

    # crouch sweep: low, short
    n = int(SR * 0.24)
    sweep = sweep_noise(0.24, 1100.0, 260.0) * env(n, 0.005, 0.55, 1.5)
    save("sweep", sweep * 0.8)

    # jump: short upward blip
    n = int(SR * 0.13)
    j = tone(0.13, 300.0, 620.0, "tri") * env(n, 0.002, 0.5, 2.2)
    save("jump", j * 0.5)

    # double jump: brighter, with shimmer
    n = int(SR * 0.20)
    dj = tone(0.20, 520.0, 980.0, "tri") * env(n, 0.002, 0.45, 2.0)
    spark = tone(0.20, 1600.0, 2400.0, "sine") * env(n, 0.004, 0.9, 2.5) * 0.35
    save("jump2", mix(dj * 0.6, spark))

    # land: soft thud + grit
    n = int(SR * 0.20)
    th = tone(0.20, 110.0, 55.0, "sine") * env(n, 0.002, 0.45, 2.0)
    dirt = lowpass(noise(n), 700.0) * env(n, 0.002, 0.8, 2.4) * 0.5
    save("land", mix(th, dirt) * 0.8)

    # hurt: downward crunch
    n = int(SR * 0.34)
    cr = tone(0.34, 420.0, 130.0, "saw") * env(n, 0.002, 0.5, 1.8)
    cr = lowpass(cr, 1800.0)
    flesh = lowpass(noise(n), 1100.0) * env(n, 0.003, 0.6, 2.0) * 0.7
    save("hurt", mix(cr * 0.7, flesh))

    # zombie hit: wet squish
    n = int(SR * 0.18)
    sq = lowpass(noise(n), 1600.0) * env(n, 0.002, 0.7, 2.2)
    sq2 = tone(0.18, 240.0, 90.0, "sine") * env(n, 0.002, 0.6, 2.0) * 0.5
    save("z_hit", mix(sq, sq2))

    # zombie death: longer squelch with a groan tail
    n = int(SR * 0.55)
    body = lowpass(noise(n), 900.0) * env(n, 0.004, 0.35, 1.6)
    tail = tone(0.55, 190.0, 70.0, "saw") * env(n, 0.01, 0.45, 1.8) * 0.55
    save("z_die", mix(body, lowpass(tail, 900.0)))

    # pickup: bright two-tone ping
    n1 = int(SR * 0.07)
    n2 = int(SR * 0.10)
    p1 = tone(0.07, 880.0, 880.0, "tri") * env(n1, 0.002, 0.6, 2.0)
    p2 = tone(0.10, 1320.0, 1320.0, "tri") * env(n2, 0.002, 0.7, 2.2)
    save("pickup", np.concatenate([p1 * 0.5, p2 * 0.6]))

    # death: falling minor tone with a body drop
    n = int(SR * 0.9)
    fall = tone(0.9, 330.0, 70.0, "tri") * env(n, 0.01, 0.35, 1.6)
    drop = lowpass(noise(n), 500.0) * env(n, 0.02, 0.5, 1.8) * 0.5
    save("die", mix(fall * 0.8, drop))

    # clear: small bright arpeggio
    notes = [523.25, 659.25, 783.99, 1046.5]
    parts = []
    for i, f in enumerate(notes):
        n = int(SR * (0.16 + 0.05 * (3 - i)))
        parts.append(tone(0.16 + 0.05 * (3 - i), f, f, "tri") * env(n, 0.003, 0.55, 2.0) * 0.55)
    save("clear", np.concatenate(parts))

    print("done ->", OUT)


main()
