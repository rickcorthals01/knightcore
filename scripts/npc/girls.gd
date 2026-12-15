class_name Girls
extends RefCounted
## The City's girls you can date (2026-12-15): four types, three of each, all adults. Each type has a
## girl type (likes, needs, reactions), a shared conversation and two dates at City places.
## Where she stands: a City debug place (City.PLACES), beside where you'd arrive.

## type -> [{spot: City place, where, stage (Clock.Stage), cue}]
const DATES := {
	"good": [{"spot": "City", "where": "the King's statue", "stage": 3, "cue": "date_1"},
		{"spot": "City Inn", "where": "the City Inn", "stage": 4, "cue": "date_2"}],
	"rough": [{"spot": "Burgers", "where": "Burgers", "stage": 4, "cue": "date_1"},
		{"spot": "Nightclub", "where": "the Nightclub", "stage": 5, "cue": "date_2"}],
	"goth": [{"spot": "Potion Seller", "where": "the Potion Seller", "stage": 4, "cue": "date_1"},
		{"spot": "Shady district", "where": "the shady district", "stage": 5, "cue": "date_2"}],
	"smart": [{"spot": "Town Hall", "where": "the Town Hall", "stage": 3, "cue": "date_1"},
		{"spot": "Wizard Guild", "where": "the Wizard Guild", "stage": 4, "cue": "date_2"}],
}
## id -> [name, type, home (City place), look, top colour, legs colour]
const LIST := {
	"lily": ["Lily", "good", "City", {"hair": 4, "hair_color": 3, "face": 0}, Color(0.95, 0.75, 0.8), Color(0.85, 0.85, 0.9)],
	"poppy": ["Poppy", "good", "Burgers", {"hair": 3, "hair_color": 2, "face": 1}, Color(0.95, 0.85, 0.4), Color(0.4, 0.5, 0.75)],
	"clara": ["Clara", "good", "City Inn", {"hair": 2, "hair_color": 1, "face": 0}, Color(0.6, 0.8, 0.95), Color(0.9, 0.88, 0.8)],
	"ronnie": ["Ronnie", "rough", "Nightclub", {"hair": 6, "hair_color": 2, "face": 1}, Color(0.65, 0.1, 0.12), Color(0.12, 0.12, 0.14)],
	"max": ["Max", "rough", "Arms Shop", {"hair": 3, "hair_color": 0, "face": 1}, Color(0.15, 0.4, 0.3), Color(0.25, 0.22, 0.2)],
	"scarlet": ["Scarlet", "rough", "City gas station", {"hair": 4, "hair_color": 2, "face": 0}, Color(0.3, 0.3, 0.32), Color(0.2, 0.28, 0.45)],
	"raven": ["Raven", "goth", "Shady district", {"hair": 6, "hair_color": 0, "face": 0}, Color(0.1, 0.08, 0.12), Color(0.1, 0.1, 0.1)],
	"nyx": ["Nyx", "goth", "City night shop", {"hair": 4, "hair_color": 0, "face": 0}, Color(0.2, 0.08, 0.28), Color(0.08, 0.08, 0.1)],
	"luna": ["Luna", "goth", "Potion Seller", {"hair": 2, "hair_color": 5, "face": 0}, Color(0.12, 0.12, 0.16), Color(0.2, 0.1, 0.2)],
	"edith": ["Edith", "smart", "Town Hall", {"hair": 2, "hair_color": 1, "face": 0}, Color(0.45, 0.4, 0.32), Color(0.3, 0.28, 0.35)],
	"sophie": ["Sophie", "smart", "Wizard Guild", {"hair": 3, "hair_color": 3, "face": 1}, Color(0.3, 0.4, 0.55), Color(0.22, 0.22, 0.28)],
	"ada": ["Ada", "smart", "City Hospital", {"hair": 4, "hair_color": 0, "face": 1}, Color(0.85, 0.85, 0.8), Color(0.3, 0.35, 0.3)],
}
const ONE_LINERS := {"good": ["Hi!"], "rough": ["What?"], "goth": ["Ugh."], "smart": ["Hm?"]}
## Goths outside the City.
const OTHER_GOTHS := ["vex"]


static func type_of(id: String) -> String:
	return LIST[id][1] if LIST.has(id) else ("goth" if id in OTHER_GOTHS else "")


static func is_goth(id: String) -> bool:
	return type_of(id) == "goth"


static func dates_of(id: String) -> Array:
	return DATES[LIST[id][1]] if LIST.has(id) else []


static func make(id: String) -> NPC:
	var l: Array = LIST[id]
	var choice: Dictionary = (l[3] as Dictionary).duplicate()
	choice["body"] = 1
	var n := People.named(id, l[0], choice, l[4], l[5], "res://data/dialogue/girl_%s.dialogue" % l[1])
	n.girl_type = load("res://data/girl_types/%s.tres" % l[1])
	n.one_liners.assign(ONE_LINERS[l[1]])
	return n


## City people with a real (short) conversation: id -> [name, place, look, top, legs].
const CITIZENS := {
	"baker": ["Bernard", "Burgers", {"body": 0, "hair": 0, "beard": 2, "beard_color": 1, "face": 0}, Color(0.9, 0.88, 0.8), Color(0.4, 0.35, 0.3)],
	"fisherman": ["Old Finn", "City", {"body": 0, "hair": 2, "hair_color": 4, "beard": 1, "beard_color": 4, "face": 1}, Color(0.25, 0.4, 0.45), Color(0.3, 0.28, 0.2)],
	"priest": ["Sister Agnes", "City Inn", {"body": 1, "hair": 2, "hair_color": 4, "face": 0}, Color(0.15, 0.15, 0.18), Color(0.15, 0.15, 0.18)],
	"veteran": ["Sergeant Holt", "Arms Shop", {"body": 0, "hair": 1, "hair_color": 4, "beard": 2, "beard_color": 4, "face": 1}, Color(0.45, 0.2, 0.18), Color(0.25, 0.25, 0.28)],
	"mechanic": ["Dolly", "Workshop", {"body": 1, "hair": 3, "hair_color": 2, "face": 0}, Color(0.3, 0.42, 0.6), Color(0.3, 0.42, 0.6)],
	"gambler": ["Lucky Pete", "Gentleman's Club", {"body": 0, "hair": 1, "hair_color": 0, "beard": 1, "beard_color": 0, "face": 2}, Color(0.4, 0.15, 0.4), Color(0.15, 0.15, 0.15)],
	"doctor": ["Dr. Moss", "City Hospital", {"body": 0, "hair": 1, "hair_color": 4, "face": 0}, Color(0.92, 0.94, 0.95), Color(0.3, 0.32, 0.4)],
	"kid_at_heart": ["Wobbly Wendy", "Nightclub", {"body": 1, "hair": 4, "hair_color": 3, "face": 1}, Color(0.85, 0.5, 0.2), Color(0.35, 0.3, 0.5)],
}


static func citizen(id: String) -> NPC:
	var c: Array = CITIZENS[id]
	var n := People.named(id, c[0], c[2], c[3], c[4], "res://data/dialogue/citizen.dialogue")
	n.dialogue_cue = id
	return n


## A spot by a City place, in the City's own space: side -1 is where she stands, 1 is for dates.
static func spot(place: String, side: float) -> Vector3:
	for p: Array in City.PLACES:
		if p[0] == place:
			var look: Vector2 = p[2]
			var off := Vector2(-look.y, look.x) * 2.4 * side + look * 0.5
			return City.at3(p[1]) + Vector3(off.x, 0, off.y)
	return Vector3.ZERO
