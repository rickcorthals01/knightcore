extends Node
## Affection per datable NPC (0-100), and flirting: what you've learned about each girl
## and when you last flirted with her.

const MIN_AFFECTION := 0
const MAX_AFFECTION := 100
## Affection gained from a successful flirt.
const AFFECTION_PER_FLIRT := 10

## The ways you can flirt. Approach id -> what the button says.
const APPROACHES := {
	"compliment": "Compliment her looks",
	"flex": "Flex your muscles",
	"smoke": "Offer her a smoke",
	"magic": "Talk about magic",
}
## How a like reads once you've learned it: "Likes ...".
const LIKE_TEXT := {
	"compliment": "compliments",
	"flex": "muscles",
	"smoke": "smokers",
	"magic": "magic talk",
}

var affection: Dictionary = {}
## npc_id -> {"likes": [approach ids you've learned], "needs": [stat names you've learned]}
var known: Dictionary = {}
## npc_id -> the day a flirt with her last failed (no more flirting with her that day).
var last_flirt_day: Dictionary = {}

# --- Dating (Phase 20) ---------------------------------------------------------------------------

signal changed
signal date_missed(npc_id: String)
## Morning delivery: a girlfriend left you a packed lunch.
signal lunch_left(npc_id: String)

## From this much Affection you can ask her out.
const ASK_OUT_AT := 20
## At this much she asks to be your girlfriend.
const GIRLFRIEND_AT := 60
## From this much her last date can fade to black.
const FADE_AT := 80
const MISSED_DATE := -10
## Going on a date: this much Affection on top of what the date's talk gives.
const DATE_AFFECTION := 10
## Each girl's dates, in order. After the last one, dates stay at the last place.
## spot: the date spot the level knows; stage: when (Clock.Stage); cue: the scene in her dialogue.
const DATES := {
	"rosie": [
		{"spot": "park", "where": "the park", "stage": 3, "cue": "date_park"},
		{"spot": "terrace", "where": "MagicBurger", "stage": 4, "cue": "date_terrace"},
		{"spot": "tavern", "where": "the Tavern", "stage": 5, "cue": "date_tavern"},
	],
}
const NAMES := {"rosie": "Rosie"}

## npc_id -> how many dates you've been on.
var dates_done: Dictionary = {}
## npc_id -> {"day", "stage", "index"}: the date she's agreed to.
var date: Dictionary = {}
## npc_id -> the day you can't ask her out on (a missed date, or a date already had).
var no_ask_day: Dictionary = {}
## npc_ids of your girlfriends.
var girlfriends: Array = []
## Her Affection when the date started (for Smitten).
var _date_start: Dictionary = {}
## npc_id the next fade to black is with ("" for none); the level plays it when the talk ends.
var fade_with := ""


func _ready() -> void:
	Clock.stage_changed.connect(func(_s: int) -> void: _check_missed())
	Clock.day_started.connect(_on_day_started)


## Her next date (or her last one, again).
func next_date(npc_id: String) -> Dictionary:
	var list: Array = DATES.get(npc_id, [])
	if list.is_empty():
		return {}
	return list[next_date_index(npc_id)]


## Her dates in order; once you've been on them all, a random one each time (never the same twice
## in a row). Worked out from how many you've done, so it needs no save of its own.
func next_date_index(npc_id: String) -> int:
	return _date_index(npc_id, int(dates_done.get(npc_id, 0)))


func _date_index(npc_id: String, done: int) -> int:
	var n: int = DATES.get(npc_id, []).size()
	if n == 0:
		return -1
	if done < n:
		return done
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [npc_id, done])
	var i := rng.randi_range(0, n - 1)
	if n > 1 and i == _date_index(npc_id, done - 1):
		i = (i + 1) % n
	return i


## Been on every one of her dates: she's yours to flirt with (no more fails).
func all_dates_done(npc_id: String) -> bool:
	return DATES.has(npc_id) and int(dates_done.get(npc_id, 0)) >= DATES[npc_id].size()


## Whether "Ask her out" shows: enough Affection, no date set, not today again.
func can_ask_out(npc_id: String) -> bool:
	return DATES.has(npc_id) and get_affection(npc_id) >= ASK_OUT_AT and not date.has(npc_id) \
		and int(no_ask_day.get(npc_id, -1)) != Clock.day


## Too late today for her next date (its time of day has passed).
func too_late(npc_id: String) -> bool:
	return Clock.stage > int(next_date(npc_id).get("stage", 0))


func ask_out(npc_id: String) -> void:
	if not can_ask_out(npc_id) or too_late(npc_id):
		return
	var d := next_date(npc_id)
	date[npc_id] = {"day": Clock.day, "stage": int(d.stage), "index": next_date_index(npc_id)}
	changed.emit()


func has_date(npc_id: String) -> bool:
	return date.has(npc_id)


## The date is on right now (today, at its time of day).
func date_is_now(npc_id: String) -> bool:
	if not date.has(npc_id):
		return false
	var d: Dictionary = date[npc_id]
	return int(d.day) == Clock.day and int(d.stage) == Clock.stage


## Where her date is (a spot id the level knows), or "".
func date_spot(npc_id: String) -> String:
	if not date.has(npc_id):
		return ""
	return String(DATES[npc_id][int(date[npc_id].index)].spot)


func date_cue(npc_id: String) -> String:
	if not date.has(npc_id):
		return ""
	return String(DATES[npc_id][int(date[npc_id].index)].cue)


## The tracker line, e.g. "Date: Rosie, the park, afternoon".
func date_text() -> String:
	for npc_id: String in date:
		var d: Dictionary = DATES[npc_id][int(date[npc_id].index)]
		return "Date: %s, %s, %s" % [NAMES.get(npc_id, npc_id), d.where, Clock.stage_name(int(d.stage)).to_lower()]
	return ""


## Her conversation calls this when the date scene starts.
func start_date(npc_id: String) -> void:
	_date_start[npc_id] = get_affection(npc_id)


## Her conversation calls this at the end of the date scene. A date that went well gives Smitten.
func finish_date(npc_id: String) -> void:
	if not date.has(npc_id):
		return
	var gained := get_affection(npc_id) - int(_date_start.get(npc_id, get_affection(npc_id)))
	change_affection(npc_id, DATE_AFFECTION)
	date.erase(npc_id)
	_date_start.erase(npc_id)
	dates_done[npc_id] = int(dates_done.get(npc_id, 0)) + 1
	no_ask_day[npc_id] = Clock.day
	if gained + DATE_AFFECTION > 0:
		Buffs.add("smitten")
	changed.emit()


## A date whose time has passed: she's annoyed (−10 Affection) and won't go out again today.
func _check_missed() -> void:
	for npc_id: String in date.keys():
		var d: Dictionary = date[npc_id]
		if Clock.day > int(d.day) or Clock.stage > int(d.stage):
			date.erase(npc_id)
			change_affection(npc_id, MISSED_DATE)
			no_ask_day[npc_id] = Clock.day
			date_missed.emit(npc_id)
			changed.emit()


func wants_to_be_girlfriend(npc_id: String) -> bool:
	return get_affection(npc_id) >= GIRLFRIEND_AT and not npc_id in girlfriends


func is_girlfriend(npc_id: String) -> bool:
	return npc_id in girlfriends


func make_girlfriend(npc_id: String) -> void:
	if not npc_id in girlfriends:
		girlfriends.append(npc_id)
		changed.emit()


## Her conversation calls this to fade to black when the talk ends.
func fade_to_black(npc_id: String) -> void:
	fade_with = npc_id


func can_fade(npc_id: String) -> bool:
	return get_affection(npc_id) >= FADE_AT


## Every morning, each girlfriend leaves you a packed lunch.
func _on_day_started(_day: int) -> void:
	_check_missed()
	for npc_id: String in girlfriends:
		Inventory.add("packed_lunch")
		lunch_left.emit(npc_id)


func get_affection(npc_id: String) -> int:
	return int(affection.get(npc_id, 0))


func change_affection(npc_id: String, amount: int) -> void:
	affection[npc_id] = clampi(get_affection(npc_id) + amount, MIN_AFFECTION, MAX_AFFECTION)
	EventBus.affection_changed.emit(npc_id, get_affection(npc_id))


func can_flirt_today(npc_id: String) -> bool:
	return int(last_flirt_day.get(npc_id, -1)) != Clock.day


## Returns "" if you can try this approach, or why not.
func why_cant_use(approach: String) -> String:
	if approach == "smoke" and not Inventory.has("silk_road_smokes"):
		return "No smokes"
	return ""


## Flirts with a girl using one approach. It works if she likes the approach and you meet
## all her needs. A failed flirt teaches you one thing about her and gives the Rejected buff.
## Returns {"success": bool, "line": what she says, "learned": "Likes muscles" or ""}.
func flirt(npc_id: String, girl: GirlType, approach: String) -> Dictionary:
	if approach == "smoke":
		Inventory.remove("silk_road_smokes")  # She takes it either way.
	var liked := approach in girl.likes
	var unmet := unmet_needs(girl)
	var success := (liked and unmet.is_empty()) or all_dates_done(npc_id)
	var learned := ""
	if success:
		change_affection(npc_id, AFFECTION_PER_FLIRT)
	else:
		last_flirt_day[npc_id] = Clock.day  # a fail ends flirting with her for today; a success doesn't
		Buffs.add("failed_flirt")
		# Teach the reason it failed: a like if you picked wrong, otherwise a need you're short of.
		var k := _known(npc_id)
		if not liked:
			for like in girl.likes:
				if not like in k.likes:
					k.likes.append(like)
					learned = "Likes %s" % LIKE_TEXT.get(like, like)
					break
		if learned == "":
			for stat: String in unmet:
				if not stat in k.needs:
					k.needs.append(stat)
					learned = "Needs %s" % need_text(stat, girl.needs[stat])
					break
	return {"success": success, "line": girl.reaction(approach, success), "learned": learned}


## Her needs you don't meet right now (stat names).
func unmet_needs(girl: GirlType) -> Array[String]:
	var out: Array[String] = []
	for stat: String in girl.needs:
		if PlayerStats.get_stat(stat) < float(girl.needs[stat]):
			out.append(stat)
	return out


## What you've learned about her so far, as lines for the flirt menu.
func known_text(npc_id: String, girl: GirlType) -> PackedStringArray:
	var k := _known(npc_id)
	var out := PackedStringArray()
	for like: String in k.likes:
		out.append("Likes %s" % LIKE_TEXT.get(like, like))
	for stat: String in k.needs:
		out.append("Needs %s" % need_text(stat, girl.needs.get(stat, 0)))
	return out


func need_text(stat: String, minimum: Variant) -> String:
	return "%s %d+" % [ModifierText.label(stat), int(minimum)]


func _known(npc_id: String) -> Dictionary:
	if not known.has(npc_id):
		known[npc_id] = {"likes": [], "needs": []}
	return known[npc_id]


func to_save_data() -> Dictionary:
	return {"affection": affection, "known": known, "last_flirt_day": last_flirt_day, "dates_done": dates_done,
		"date": date, "no_ask_day": no_ask_day, "girlfriends": girlfriends}


func from_save_data(data: Dictionary) -> void:
	affection = {}
	var saved: Dictionary = data.get("affection", {})
	for npc_id: String in saved:
		affection[npc_id] = int(saved[npc_id])  # JSON stores numbers as floats.
	known = {}
	var saved_known: Dictionary = data.get("known", {})
	for npc_id: String in saved_known:
		var entry: Dictionary = saved_known[npc_id]
		known[npc_id] = {"likes": Array(entry.get("likes", [])), "needs": Array(entry.get("needs", []))}
	last_flirt_day = {}
	var saved_days: Dictionary = data.get("last_flirt_day", {})
	for npc_id: String in saved_days:
		last_flirt_day[npc_id] = int(saved_days[npc_id])
	dates_done = {}
	var saved_dates: Dictionary = data.get("dates_done", {})
	for npc_id: String in saved_dates:
		dates_done[npc_id] = int(saved_dates[npc_id])
	date = {}
	var saved_date: Dictionary = data.get("date", {})
	for npc_id: String in saved_date:
		var d: Dictionary = saved_date[npc_id]
		date[npc_id] = {"day": int(d.day), "stage": int(d.stage), "index": int(d.index)}
	no_ask_day = {}
	var saved_no: Dictionary = data.get("no_ask_day", {})
	for npc_id: String in saved_no:
		no_ask_day[npc_id] = int(saved_no[npc_id])
	girlfriends = Array(data.get("girlfriends", []))
	_date_start = {}
	fade_with = ""
	changed.emit()
