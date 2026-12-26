"""Makes every sound in the game. Change a number and run it again: py tools/make_sounds.py"""
import math, random, struct, wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "sounds"
random.seed(7)  # same sounds every time


def save(name, data, loud=0.8):
    top = max(1e-9, max(abs(v) for v in data))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(v / top * loud * 32767)) for v in data))


def tone(start, end, length, shape="sine", fade=6.0, noise=0.0):
    """A note that slides from start to end (Hz). Bigger fade = shorter sound."""
    out, turn, n = [], 0.0, int(RATE * length)
    for i in range(n):
        p = i / n
        turn += (start + (end - start) * p) / RATE
        w = turn % 1.0
        v = {"sine": math.sin(math.tau * w), "square": 0.6 if w < 0.5 else -0.6, "tri": 4 * abs(w - 0.5) - 1}[shape]
        v = v * (1 - noise) + random.uniform(-1, 1) * noise
        out.append(v * math.exp(-fade * p) * min(1, i / 60) * min(1, (n - i) / 60))
    return out


def mix(*parts):
    """parts = (start in seconds, sound, loudness)"""
    out = [0.0] * max(int(t * RATE) + len(s) for t, s, _ in parts)
    for t, s, loud in parts:
        at = int(t * RATE)
        for i, v in enumerate(s):
            out[at + i] += v * loud
    return out


def note(n):
    return 440 * 2 ** ((n - 69) / 12)  # piano key number to Hz


def music():
    """16 seconds, 120 beats a minute, sneaky robot tune in D minor."""
    beat, parts = 0.5, []
    bass = [38, 45, 38, 45, 36, 43, 36, 43, 34, 41, 34, 41, 33, 40, 33, 37]
    tune = [62, 0, 65, 69, 0, 68, 69, 0, 60, 0, 64, 67, 0, 66, 67, 0,
            58, 0, 62, 65, 70, 0, 69, 65, 64, 0, 61, 64, 69, 67, 64, 61]
    for bar in range(2):
        for i, b in enumerate(bass):
            parts.append((bar * 8 + i * beat, tone(note(b), note(b), 0.42, "tri", 4), 0.8))
        for i, m in enumerate(tune):
            if m:
                up = 12 if bar else 0
                parts.append((bar * 8 + i * beat / 2, tone(note(m + up), note(m + up), 0.22, "square", 5), 0.22))
        for i in range(32):
            parts.append((bar * 8 + i * beat / 2, tone(6000, 6000, 0.05, "sine", 8, 1.0), 0.16 if i % 2 else 0.07))
        for i in range(16):
            parts.append((bar * 8 + i * beat, tone(120, 45, 0.16, "sine", 5), 0.9 if i % 2 == 0 else 0.0))
    out = mix(*parts)
    return (out + [0.0] * (16 * RATE))[: 16 * RATE]  # exactly 16 s, so it loops cleanly


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    save("hop", tone(330, 620, 0.09, "tri", 3), 0.35)
    save("spark", mix((0, tone(880, 880, 0.1, "square", 3), 0.6), (0.07, tone(1320, 1320, 0.28, "square", 6), 0.6), (0, tone(200, 60, 0.3, "sine", 5, 0.5), 0.6)), 0.6)
    save("warn", mix((0, tone(520, 520, 0.07, "tri", 3), 1), (0.09, tone(660, 660, 0.09, "tri", 4), 1)), 0.4)
    save("laser", mix((0, tone(1400, 180, 0.22, "square", 4), 0.6), (0, tone(500, 60, 0.25, "sine", 5, 0.5), 0.7)), 0.45)
    save("slam", mix((0, tone(130, 28, 0.5, "sine", 5), 1.2), (0, tone(300, 40, 0.18, "sine", 5, 0.9), 0.8), (0.04, tone(720, 690, 0.3, "tri", 7), 0.2)), 0.85)
    save("roar", mix((0, tone(110, 60, 0.8, "square", 2, 0.35), 0.9), (0, tone(73, 45, 0.8, "tri", 2, 0.2), 0.9)), 0.7)
    save("swoosh", tone(300, 900, 0.34, "sine", 2.5, 0.85), 0.5)
    save("cube", mix(*[(i * 0.055, tone(240 - i * 20, 150, 0.05, "tri", 4, 0.2), 1) for i in range(4)]), 0.45)
    save("hurt", mix((0, tone(420, 90, 0.35, "square", 4), 0.7), (0, tone(200, 50, 0.3, "sine", 4, 0.6), 0.9)), 0.8)
    save("phase", mix((0, tone(90, 260, 0.7, "tri", 1.5, 0.15), 1), (0.35, tone(900, 1900, 0.6, "sine", 2, 0.25), 0.35)), 0.7)
    save("win", mix(*[(i * 0.13, tone(note(n), note(n), 0.6, "square", 4), 0.5) for i, n in enumerate([62, 66, 69, 74, 69, 74, 78])]), 0.7)
    save("lose", mix(*[(i * 0.2, tone(note(n), note(n - 1), 0.5, "tri", 3), 0.8) for i, n in enumerate([62, 58, 55, 50])]), 0.7)
    save("music", music(), 0.7)
    save("missile", mix((0, tone(260, 1100, 0.45, "sine", 2.5, 0.8), 0.8), (0, tone(180, 520, 0.4, "tri", 3, 0.2), 0.5)), 0.4)
    save("boom", mix((0, tone(170, 30, 0.5, "sine", 5, 0.25), 1.1), (0, tone(500, 60, 0.35, "sine", 6, 0.95), 0.8)), 0.7)
    save("fire", mix((0, tone(140, 420, 0.5, "sine", 2.5, 0.92), 1), (0.05, tone(90, 60, 0.4, "tri", 3, 0.3), 0.5)), 0.4)
    save("saw", mix((0, tone(620, 700, 0.5, "square", 2, 0.35), 0.5), (0, tone(1240, 1420, 0.5, "tri", 2, 0.3), 0.6)), 0.3)
    print("Made", len(list(OUT.glob("*.wav"))), "sounds")
