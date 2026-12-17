class_name HubQuests
extends RefCounted
## The quest hubs' boards (GDD §36): three quests a day per hub, one taken at a time, as often as they come
## up. Also what animals drop when you beat them, and how many you've beaten (the lodge's trophy wall).
## Everything is kept in GameState's flags, so it's saved with the rest.

## Per hub: its name, and all of its quests. kinds: what you beat. item: what you bring instead.
## at: map point of the place, for the marker.
const HUBS := {
	"lodge": {"name": "Hunters Lodge", "quests": [
		{"id": "boars_8", "title": "Beat 8 boars", "kinds": ["boar", "tusker"], "count": 8, "pay": 45, "at": Vector2(124, 250)},
		{"id": "boars_12", "title": "Beat 12 boars", "kinds": ["boar", "tusker"], "count": 12, "pay": 75, "at": Vector2(278, 238)},
		{"id": "wolves_5", "title": "Beat 5 wolves", "kinds": ["wolf"], "count": 5, "pay": 50, "at": Vector2(72, 54)},
		{"id": "tuskers_3", "title": "Beat 3 tuskers", "kinds": ["tusker"], "count": 3, "pay": 80, "at": Vector2(318, 56)},
		{"id": "deer_2", "title": "Beat 2 deer", "kinds": ["deer"], "count": 2, "pay": 40, "at": Vector2(338, 176)},
		{"id": "pelts_5", "title": "Bring 5 boar pelts", "item": "boar_pelt", "count": 5, "pay": 70, "at": Vector2(124, 250)},
		{"id": "wolf_pelts_4", "title": "Bring 4 wolf pelts", "item": "wolf_pelt", "count": 4, "pay": 85, "at": Vector2(72, 54)},
	]},
	"well": {"name": "Mana Well", "quests": [
		{"id": "small_6", "title": "Beat 6 small elementals", "kinds": ["puddle"], "count": 6, "pay": 50, "at": Vector2(84, 92)},
		{"id": "elementals_6", "title": "Beat 6 water elementals", "kinds": ["elemental", "big_elemental"], "count": 6, "pay": 80, "at": Vector2(286, 84)},
		{"id": "elementals_12", "title": "Beat 12 elementals of any size", "kinds": ["puddle", "elemental", "big_elemental"], "count": 12, "pay": 110, "at": Vector2(84, 92)},
		{"id": "big_2", "title": "Beat 2 big water elementals", "kinds": ["big_elemental"], "count": 2, "pay": 100, "at": Vector2(292, 220)},
		{"id": "well_boars_8", "title": "Beat 8 boars", "kinds": ["boar", "tusker"], "count": 8, "pay": 50, "at": Vector2(112, 240)},
		{"id": "drops_6", "title": "Bring 6 mana drops", "item": "mana_drop", "count": 6, "pay": 80, "at": Vector2(84, 92)},
	]},
}
const A_DAY := 3
## Finished quests until the hub sells you better things (flags <hub>_regular and <hub>_friend).
const REGULAR := 5
const FRIEND := 15
## What an animal leaves: [item, how many, chance].
const DROPS := {
	"boar": [["boar_pelt", 1, 1.0], ["boar_tusk", 1, 0.5]],
	"tusker": [["boar_pelt", 2, 1.0], ["big_tusk", 1, 1.0]],
	"wolf": [["wolf_pelt", 1, 1.0]],
	"deer": [["deer_pelt", 1, 1.0]],
	"puddle": [["mana_drop", 1, 1.0]],
	"elemental": [["mana_drop", 2, 1.0]],
	"big_elemental": [["mana_drop", 2, 1.0], ["big_mana_drop", 1, 1.0]],
}


static func _state(hub: String) -> Dictionary:
	var key := "hub_" + hub
	if not GameState.flags.get(key) is Dictionary:
		GameState.flags[key] = {"finished": 0, "taken": "", "n": 0, "day": 0, "done": []}
	return GameState.flags[key]


static func quest(hub: String, id: String) -> Dictionary:
	for q: Dictionary in HUBS[hub].quests:
		if q.id == id:
			return q
	return {}


## Today's quests on the board (without the ones you've done today).
static func offers(hub: String) -> Array:
	var s := _state(hub)
	if int(s.day) != Clock.day:
		s.day = Clock.day
		s.done = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d" % [hub, Clock.day])
	var all: Array = (HUBS[hub].quests as Array).duplicate()
	var out: Array = []
	while out.size() < A_DAY:
		out.append(all.pop_at(rng.randi() % all.size()))
	return out.filter(func(q: Dictionary) -> bool: return not q.id in s.done)


## The quest you've taken here ({} = none).
static func taken(hub: String) -> Dictionary:
	return quest(hub, _state(hub).taken)


static func take(hub: String, id: String) -> void:
	if not taken(hub).is_empty():
		return
	var s := _state(hub)
	s.taken = id
	s.n = 0
	show_all()


static func quit(hub: String) -> void:
	_state(hub).taken = ""
	show_all()


static func progress(hub: String) -> int:
	var q := taken(hub)
	if q.is_empty():
		return 0
	var n: int = Inventory.count(q.item) if q.has("item") else int(_state(hub).n)
	return mini(n, int(q.count))


static func is_done(hub: String) -> bool:
	var q := taken(hub)
	return not q.is_empty() and progress(hub) >= int(q.count)


static func finished(hub: String) -> int:
	return int(_state(hub).finished)


## At the board: get paid. Returns the silver (0 = it isn't done).
static func hand_in(hub: String) -> int:
	if not is_done(hub):
		return 0
	var q := taken(hub)
	if q.has("item"):
		Inventory.remove(q.item, int(q.count))
	var s := _state(hub)
	s.taken = ""
	(s.done as Array).append(q.id)
	s.finished = int(s.finished) + 1
	if int(s.finished) >= REGULAR:
		GameState.set_flag(hub + "_regular")
	if int(s.finished) >= FRIEND:
		GameState.set_flag(hub + "_friend")
	show_all()
	return PlayerStats.earn_reward(int(q.pay))


## How many of this animal you've beaten.
static func beaten_count(kind: String) -> int:
	var all: Variant = GameState.flags.get("beaten")
	return int((all as Dictionary).get(kind, 0)) if all is Dictionary else 0


## You beat an animal (NPC tells us): it counts, and you get what it leaves.
static func beaten(kind: String, player: Node) -> void:
	if not GameState.flags.get("beaten") is Dictionary:
		GameState.flags["beaten"] = {}
	GameState.flags["beaten"][kind] = beaten_count(kind) + 1
	for hub: String in HUBS:
		var q := taken(hub)
		if not q.is_empty() and kind in q.get("kinds", []):
			_state(hub).n = mini(int(_state(hub).n) + 1, int(q.count))
	var got: PackedStringArray = []
	for d: Array in DROPS.get(kind, []):
		if randf() < float(d[2]):
			Inventory.add(d[0], d[1])
			got.append("+%d %s" % [d[1], Database.get_item(d[0]).display_name])
	if not got.is_empty() and player and player.has_node("HUD"):
		player.get_node("HUD").notify(", ".join(got))
	show_all()


## The line and the marker on screen for every quest you've taken (RegionStreamer keeps it up to date).
static func show_all() -> void:
	for hub: String in HUBS:
		var lines: Array[String] = []
		var at: Array[Vector3] = []
		var q := taken(hub)
		if not q.is_empty():
			if is_done(hub):
				lines.append("Hand in at the %s" % HUBS[hub].name)
				at.append(_spot(hub, HuntersLodge.BOARD if hub == "lodge" else ManaWell.BOARD))
			else:
				lines.append("%s %d/%d" % [q.title, progress(hub), q.count])
				at.append(_spot(hub, q.at))
		QuestManager.set_quest("hub_" + hub, lines, at)


static func _spot(hub: String, p: Vector2) -> Vector3:
	return (HuntersLodge.get_land() if hub == "lodge" else ManaWell.get_land()).frame * Vector3(p.x, 1.0, p.y)
