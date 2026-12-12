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
## npc_id -> the day you last flirted with her (one flirt per girl per day).
var last_flirt_day: Dictionary = {}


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
	last_flirt_day[npc_id] = Clock.day
	if approach == "smoke":
		Inventory.remove("silk_road_smokes")  # She takes it either way.
	var liked := approach in girl.likes
	var unmet := unmet_needs(girl)
	var success := liked and unmet.is_empty()
	var learned := ""
	if success:
		change_affection(npc_id, AFFECTION_PER_FLIRT)
	else:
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
	return {"affection": affection, "known": known, "last_flirt_day": last_flirt_day}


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
