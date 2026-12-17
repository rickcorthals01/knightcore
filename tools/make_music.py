"""Makes the game's music with ElevenLabs (docs/SOUND.md). Costs about 900 credits a minute: ask first.

  python tools/make_music.py smalltowne   makes this track if it isn't there yet
  python tools/make_music.py smalltowne --loop   only makes the game's file again, free
  python tools/make_music.py              lists the tracks and the credits left

The original stays in assets/audio/originals; the game plays assets/audio/music/<name>.ogg, whose end is
blended into its start so it can go round. The key comes from .env (ELEVENLABS_API_KEY).
"""
import json, os, shutil, subprocess, sys, urllib.error, urllib.request
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/audio/music"
RAW = ROOT / "assets/audio/originals"
FFMPEG = shutil.which("ffmpeg") or str(Path.home() / "Downloads/ffmpeg-8.0.1-essentials_build/bin/ffmpeg.exe")
API = "https://api.elevenlabs.io/v1/"
DRY = " Dry close recording, no music, no background noise."

# name: (seconds, description). One at a time: music costs about 900 credits a minute.
STYLE = ("Dungeon synth, instrumental. Sounds like a 1990s fantasy demo tape recorded at home on one cheap old digital keyboard: "
    "simple lo-fi keyboard patches, tape hiss, slight wobble, lots of cellar echo, no modern production, no vocals. ")
TRACKS = {
    "smalltowne": (60, STYLE + "A cosy, safe little starter village in a crooked dark fairy tale. A clumsy, plinky harpsichord and a naive flute "
        "share one short, memorable, hummable tune over soft fake strings and a slow plodding bass. Minor key but warm, playful and a bit silly, "
        "slow to medium tempo, light hand drum. Steady from start to end so it can loop, no big intro, no climax."),
}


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
        return urllib.request.urlopen(req, timeout=600).read()
    except urllib.error.HTTPError as e:
        sys.exit(f"ElevenLabs said {e.code}: {e.read().decode(errors='replace')[:400]}")


def credits() -> None:
    s = json.loads(ask("user/subscription"))
    print(f"Plan {s['tier']}: {s['character_limit'] - s['character_count']} of {s['character_limit']} credits left")


def loop(name: str) -> None:
    """Silence off the ends, loudness evened out, and the last seconds laid over the first."""
    rate, blend = 48000, 4 * 48000
    raw = subprocess.run([FFMPEG, "-v", "error", "-i", str(RAW / f"music_{name}.mp3"), "-af", "dynaudnorm=f=1000:g=31:m=3:p=0.6",
                          "-f", "f32le", "-ac", "2", "-ar", str(rate), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).reshape(-1, 2)
    loud = np.sqrt((x[: len(x) // 4800 * 4800].reshape(-1, 9600) ** 2).mean(1))
    keep = np.flatnonzero(loud > loud.max() * 0.08)
    x = x[keep[0] * 4800:(keep[-1] + 1) * 4800]
    t = np.linspace(0, np.pi / 2, blend)[:, None]
    out = np.concatenate([x[:blend] * np.sin(t) + x[-blend:] * np.cos(t), x[blend:-blend]])
    out *= 0.8 / np.abs(out).max()
    to = OUT / f"{name}.ogg"
    to.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([FFMPEG, "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(rate), "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(to)],
                   input=out.astype(np.float32).tobytes(), check=True)
    print(to, f"{len(out) / rate:.1f} s")


def main() -> None:
    if len(sys.argv) < 2:
        print("Tracks:", ", ".join(TRACKS))
        return credits()
    name = sys.argv[1]
    to = RAW / f"music_{name}.mp3"
    if "--loop" in sys.argv:
        return loop(name)
    if to.exists():
        sys.exit(f"{to} is already there. Move it away to make a new one, or use --loop.")
    seconds, text = TRACKS[name]
    to.write_bytes(ask("music", {"prompt": text, "music_length_ms": seconds * 1000, "model_id": "music_v2_5", "force_instrumental": True}))
    loop(name)
    credits()


main()
