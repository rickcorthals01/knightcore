"""Characters' voices with ElevenLabs (docs/SOUND.md). Costs credits: ask first.

  python tools/make_voices.py                        the characters, and the credits left
  python tools/make_voices.py design energyknight    makes a few voices to choose from, each saying LINES

  python tools/make_voices.py save energyknight_4 EnergyKnight    keeps a choice in the account, under a name (free)
  python tools/make_voices.py say radio_energy        records the lines in SAY that aren't there yet

The choices go to assets/audio/originals/voices/<who>_<n>.mp3, and voices.json there keeps their ids: one that
is picked has to be saved before it can say anything else. Who has which saved voice: tools/voices.json.
The voices are made up from a description. Never copies of real people.
The key comes from .env (ELEVENLABS_API_KEY).
"""
import base64, json, os, sys, urllib.error, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/audio/originals/voices"
CAST = ROOT / "tools/voices.json"
API = "https://api.elevenlabs.io/v1/"

# who: how the voice sounds, and the lines it tries out. [notes] are acting directions; they aren't spoken.
PROFILES = {
    "energyknight": {
        # (1-3 were "bright, slightly nasal": too nerdy, so from 4 on he's deeper and rougher.)
        "voice": "A rugged, masculine man in his late thirties with a North American accent. Deep, chesty baritone with a little gravel, "
                 "strong and relaxed, like a handsome action hero who never takes anything seriously. Cocky swagger, a lazy smirk in "
                 "every line, dry sarcasm, perfect comic timing. Quick and playful, jumps from mock-heroic to rowdy and loud. "
                 "Warm underneath, a drinking buddy. Never nasal, never high-pitched, never geeky. "
                 "Natural and conversational, close to the microphone, clean studio recording.",
        "lines": [
            "[excited] WHOA. Rookie! You just fell out of the sky!",
            "[casually] Welcome to Isekailand. Happens all the time. [deadpan] Usually it's a truck.",
            "[mock serious] I'm EnergyKnight. My power comes from one thing, and one thing only. [whispers] Energy. Drinks.",
            "[smug] Hey there, wench. And you have the face of a... of a beautiful... [panicking] horse.",
            "[sarcastic] You can't live in a tavern for free. Well, I can. You can't. [cheerful] Get a job, bum.",
        ],
    },
}


# set: (who, {name: what they say}). Each is one recording; a new line is a pause and, on screen, the next text.
# The words are those in the game (here scripts/road/radio_lines.gd); only the [notes] and CAPITALS are added.
SAY = {
    "radio_energy": ("EnergyKnight", {
        "nobody": "[radio host voice] You're listening to Energy FM.\n[smug] I'm EnergyKnight. [deadpan] Nobody stopped me.",
        "caller": "[excited] First caller! Hello?\n[casually] It's me. [pleased with himself] Great show, me.",
        "traffic": "[energetic] Traffic report!\n[bored] There are cars. On the road. [loudly] Neeext!",
        "dating_2": "[smooth, confident] Dating tip number two.\n[matter-of-fact] Beat up her ex-boyfriend and his goons.\n[smug] Girls love it when you do that.",
        "wizard_2": "[exasperated] No, really. My rookie left the Knights\nto go join those dirty old men who cast spells.\n[pause] [curious, quieter] Can you conjure gold yet? If so, call me.",
        "caller_2": "[excited] Second caller! Hello?\n[sheepish] It's me again. [casually] I had a follow-up.",
        "weather": "[energetic] And now the weather.\n[deadpan] Haven't been outside today, so I wouldn't know.\n[loudly] Next!",
        "sponsor_drinks": "[smooth announcer] This hour is brought to you by energy drinks.\n[muttering] Whether they like it or not.",
        "sports": "[shouting] Sports! [out of breath] I ran here.\n[smug] I won.",
        "dating_1": "[smooth, confident] Dating tip of the day.\nNever compare her to a horse. [quickly, embarrassed] Long story.",
        "too_much": "[reading aloud] A listener asks: how much energy is too much?\n[offended] Security, remove this listener. [uncertain] Security?",
        "awake": "[wired] I've been awake for three days.\n[dreamy] I can see sounds. This next song looks beautiful.",
        "cooking": "[cheerful TV chef] Cooking with EnergyKnight!\n[matter-of-fact] Step one: open can. [proud] Dinner's ready.",
        "bathroom": "[confiding] The studio is my bathroom.\n[delighted] Great echo. [shouting] ECHO!",
        "quiz": "[game show host] Quiz time! Who's the best knight?\n[pause] [smug] Correct.",
        "sponsor_none": "[smooth announcer] A quick word from our sponsor.\n[deadpan] We have no sponsor. [pleading] Please sponsor us.",
        "greta_1": "[softly, nervous] Greta, if you're listening:\nI left my helmet at your place.",
        "greta_2": "[softly, nervous] Greta, if you're still listening:\n[whispers] Also my pants.",
        "heart": "[know-it-all] Fact: the human heart CAN beat faster.\n[twitchy] I checked.",
        "motivation": "[shouting] Motivation! Get up! Go!\n[calmly] Unless you're driving. Then stay seated.",
        "lost": "[news reader] Lost and found: one sword.\n[casually] If it's on fire, it's mine.",
        "bridge": "[news reader] News! The King opened a bridge today.\n[deadpan] Then he forgot why. Now, no one knows.",
        "pushups": "[energetic] Up next: one hour of push-ups.\nYou'll have to imagine them. [straining] One.",
        "off_button": "[shocked] I just learned radios have an off button.\n[pause] [threatening, quiet] Don't.",
        "good_night": "[warmly] Good night, Isekailand!\n[wired] Just kidding. I don't sleep.",
        "tavern": "[bragging] Last week my rookie and I beat four Templars!\nOf course, it was mostly me.\n[sighs] Okay. Mostly the rookie.",
        "club": "[proud] My rookie survived a night out with me!\nDoctors are confused. [grumbling] I had to pay for it all.",
        "toll_paid": "[news reader] Someone paid a goblin toll on the forest road!\n[confused] There's a toll? Since when?",
        "toll_broke": "[news reader] Two goblins called in, crying.\nSomebody drove through their toll.\n[trying not to laugh] Which was also their bed!",
        "snail": "[shouting] Big sports news! The snail made it across!\n[emotional] I cried. [casually] Then I ran a lap.",
        "knight": "[bursting with pride] My rookie is a real KNIGHT now!\nI taught them everything. [quickly] Except the good bits.\n[casually] Who's got the time?",
        "wizard": "[bitter] My rookie joined the wizards.\n[voice breaking] I'm not crying. It's an energy leak.",
        "boar": "[shouting] The giant boar is dead!\n[impressed] Somebody out there smells like a hero. [sniffs] Or boar.",
        "granny": "[fondly] Granny Smalltowne called in to say hello.\n[outraged] She called me thin. ME!",
    }),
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
        return urllib.request.urlopen(req, timeout=300).read()
    except urllib.error.HTTPError as e:
        sys.exit(f"ElevenLabs said {e.code}: {e.read().decode(errors='replace')[:600]}")


def credits() -> None:
    s = json.loads(ask("user/subscription"))
    print(f"Plan {s['tier']}: {s['character_limit'] - s['character_count']} of {s['character_limit']} credits left")


def design(who: str) -> None:
    p = PROFILES[who]
    got = json.loads(ask("text-to-voice/design", {"voice_description": p["voice"], "text": "\n\n".join(p["lines"]), "model_id": "eleven_ttv_v3"}))
    OUT.mkdir(parents=True, exist_ok=True)
    book = OUT / "voices.json"
    ids = json.loads(book.read_text()) if book.exists() else {}
    for v in got["previews"]:
        n = 1 + sum(k.startswith(who + "_") for k in ids)
        (OUT / f"{who}_{n}.mp3").write_bytes(base64.b64decode(v["audio_base_64"]))
        ids[f"{who}_{n}"] = v["generated_voice_id"]
        book.write_text(json.dumps(ids, indent=1))
        print(f"{who}_{n}.mp3  {v.get('duration_secs', 0):.1f} s")


def save(choice: str, name: str) -> None:
    cast = json.loads(CAST.read_text(encoding="utf-8")) if CAST.exists() else {}
    if name in cast:
        sys.exit(f"{name} already has a voice: {cast[name]['from']}")
    ids = json.loads((OUT / "voices.json").read_text())
    about = PROFILES[choice.rsplit("_", 1)[0]]["voice"]
    got = json.loads(ask("text-to-voice", {"voice_name": f"Knightcore {name}", "voice_description": about, "generated_voice_id": ids[choice]}))
    cast[name] = {"voice_id": got["voice_id"], "from": choice}
    CAST.write_text(json.dumps(cast, indent=1) + "\n", encoding="utf-8")
    print(f"{name}: {choice}, saved")


def say(what: str) -> None:
    who, lines = SAY[what]
    voice = json.loads(CAST.read_text(encoding="utf-8"))[who]["voice_id"]
    to = OUT / what
    to.mkdir(parents=True, exist_ok=True)
    for name, text in lines.items():
        if (to / f"{name}.mp3").exists():
            continue
        got = json.loads(ask(f"text-to-speech/{voice}/with-timestamps?output_format=mp3_44100_128",
                             {"text": text, "model_id": "eleven_v3", "voice_settings": {"stability": 0.5}}))
        (to / f"{name}.mp3").write_bytes(base64.b64decode(got["audio_base64"]))
        # When every letter is spoken, to show the text along with the voice.
        (to / f"{name}.json").write_text(json.dumps(got.get("alignment")), encoding="utf-8")
        print(f"{what}/{name}.mp3")


def main() -> None:
    if sys.argv[1:2] == ["design"]:
        design(sys.argv[2])
    elif sys.argv[1:2] == ["save"]:
        save(sys.argv[2], sys.argv[3])
    elif sys.argv[1:2] == ["say"]:
        say(sys.argv[2])
    else:
        print("Characters:", ", ".join(PROFILES))
    credits()


main()
