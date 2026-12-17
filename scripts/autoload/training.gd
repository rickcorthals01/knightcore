extends Node
## Class training (Milestone 3): mentors, their lessons (one per mentor per in-game day; "same_day": no wait) and your rank.
## The lessons themselves are scenes in the class paths; they call complete() when done. A mentor
## opens once you've joined your class and finished the mentor before (and the story says so).
##   Training.lesson_ready("energyknight") -> the tracker shows "Lesson: EnergyKnight, Knight Hall"
##   Training.complete("energyknight", "parry")

signal changed
signal ranked_up(rank: String)

## Mentors per class, in order: id, name, where (a City place), lessons, and the rank finishing them gives.
const MENTORS := {
	GameState.PlayerClass.KNIGHT: [
		{"id": "energyknight", "name": "EnergyKnight", "where": "Knight Hall", "lessons": ["block", "parry", "dodge", "heavy"], "rank": "Squire"},
		{"id": "steve", "name": "Bossman Steve", "where": "Knight Hall", "lessons": ["guns", "ammo"], "same_day": true, "rank": "Sergeant"},
		{"id": "lance", "name": "Lance", "where": "Sparring field", "lessons": ["lancing", "courting"], "rank": "Knight-Errant"},
		{"id": "rollo", "name": "Rollo", "where": "Knight Hall", "lessons": ["drive"], "rank": "Knight-in-Waiting"},
	],
	GameState.PlayerClass.WIZARD: [
		{"id": "archibald", "name": "Archibald", "where": "Wizard Guild", "lessons": ["mana", "teleportation", "divination", "conjuration", "transfiguration"], "rank": "Wizard"},
	],
	GameState.PlayerClass.WITCH: [
		{"id": "esmerelda", "name": "Esmerelda", "where": "", "lessons": ["frenzy", "summoning", "corruption"], "rank": ""},
	],
}
## The rank you start a class at.
const FIRST_RANK := {
	GameState.PlayerClass.KNIGHT: "Trainee",
	GameState.PlayerClass.WIZARD: "Apprentice",
	GameState.PlayerClass.WITCH: "Initiate",
}
## Ranks the story gives (not lessons): flag -> rank, checked in this order (the last one set wins).
const STORY_RANKS := [
	["witch_maiden", "Maiden"],
	["witch_full", "Witch"],
	["knighted", "Knight"],
]
## The joining gift, by class: the hat. The hands item comes from a mentor's side quest.
const JOINING_GIFT := {
	GameState.PlayerClass.KNIGHT: "knight_helmet",
	GameState.PlayerClass.WIZARD: "wizard_hat",
	GameState.PlayerClass.WITCH: "witch_hat",
}

## Lesson ids done, as "mentor/lesson".
var done: Array = []
## mentor id -> the day of their last lesson.
var last_day: Dictionary = {}
## Mentors the story has opened (e.g. after the joining scene).
var opened: Array = []


func _ready() -> void:
	Clock.day_started.connect(func(_d: int) -> void: changed.emit())
	EventBus.player_class_changed.connect(func(_c: int) -> void: changed.emit())


func mentors() -> Array:
	return MENTORS.get(GameState.player_class, [])


func mentor(id: String) -> Dictionary:
	for list: Array in MENTORS.values():
		for m: Dictionary in list:
			if m.id == id:
				return m
	return {}


func lessons_done(id: String) -> int:
	var n := 0
	for l: String in mentor(id).get("lessons", []):
		if has_done(id, l):
			n += 1
	return n


func has_done(id: String, lesson: String) -> bool:
	return ("%s/%s" % [id, lesson]) in done


func mentor_finished(id: String) -> bool:
	var m := mentor(id)
	return not m.is_empty() and lessons_done(id) >= m.lessons.size()


## The mentor's next lesson id, or "" when there's none left.
func next_lesson(id: String) -> String:
	for l: String in mentor(id).get("lessons", []):
		if not has_done(id, l):
			return l
	return ""


## Their next lesson can happen now: your class's mentor, opened by the story, the mentor before
## finished, a lesson left, and none with them yet today (unless they teach it all in one day).
func lesson_ready(id: String) -> bool:
	if not id in opened or next_lesson(id) == "":
		return false
	if int(last_day.get(id, -1)) == Clock.day and not mentor(id).get("same_day", false):
		return false
	var list := mentors()
	for i in list.size():
		if list[i].id == id:
			return i == 0 or mentor_finished(list[i - 1].id)
	return false


## Mentors with a lesson ready now, in order.
func ready_mentors() -> Array:
	return mentors().filter(func(m: Dictionary) -> bool: return lesson_ready(m.id))


## The story opens a mentor (their lessons start showing up).
func open(id: String) -> void:
	if not id in opened:
		opened.append(id)
		changed.emit()


## A lesson scene calls this when it's done. Finishing a mentor can rank you up.
func complete(id: String, lesson: String) -> void:
	var key := "%s/%s" % [id, lesson]
	if key in done:
		return
	var before := rank()
	done.append(key)
	last_day[id] = Clock.day
	changed.emit()
	if rank() != before:
		ranked_up.emit(rank())


## Your rank: the story's ranks win, then the last mentor you finished, then your class's first rank.
func rank() -> String:
	var c := GameState.player_class
	if c == GameState.PlayerClass.NONE:
		return ""
	var r: String = FIRST_RANK.get(c, "")
	for m: Dictionary in mentors():
		if mentor_finished(m.id) and m.rank != "":
			r = m.rank
	for sr: Array in STORY_RANKS:
		if GameState.get_flag(sr[0]):
			r = sr[1]
	return r


## The tracker line for the first lesson that's ready, e.g. "Lesson: EnergyKnight, Knight Hall".
func lesson_text() -> String:
	var ready := ready_mentors()
	if ready.is_empty():
		return ""
	var m: Dictionary = ready[0]
	return "Lesson: %s, %s" % [m.name, m.where] if m.where != "" else "Lesson: %s" % m.name


## Where the first ready lesson is (a City place name), or "".
func lesson_place() -> String:
	var ready := ready_mentors()
	return String(ready[0].where) if not ready.is_empty() else ""


## The joining gift (the class hat). Returns its item id, or "" if you already have it.
func give_joining_gift() -> String:
	var item: String = JOINING_GIFT.get(GameState.player_class, "")
	if item == "" or Inventory.has(item) or item in Equipment.slots.values():
		return ""
	Inventory.add(item)
	return item


func reset() -> void:
	from_save_data({})


func to_save_data() -> Dictionary:
	return {"done": done, "last_day": last_day, "opened": opened}


func from_save_data(data: Dictionary) -> void:
	done = Array(data.get("done", []))
	opened = Array(data.get("opened", []))
	last_day = {}
	var saved: Dictionary = data.get("last_day", {})
	for id: String in saved:
		last_day[id] = int(saved[id])
	changed.emit()
