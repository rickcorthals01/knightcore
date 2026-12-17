"""Puts the radio's recordings (tools/make_voices.py say radio_energy) in the game. Free.

  python tools/install_radio_voices.py

Gives them the sound of a small car speaker, and writes when every line starts to scripts/road/radio_voices.gd.
A bit is found by its words: change a line in radio_lines.gd and it's only text again until it's recorded again.
"""
import json, re, shutil, subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "assets/audio/originals/voices/radio_energy"
OUT = ROOT / "assets/audio/radio"
FFMPEG = shutil.which("ffmpeg") or str(Path.home() / "Downloads/ffmpeg-8.0.1-essentials_build/bin/ffmpeg.exe")
SPEAKER = "highpass=f=350,highpass=f=350,lowpass=f=3800,lowpass=f=3800,loudnorm=I=-18:TP=-2"

OUT.mkdir(parents=True, exist_ok=True)
rows = []
for j in sorted(RAW.glob("*.json")):
    a = json.loads(j.read_text(encoding="utf-8"))
    lines, starts, note, fresh = [""], [], False, True
    for c, t in zip(a["characters"], a["character_start_times_seconds"]):
        if c == "[":
            note = True
        elif c == "]":
            note = False
        elif c == "\n" and not note:
            lines.append("")
            fresh = True
        elif not note:
            if fresh and c.strip():
                starts.append(round(t, 2))
                fresh = False
            lines[-1] += c
    lines = [re.sub(" +", " ", l).strip() for l in lines]
    assert len(lines) == len(starts), j.name
    starts[0] = 0.0
    subprocess.run([FFMPEG, "-v", "error", "-y", "-i", str(RAW / f"{j.stem}.mp3"), "-af", SPEAKER, "-ar", "44100", "-ac", "1",
                    "-c:a", "libvorbis", "-q:a", "4", str(OUT / f"{j.stem}.ogg")], check=True)
    rows.append(f"\t{json.dumps(' / '.join(lines), ensure_ascii=False)}: [{json.dumps(j.stem)}, {starts}],")
(ROOT / "scripts/road/radio_voices.gd").write_text(
    "class_name RadioVoices\nextends RefCounted\n## Made by tools/install_radio_voices.py: what's said -> [recording, when every line starts (seconds)].\n\n"
    "const VOICES := {\n" + "\n".join(rows) + "\n}\n\n\n"
    "## The recording of these lines, or an empty list.\nstatic func of(lines: Array) -> Array:\n\treturn VOICES.get(\" / \".join(PackedStringArray(lines)), [])\n",
    encoding="utf-8", newline="\n")
print(len(rows), "recordings")
