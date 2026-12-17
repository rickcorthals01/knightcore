"""Makes the sounds of hitting wood and breaking glass: python tools/make_break_sounds.py (free, no ElevenLabs credits).

wood_ and glass_<fist|sword|gun>_<1-3>.wav in assets/audio/walls (the other walls: make_wall_sounds.js).
The wood ones were first made for hitting people, and sounded like wood (the user, 2026-12-17).
Glass is a short crunch of many tiny breaks. No single clear tones in it: those sounded like bubbles.
"""
import shutil, subprocess, wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "assets/audio/originals"
OUT = ROOT / "assets/audio/walls"
R = 44100
FFMPEG = shutil.which("ffmpeg") or str(Path.home() / "Downloads/ffmpeg-8.0.1-essentials_build/bin/ffmpeg.exe")
rng = np.random.default_rng(77)


def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x) * 2, 1 / R)
    g = (f ** 4 / (f ** 4 + lo ** 4)) / (1 + (f / hi) ** 4)
    return np.fft.irfft(np.fft.rfft(x, len(x) * 2) * g)[: len(x)]


def unit(x):
    return x / (np.sqrt((x[: R // 10] ** 2).mean()) + 1e-9)


def noise(seconds, lo, hi, ms, at=(0.0,)):
    """Bursts of noise that die in `ms`. A fist lands in a few tiny steps, not in one click."""
    n = int(seconds * R)
    e = np.zeros(n)
    for i, s in enumerate(at):
        k = int(s * R)
        t = np.arange(n - k) / R
        e[k:] += (0.75 ** i) * np.minimum(t / 0.0015, 1) * np.exp(-t / (ms / 1000))
    return unit(band(rng.standard_normal(n), lo, hi) * e)


def thud(seconds, top, low, ms):
    t = np.arange(int(seconds * R)) / R
    return unit(np.sin(2 * np.pi * np.cumsum(low + (top - low) * np.exp(-t / 0.018)) / R) * np.exp(-t / (ms / 1000)))


def original(name, seconds, lo, hi, speed=1.0, ms=None):
    """From the loudest moment of an ElevenLabs original."""
    raw = subprocess.run([FFMPEG, "-v", "error", "-i", str(RAW / f"{name}.mp3"), "-f", "f32le", "-ac", "1", "-ar", str(R), "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    e = np.convolve(x ** 2, np.ones(441), "same")
    start = np.flatnonzero(e > e.max() * 0.1)[0]
    x = x[start:]
    x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
    n = int(seconds * R)
    x = np.pad(x, (0, max(0, n - len(x))))[:n]
    if ms:
        x = x * np.exp(-np.arange(n) / R / (ms / 1000))
    return unit(band(x, lo, hi))


def finish(x, db, dull):
    f = np.fft.rfftfreq(len(x) * 2, 1 / R)
    box = 1 - 0.75 * np.exp(-((np.log2(np.maximum(f, 1) / 205)) / 0.5) ** 2)
    x = np.fft.irfft(np.fft.rfft(x, len(x) * 2) * box / (1 + (f / dull) ** 4))[: len(x)]
    wide = np.ones(R // 200) / (R // 200)
    e = np.sqrt(np.convolve(x ** 2, wide, "same") + 1e-12)
    body = np.sqrt((x[e > e.max() * 0.05] ** 2).mean())
    x = x * np.convolve(np.maximum(e / (body * 2.4), 1) ** -0.75, wide, "same")  # nothing sticks out
    n = R * 3 // 1000
    x[:n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    x[-R // 20:] *= np.linspace(1, 0, R // 20)
    x *= 10 ** (db / 20) / np.sqrt((x[: R // 10] ** 2).mean())
    return x * min(1.0, 0.85 / np.abs(x).max())


def wood(kind, k):
    j = lambda: rng.uniform(0.88, 1.12)
    steps = (0, 0.005 * j(), 0.012 * j())
    if kind == "fist":
        s = 0.32
        return 1.0 * noise(s, 600, 2400, 13, steps) + 0.9 * noise(s, 280, 900, 30) + 0.75 * thud(s, 125 * j(), 58, 34), -18, 2600
    s = 0.42
    chop = original(f"sword_hit_{k + 1}", s, 350, 2300, 1.05 * j(), 90)
    return 0.6 * noise(s, 800, 2500, 20, (0, 0.014 * j())) + 1.0 * chop + 0.7 * noise(s, 600, 2000, 9, steps[:2]) \
        + 0.8 * thud(s, 125 * j(), 60, 34), -17 if kind == "sword" else -18, 2500


def glass(kind, k):
    """The pane gives way (one dense crunch), then a handful of splinters, all within a third of a second."""
    s = {"fist": 0.3, "sword": 0.34, "gun": 0.34}[kind]
    n = int(s * R)
    x = 1.0 * noise(s, 1300, 4200, 16, (0, 0.006, 0.015, 0.028)) + 0.4 * noise(s, 500, 1500, 12) + 0.35 * thud(s, 150, 80, 18)
    t = np.arange(n) / R
    for i in range({"fist": 12, "sword": 18, "gun": 18}[kind]):
        at = int((0.012 + (s - 0.1) * rng.random() ** 1.7) * R)
        u = t[: n - at]
        # A splinter: many tones close together that don't fit, gone in a few ms.
        chip = sum(np.sin(2 * np.pi * rng.uniform(1900, 4600) * u + rng.uniform(0, 6)) for _ in range(9)) / 3
        chip = (chip + 0.8 * rng.standard_normal(len(u))) * np.minimum(u / 0.0008, 1) * np.exp(-u / rng.uniform(0.004, 0.011))
        x[at:] += chip * rng.uniform(0.6, 1.5) * np.exp(-at / R / 0.14)
    return x, -22, 3600


for what in (wood, glass):
    for kind in ("fist", "sword", "gun"):
        for k in range(3):
            x = finish(*what(kind, k))
            with wave.open(str(OUT / f"{what.__name__}_{kind}_{k + 1}.wav"), "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
                w.writeframes((x * 32767).astype("<i2").tobytes())
        F = np.abs(np.fft.rfft(x)) ** 2; f = np.fft.rfftfreq(len(x), 1 / R)
        print(f"{what.__name__}_{kind}  {len(x) / R:.2f} s  peak {np.abs(x).max():.2f}  " + "  ".join(
            f"{a}-{b}: {100 * F[(f >= a) & (f < b)].sum() / F.sum():.0f}%" for a, b in ((0, 300), (300, 1500), (1500, 4000), (4000, 20000))))
