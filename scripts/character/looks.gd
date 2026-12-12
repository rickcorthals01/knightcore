class_name Looks
extends RefCounted
## Character creator presets: body, hair, beard, colours and faces. Looks are plain dictionaries
## {"body", "hair", "hair_color", "beard", "beard_color", "skin"} for CharacterModel.set_look();
## a saved choice keeps indexes into the lists below.

const BODY := ["male", "female"]
const HAIR := ["none", "short", "long", "mohawk", "bob", "pigtails", "sleek"]
const HAIR_NAMES := ["Bald", "Short", "Long", "Mohawk", "Bob", "Pigtails", "Sleek"]
## The creator offers the first three (your body is male for now).
const PLAYER_HAIR_NAMES := ["Bald", "Short", "Long"]
## Hair the random townsfolk get, by body (indexes into HAIR).
const RANDOM_HAIR := {"male": [0, 1, 2], "female": [1, 2, 4, 6]}
## Styles taken out (2026-12-11: the punk ones looked bad). They stay in HAIR so saved indexes
## keep their meaning; anyone who had one gets this instead.
const RETIRED_HAIR := {"mohawk": "short", "pigtails": "short"}
const BEARD := ["none", "full", "goatee"]
const BEARD_NAMES := ["None", "Full", "Goatee"]
const COLORS := [Color(0.08, 0.06, 0.05), Color(0.3, 0.18, 0.09), Color(0.85, 0.7, 0.4),
	Color(0.7, 0.3, 0.1), Color(0.55, 0.55, 0.55), Color(0.92, 0.92, 0.9)]
const COLOR_NAMES := ["Black", "Brown", "Blonde", "Ginger", "Grey", "White"]
## Faces are skin tones for now. The female body's own skin is pale, so it gets warmer tints.
const FACES := [Color(1, 1, 1), Color(0.86, 0.72, 0.6), Color(0.6, 0.45, 0.36)]
const FEMALE_FACES := [Color(1, 1, 1), Color(1.12, 0.98, 0.86), Color(0.85, 0.66, 0.52)]
const FACE_NAMES := ["Face 1", "Face 2", "Face 3"]

## The saved choice: indexes into the lists above.
static func default_choice() -> Dictionary:
	return {"body": 0, "hair": 1, "hair_color": 1, "beard": 0, "beard_color": 1, "face": 0}


## Turns a saved choice into a look for CharacterModel.set_look().
static func from_choice(c: Dictionary) -> Dictionary:
	var body: String = BODY[int(c.get("body", 0)) % BODY.size()]
	var faces: Array = FEMALE_FACES if body == "female" else FACES
	return {
		"body": body,
		"hair": RETIRED_HAIR.get(HAIR[int(c.get("hair", 1)) % HAIR.size()], HAIR[int(c.get("hair", 1)) % HAIR.size()]),
		"hair_color": COLORS[int(c.get("hair_color", 1)) % COLORS.size()],
		"beard": BEARD[int(c.get("beard", 0)) % BEARD.size()],
		"beard_color": COLORS[int(c.get("beard_color", 1)) % COLORS.size()],
		"skin": faces[int(c.get("face", 0)) % faces.size()],
	}


## A random choice, for townsfolk. body: "male", "female", or "" for either.
static func random_choice(body: String = "") -> Dictionary:
	if body == "":
		body = BODY.pick_random()
	var female := body == "female"
	return {"body": BODY.find(body), "hair": RANDOM_HAIR[body].pick_random(), "hair_color": randi() % COLORS.size(),
		"beard": 0 if female else randi() % BEARD.size(), "beard_color": randi() % COLORS.size(),
		"face": randi() % FACES.size()}
