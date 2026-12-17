"""Makes the game's sound effects with ElevenLabs. The game only plays the files it saves.

  python tools/make_sounds.py             makes every sound that isn't there yet
  python tools/make_sounds.py punch sip   only these
  python tools/make_sounds.py punch --again   throws these away and makes new ones (costs credits)
  python tools/make_sounds.py --cut       cuts the originals again, free
  python tools/make_sounds.py --credits   what's left this month

Originals go to assets/audio/originals (kept, because they cost credits; Godot skips that folder).
The game's files are cut from them: silence off, softened (SOFTEN), one loudness. Needs numpy and ffmpeg, and the key
in .env (ELEVENLABS_API_KEY).
"""
import json, os, shutil, subprocess, sys, urllib.error, urllib.request, wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/audio"
RAW = OUT / "originals"
API = "https://api.elevenlabs.io/v1/"
RATE = 44100
FFMPEG = shutil.which("ffmpeg") or str(Path.home() / "Downloads/ffmpeg-8.0.1-essentials_build/bin/ffmpeg.exe")
DRY = " Dry close recording, no music, no background noise."

# name: (folder, seconds, how many, loudness in dB, description[, steps to cut out of each])
# With more than one description they take turns.
SOUNDS = {
    "punch": ("fight", 0.8, 4, -16, "One single bare-fist punch landing on a body in cloth: low meaty thump, short." + DRY),
    "sword_swing": ("fight", 0.9, 4, -20, "One single swing of a big heavy two-handed sword through the air: deep, slow whoosh, no metal ringing." + DRY),
    "sword_hit": ("fight", 0.9, 4, -16, "One single heavy sword blow landing on leather armour and a body: dull chop and thud, no ringing, no gore." + DRY),
    "sword_block": ("fight", 1.2, 3, -16, "One single clash of two heavy old iron swords, a blocked blow: rough, low clang with a short rattle." + DRY),
    "fist_swing": ("fight", 0.6, 4, -24, "One single fast punch that misses: short, light whoosh of an arm and sleeve through the air." + DRY),
    "parry": ("fight", 1.2, 3, -15, "One single perfect sword parry: a sharp, bright iron clang that rings for a moment, a scrape of blades." + DRY),
    "guard_break": ("fight", 1.2, 3, -15, "A fighter's guard is smashed open: one heavy iron crash, a wooden crack and a short clatter of armour." + DRY),
    "knockout": ("fight", 1.3, 3, -15, "One huge heavy blow, then a body in leather armour flops onto the ground like a sack of potatoes." + DRY),
    "stunned": ("fight", 1.6, 3, -22, "Someone is dizzy: a wobbly, crooked music box circles round a few soft notes, out of tune, with a faint ringing in the ears. Dark fairy tale."),
    "warning": ("fight", 0.9, 4, -18, "One single low, threatening grunt of a big brute winding up for a heavy swing, 'hrrrnnGH', slightly comical." + DRY),
    "fireball_cast": ("fight", 1.2, 3, -18, "A wizard casts a fireball: a quick crackling giggle of sparks, then the flame leaves the hand with a deep whoosh."),
    "fireball_blast": ("fight", 1.6, 3, -14, "A magic fireball hits and bursts: deep fiery boom, a roar of flame, a few crackling embers after."),
    "revolver": ("fight", 1.3, 3, -19, "One single shot of an old heavy revolver: loud, dry bang with a short rough tail. No music, no other shots."),
    "ow_man": ("voices", 1.0, 5, -18, "A man in a goofy fantasy game gets hit and shouts one short 'Ow!', surprised and offended, slightly comical." + DRY),
    "ow_woman": ("voices", 1.0, 5, -18, "A woman in a goofy fantasy game gets hit and shouts one short 'Ow!', surprised and annoyed, slightly comical." + DRY),
    "hurt_man": ("voices", 0.6, 8, -17, [
        "A tough man takes a punch in a fight: a hard, punchy 'Oof!' from the chest. One single very short voiced grunt, strong attack, stops at once. No breath, no sigh, no wheeze." + DRY,
        "A tough man takes a punch in a fight: a blunt, low 'Ugh!'. One single very short voiced grunt, strong attack, stops at once. No breath, no sigh, no wheeze." + DRY,
        "A tough man takes a punch in a fight: a clipped 'Gah!', angry. One single very short voiced grunt, strong attack, stops at once. No breath, no sigh, no wheeze." + DRY,
        "A tough man takes a punch in a fight: a tight 'Hngh!' through gritted teeth. One single very short voiced grunt, strong attack, stops at once. No breath, no sigh, no wheeze." + DRY,
    ]),
    "hurt_woman": ("voices", 0.6, 8, -17, [
        "A tough woman takes a punch in a fight: a hard, punchy 'Oof!' from the chest. One single very short voiced grunt, strong attack, stops at once. No breath, no sigh, no wheeze." + DRY,
        "A tough woman takes a punch in a fight: a blunt, low 'Ugh!'. One single very short voiced grunt, strong attack, stops at once. No breath, no sigh, no wheeze." + DRY,
        "A tough woman takes a punch in a fight: a clipped 'Gah!', angry. One single very short voiced grunt, strong attack, stops at once. No breath, no sigh, no wheeze." + DRY,
        "A tough woman takes a punch in a fight: a tight 'Hngh!' through gritted teeth. One single very short voiced grunt, strong attack, stops at once. No breath, no sigh, no wheeze." + DRY,
    ]),
    "energy_boost": ("items", 2.5, 7, -17, [
        "One unbroken rising power-up: fizzing bubbles climb in pitch into a deep warm whoosh of magic power. Continuous, no gaps, no melody.",
        "Fantasy potion power-up: a deep swelling whoosh with sparkling fizz on top, rising all the way and ending in a soft boom. Continuous, no gaps."]),
    "sip": ("items", 1.2, 8, -20, [
        "One quick slurp of a drink followed at once by one deep gulp in the throat, close to the microphone." + DRY,
        "A man swallows one big mouthful of a drink: two wet gulps in the throat, glug glug, no slurp." + DRY]),
    "burger_bite": ("items", 1.4, 10, -19, [
        "One big soft bite into a hamburger: teeth sink into a soft bun and juicy meat, moist and squishy, low and full, not crispy." + DRY,
        "Video game eating sound: one hearty 'chomp', then two quick soft munches with the mouth closed." + DRY,
        "A hungry man bites off a mouthful of burger and chews it with a satisfied 'mmm'." + DRY]),
    "smoke": ("items", 2.5, 9, -20, [
        "A man takes a drag of a cigarette: a short sharp breath in through the lips, then a slow airy breath out, 'fffhhh'. Close, clear breathing." + DRY,
        "A long relaxed exhale of smoke through pursed lips, soft and airy, close to the microphone." + DRY,
        "Close-up of a glowing cigarette tip: tobacco crackles and sizzles as someone draws on it, then a soft breath out." + DRY]),
    "step_ground": ("steps", 6.0, 2, -24, "One person walking slowly on a packed dirt path in leather boots: separate, evenly spaced, gritty footsteps with silence between them." + DRY, 5),
    "step_grass": ("steps", 6.0, 2, -25, "One person walking slowly through grass in leather boots: separate, evenly spaced, soft rustling footsteps with silence between them." + DRY, 5),
    "step_pavement": ("steps", 6.0, 2, -24, "One person walking slowly on old stone pavement in leather boots: separate, evenly spaced, hard footsteps with silence between them." + DRY, 5),
    "step_wood": ("steps", 6.0, 2, -26, "One person walking slowly on an old wooden plank floor in soft leather boots: separate, evenly spaced, warm, hollow, gentle wooden footsteps, now and then a faint creak, silence between them. Not loud, no stomping." + DRY, 5),
}

# The ones you didn't like. They stay out of the game; the others keep their number.
BAD = set("""punch_1 energy_boost_1 energy_boost_3 sip_1 sip_2 sip_3 burger_bite_1 burger_bite_2 burger_bite_3
burger_bite_4 smoke_1 smoke_2 smoke_3 step_ground_1 step_ground_3 step_ground_7 step_ground_10 step_grass_8
step_pavement_3 step_pavement_6 step_pavement_8 step_pavement_9
energy_boost_4 energy_boost_5 energy_boost_6 energy_boost_7 burger_bite_5 burger_bite_6 burger_bite_8 burger_bite_9
smoke_4 smoke_5 smoke_7 smoke_8 smoke_9 guard_break_2 knockout_1 knockout_3 stunned_1 stunned_2 stunned_3
warning_1 warning_2 warning_3 warning_4 fireball_cast_2 fireball_blast_2
hurt_man_2 hurt_man_3 hurt_woman_5
step_ground_4 step_ground_5 step_ground_6 step_ground_8 step_ground_9""".split())

# Soft steps for mud and dirt, made from other recordings (free): the hard thud at the start is
# left out and the top taken off. number: (recording, which of its steps, seconds to skip, dull above Hz)
SOFT = {"step_ground": {
    11: ("step_ground", 4, 0.09, 1800), 12: ("step_ground", 6, 0.09, 1800),
    13: ("step_ground", 8, 0.09, 1800), 14: ("step_ground", 9, 0.09, 1800),
    15: ("step_grass", 2, 0.0, 900), 16: ("step_grass", 3, 0.0, 900),
    17: ("step_grass", 5, 0.0, 900), 18: ("step_grass", 10, 0.0, 900)}}

# Straight from ElevenLabs most sounds are too harsh (your note, 2026-12-17), so all of them are softened:
# folder: (dull above Hz, how far a sharp peak may stick out, ms the start takes, dB quieter)
SOFTEN = {"fight": (4500, 2.2, 3, 1), "voices": (5000, 2.4, 6, 1), "items": (4500, 2.2, 8, 1.5), "steps": (1500, 1.7, 14, 3)}
# Their own dullness: grass has to keep its rustle, iron and lettuce are sharper than the rest.
DULL = {"step_grass": 3000, "parry": 2800, "sword_block": 2600, "burger_bite": 2600}


def key() -> str:
    if os.environ.get("ELEVENLABS_API_KEY"):
        return os.environ["ELEVENLABS_API_KEY"]
    for line in (ROOT / ".env").read_text(encoding="utf-8").splitlines():
        if line.startswith("ELEVENLABS_API_KEY="):
            return line.split("=", 1)[1].strip().strip("\"'")
    sys.exit("No ELEVENLABS_API_KEY in .env")


def ask(path: str, body=None) -> bytes:
    req = urllib.request.Request(API + path, json.dumps(body).encode() if body else None,
                                 {"xi-api-key": key(), "Content-Type": "application/json"})
    try:
        return urllib.request.urlopen(req, timeout=120).read()
    except urllib.error.HTTPError as e:
        sys.exit(f"ElevenLabs said {e.code}: {e.read().decode(errors='replace')[:400]}")


def credits() -> None:
    s = json.loads(ask("user/subscription"))
    print(f"Plan {s['tier']}: {s['character_limit'] - s['character_count']} of {s['character_limit']} credits left")


def load(mp3: Path) -> np.ndarray:
    raw = subprocess.run([FFMPEG, "-v", "error", "-i", str(mp3), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def envelope(x: np.ndarray, ms: int = 10) -> np.ndarray:
    n = RATE * ms // 1000
    x = x[: len(x) // n * n].reshape(-1, n)
    return np.sqrt((x ** 2).mean(1) + 1e-12)


def trim(x: np.ndarray) -> np.ndarray:
    e = envelope(x)
    loud = np.flatnonzero(e > e.max() * 0.006)
    n = RATE // 100
    return x[max(0, loud[0] - 1) * n: (loud[-1] + 3) * n]


def steps(x: np.ndarray, count: int) -> list:
    """The separate footsteps: each loudest moment at least 0.35 s from a louder one."""
    e = np.convolve(envelope(x), np.ones(5) / 5, "same")
    peaks = []
    for i in np.argsort(-e):
        if len(peaks) == count or e[i] < e.max() * 0.25:
            break
        if 12 <= i < len(e) - 30 and all(abs(i - p) >= 35 for p in peaks):
            peaks.append(int(i))
    n = RATE // 100
    return [x[(p - 5) * n: (p + 30) * n] for p in sorted(peaks)]


def soften(x: np.ndarray, folder: str, name: str) -> np.ndarray:
    dull, stick_out, start, _ = SOFTEN[folder]
    dull = DULL.get(name, dull)
    pad = np.concatenate([x, np.zeros(RATE // 10, x.dtype)])
    f = np.fft.rfftfreq(len(pad), 1 / RATE)
    x = np.fft.irfft(np.fft.rfft(pad) / (1 + (f / dull) ** 2), len(pad))[: len(x)]
    # Push down the peaks that stick out above the sound's own loudness, without a click.
    wide = np.ones(RATE // 200) / (RATE // 200)
    e = np.sqrt(np.convolve(x ** 2, wide, "same") + 1e-12)
    body = np.sqrt((x[e > e.max() * 0.05] ** 2).mean())
    over = np.maximum(e / (body * stick_out), 1.0)
    x = x * np.convolve(over ** -0.75, wide, "same")
    n = min(len(x) // 4, RATE * start // 1000)
    x[:n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    return x


def soft_step(source: str, which: int, skip: float, dull: float) -> np.ndarray:
    _, _, count, _, _, cut = SOUNDS[source]
    parts = []
    for i in range(1, count + 1):
        parts += steps(load(RAW / f"{source}_{i}.mp3"), cut)
    x = parts[which - 1][int(skip * RATE):]
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    gain = 1 / (1 + (f / dull) ** 2) * (f ** 4 / (f ** 4 + 110.0 ** 4))  # no top, no boom
    x = np.fft.irfft(np.fft.rfft(x) * gain, len(x))
    n = int(0.05 * RATE)  # the foot sinks in instead of hitting
    x[:n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    return x


def save(x: np.ndarray, to: Path, db: float, soft: bool) -> None:
    # Loudness of the loudest 0.1 s, so short and long sounds match; never over the top.
    e = envelope(x, 100) if len(x) >= RATE // 10 else envelope(x)
    x = x * (10 ** (db / 20) / e.max())
    x *= min(1.0, 0.9 / np.abs(x).max())
    # Footsteps are cut out of a longer recording, so they fade in and out more.
    a, b = (RATE // 70, RATE // 7) if soft else (RATE // 500, min(RATE // 25, len(x) // 4))
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b)
    to.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(to), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def main() -> None:
    args = sys.argv[1:]
    if "--credits" in args:
        return credits()
    names = [a for a in args if not a.startswith("--")] or list(SOUNDS)
    for a in names:
        if a not in SOUNDS:
            sys.exit(f"No sound called {a}. There are: {', '.join(SOUNDS)}")
    RAW.mkdir(parents=True, exist_ok=True)
    (RAW / ".gdignore").touch()
    for name in names:
        folder, seconds, count, db, text, *cut = SOUNDS[name]
        for old in (OUT / folder).glob(f"{name}_[0-9]*.wav"):
            old.unlink()
        n = 0
        for i in range(1, count + 1):
            mp3 = RAW / f"{name}_{i}.mp3"
            if "--cut" not in args and ("--again" in args or not mp3.exists()):
                mp3.write_bytes(ask("sound-generation?output_format=mp3_44100_128", {
                    "text": text if isinstance(text, str) else text[i % len(text)], "duration_seconds": seconds, "prompt_influence": 0.5,
                    "model_id": "eleven_text_to_sound_v3"}))
            if not mp3.exists():
                n += not cut
                continue
            x = load(mp3)
            if np.abs(x).max() < 0.001:
                print(f"{mp3.name} is silent, skipped")
                n += not cut
                continue
            for part in (steps(x, cut[0]) if cut else [trim(x)]):
                n += 1
                if f"{name}_{n}" in BAD:
                    continue
                save(soften(part, folder, name), OUT / folder / f"{name}_{n}.wav", db - SOFTEN[folder][3], bool(cut))
                print(f"{folder}/{name}_{n}.wav  {len(part) / RATE:.2f} s")

        for number, how in SOFT.get(name, {}).items():
            if f"{name}_{number}" not in BAD:
                save(soft_step(*how), OUT / folder / f"{name}_{number}.wav", db - SOFTEN[folder][3], True)
                print(f"{folder}/{name}_{number}.wav  soft")
    for note in OUT.glob("*/*.wav.import"):
        if not note.with_suffix("").exists():
            note.unlink()


main()
