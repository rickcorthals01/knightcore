extends Node
## Saving and loading. Every save is a JSON file in user://saves/ with a small screenshot next
## to it (same name, .png). Manual saves are unlimited; autosaves keep the newest AUTOSAVES.
## A save holds every system's state (stats, gear, buffs, time, quests, affection...) plus the
## world: which level, where you are, and every car.
##
## Loading: the systems are restored, then the level is (re)loaded and calls apply_world() at the
## end of its _ready() to put you and the cars back.

signal saved(path: String)

## Tests point this somewhere else so they never touch your saves.
var save_dir: String = "user://saves/"
const AUTOSAVES := 3
## Autosaves on entering or leaving a building no closer than this many seconds apart.
const PLACE_AUTOSAVE_GAP := 30.0
const THUMB_SIZE := Vector2i(256, 144)
const QUICK_SLOT := "quicksave"
const FIRST_LEVEL := "res://scenes/levels/smalltowne.tscn"
const MAIN_MENU := "res://scenes/main_menu.tscn"

## The world part of the save being loaded, until the level applies it.
var pending_world: Dictionary = {}
## True from a load until the level has applied it (the story doesn't move you about then).
var just_loaded: bool = false

var _autosave_wanted: bool = false
var _autosave_reason: String = ""
var _place: String = ""
var _last_place_save: float = -1000.0
var _place_timer: float = 0.0
var _counter: int = 0


func _systems() -> Dictionary:
	return {
		"game_state": GameState,
		"clock": Clock,
		"inventory": Inventory,
		"quick_slots": QuickSlots,
		"equipment": Equipment,
		"buffs": Buffs,
		# Last, so its saved bars aren't cut short by maximums that gear and buffs raise.
		"player_stats": PlayerStats,
		"relationships": Relationships,
		"training": Training,
		"quests": QuestManager,
	}


# --- Listing -----------------------------------------------------------------------------------

## Every save, newest first: [{path, name, kind ("manual"/"auto"), saved_at (unix), text, thumb}].
func list_saves() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	DirAccess.make_dir_recursive_absolute(save_dir)
	for file: String in DirAccess.get_files_at(save_dir):
		if not file.ends_with(".json"):
			continue
		var path := save_dir + file
		var meta := _read_meta(path)
		if meta.is_empty():
			continue
		meta["path"] = path
		meta["thumb"] = path.trim_suffix(".json") + ".png"
		out.append(meta)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.saved_at) > float(b.saved_at))
	return out


func has_saves() -> bool:
	return not list_saves().is_empty()


func latest_save() -> String:
	var all := list_saves()
	return all[0].path if not all.is_empty() else ""


func _read_meta(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("meta"):
		return {}
	return parsed.meta


## A save's line in the Load list, e.g. "Day 3, Evening · Get a job, bum".
static func describe(meta: Dictionary) -> String:
	var when := "Day %d, %s" % [int(meta.get("day", 1)), Clock.stage_name(int(meta.get("stage", 1)))]
	var title := String(meta.get("title", ""))
	return when + ("  ·  " + title if title != "" else "")


static func date_text(meta: Dictionary) -> String:
	var t := Time.get_datetime_dict_from_unix_time(int(meta.get("saved_at", 0)) + _utc_offset())
	return "%04d-%02d-%02d %02d:%02d" % [t.year, t.month, t.day, t.hour, t.minute]


static func _utc_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


# --- Saving ------------------------------------------------------------------------------------

## Why you can't save right now ("" = you can): fights, conversations, sleeping, dying, menus
## that are busy, or driving fast.
func why_cant_save() -> String:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return "Nowhere to save"
	if FightRoom.is_open():
		return "Not in the fight room"
	if player.get("is_dead") or Sleeping.is_sleeping():
		return "Not now"
	if player.has_node("TalkUI") and player.get_node("TalkUI").is_talking():
		return "Not while talking"
	if in_fight(player):
		return "Not in a fight"
	var car: Variant = player.get("car")
	if car and absf(car.speed()) > 2.0:
		return "Not while driving"
	return ""


## Is anyone (or anything) fighting you nearby?
func in_fight(player: Node3D) -> bool:
	for f in get_tree().get_nodes_in_group("fighters"):
		if not f is Node3D or f.get("target") != player and not (f is Horse):
			continue
		if f.has_method("is_down") and f.is_down():
			continue
		if (f as Node3D).global_position.distance_to(player.global_position) < 30.0:
			return true
	return false


## Saves to a new slot (or over `path`). Returns the file path, or "" if it failed.
func save_to(path: String = "", kind: String = "manual") -> String:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	DirAccess.make_dir_recursive_absolute(save_dir)
	if path == "":
		_counter += 1
		path = save_dir + "%s_%d_%d.json" % [kind, Time.get_unix_time_from_system() * 1000.0, _counter]
	var data := {}
	var systems := _systems()
	for key: String in systems:
		data[key] = systems[key].to_save_data()
	var level := get_tree().current_scene
	var meta := {
		"kind": kind,
		"saved_at": Time.get_unix_time_from_system() + _counter * 0.0001,
		"day": Clock.day,
		"stage": Clock.stage,
		"title": QuestManager.story_title,
		"level": level.scene_file_path if level else "",
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return ""
	file.store_string(JSON.stringify({"meta": meta, "data": data, "world": _world_data(player)}, "\t"))
	file.close()
	_save_thumbnail(path.trim_suffix(".json") + ".png")
	saved.emit(path)
	return path


func _save_thumbnail(png_path: String) -> void:
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	img.resize(THUMB_SIZE.x, THUMB_SIZE.y, Image.INTERPOLATE_BILINEAR)
	img.save_png(png_path)


func delete_save(path: String) -> void:
	DirAccess.remove_absolute(path)
	var png := path.trim_suffix(".json") + ".png"
	if FileAccess.file_exists(png):
		DirAccess.remove_absolute(png)


## An autosave, as soon as it's allowed (not in a fight or a conversation). Keeps the newest 3.
func request_autosave(reason: String = "") -> void:
	_autosave_wanted = true
	_autosave_reason = reason


func autosave_now() -> String:
	_autosave_wanted = false
	var path := save_to("", "auto")
	var autos := list_saves().filter(func(m: Dictionary) -> bool: return m.kind == "auto")
	for i in range(AUTOSAVES, autos.size()):
		delete_save(autos[i].path)
	return path


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or get_tree().current_scene == null or just_loaded:
		return
	# Entering or leaving a building (or the town) asks for an autosave.
	_place_timer -= delta
	if _place_timer <= 0.0:
		_place_timer = 0.5
		var here := current_place(player)
		if here != _place:
			var first := _place == ""
			_place = here
			var now := Time.get_ticks_msec() / 1000.0
			if not first and now - _last_place_save > PLACE_AUTOSAVE_GAP:
				_last_place_save = now
				request_autosave("place")
	if _autosave_wanted and autosaves_on() and why_cant_save() == "" and not get_tree().paused and not UIManager.is_menu_open():
		autosave_now()


## Test scenes never autosave (so they don't fill your Load list).
func autosaves_on() -> bool:
	var level := get_tree().current_scene
	return level != null and level.scene_file_path != MAIN_MENU and not level.scene_file_path.begins_with("res://scenes/tests/") and not level.scene_file_path.begins_with("res://tools/")


## The building you're in (its name), or "outside".
func current_place(player: Node3D) -> String:
	for b in get_tree().get_nodes_in_group("buildings"):
		var size: Vector2 = b.get_meta("size", Vector2.ZERO)
		var l := (b as Node3D).to_local(player.global_position)
		if absf(l.x) < size.x * 0.5 and absf(l.z) < size.y * 0.5 and l.y < 12.0:
			return b.name
	return "outside"


func _world_data(player: Node3D) -> Dictionary:
	var world := {"city": City.LAYOUT}
	if player:
		var car: Variant = player.get("car")
		world["player"] = {
			"pos": _v(player.global_position if car == null else (car as Node3D).global_position + Vector3.UP),
			"yaw": player.global_rotation.y,
			"in_car": (car as Node).name if car else "",
		}
	var cars := []
	for c: Car in get_tree().get_nodes_in_group("cars"):
		cars.append({"name": c.name, "pos": _v(c.global_position), "yaw": c.global_rotation.y,
			"fuel": c.fuel, "health": c.health, "stolen": c.stolen, "upgrades": c.upgrades.duplicate(), "paint": c.paint.to_html(false), "in_town": c.is_inside_tree()})
	world["cars"] = cars
	return world


static func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _vec(a: Variant, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if a is Array and (a as Array).size() == 3:
		return Vector3(a[0], a[1], a[2])
	return fallback


# --- Loading -----------------------------------------------------------------------------------

## Loads a save: restores every system, then (re)loads its level. Returns false if it's unreadable.
func load_save(path: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("data"):
		push_error("Save file is unreadable: " + path)
		return false
	_restore_systems(parsed.data)
	pending_world = parsed.get("world", {})
	just_loaded = true
	_place = ""
	var level := String(parsed.get("meta", {}).get("level", ""))
	if level == "" or not ResourceLoader.exists(level):
		level = FIRST_LEVEL
	_close_all_menus()
	get_tree().paused = false
	get_tree().change_scene_to_file(level)
	return true


## The world behind the main menu (MenuWorld): as in the newest save, but with you at `at`, or a fresh
## one at sunset. Continue, Load and New game all restore the systems again.
func prepare_menu_world(at: Vector3) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(latest_save())) if has_saves() else null
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("data"):
		_restore_systems(parsed.data)
		pending_world = parsed.get("world", {})
	else:
		_restore_systems({})
		Clock.set_stage(Clock.Stage.EVENING)
		pending_world = {}
	GameState.set_flag("made_character", true)  # or the character creator opens
	pending_world["player"] = {"pos": _v(at), "yaw": 0.0, "in_car": ""}
	just_loaded = true
	_place = ""


func _restore_systems(data: Dictionary) -> void:
	var systems := _systems()
	for key: String in systems:
		systems[key].from_save_data(data.get(key, {}))


## Called by a level at the end of its _ready(): puts you and the cars where they were saved.
func apply_world(level: Node) -> void:
	if not just_loaded:
		return
	level.set_meta("loaded", true)
	var world := pending_world
	pending_world = {}
	# The City was laid out again (GDD §38): what you left inside the old one can't stay where it was.
	var old_city: bool = int(world.get("city", 1)) < City.LAYOUT
	var cars_by_name := {}
	for c: Car in level.get_tree().get_nodes_in_group("cars"):
		cars_by_name[String(c.name)] = c
	var moved := 0
	for entry: Dictionary in world.get("cars", []):
		var c: Car = cars_by_name.get(String(entry.get("name", "")))
		if c == null and String(entry.get("name", "")).begins_with("TakenCar"):
			c = TrafficCar.make_taken(level, String(entry.name), Color(String(entry.get("paint", "888888"))))
			cars_by_name[String(c.name)] = c
		if c == null:
			continue
		c.fuel = float(entry.get("fuel", 1.0))
		c.health = float(entry.get("health", 100.0))
		c.stolen = bool(entry.get("stolen", false))
		c.upgrades = {}
		for what: String in entry.get("upgrades", {}):
			c.upgrades[what] = int(entry.upgrades[what])
		if entry.has("paint") and c.paint.to_html(false) != String(entry.paint):
			c.repaint(Color(String(entry.paint)))
		var at := _vec(entry.get("pos"), c.global_position)
		if old_city and City.contains(at, 25.0):
			if String(c.name).begins_with("City"):
				continue  # it's in its own parking space already
			c.place(City.gate_spot(-4.0 - 5.0 * moved), City.yaw() + PI * 0.5)
			moved += 1
			continue
		c.place(at, float(entry.get("yaw", c.global_rotation.y)))
	var player := level.get_node_or_null("Player") as Node3D
	var p: Dictionary = world.get("player", {})
	if player and not p.is_empty():
		player.global_position = _vec(p.get("pos"), player.global_position)
		player.rotation.y = float(p.get("yaw", 0.0))
		if old_city and City.contains(player.global_position, 25.0):
			player.global_position = City.gate_spot(6.0) + Vector3(0, 0.6, 0)
			player.rotation.y = City.yaw() - PI * 0.5
		var in_car := String(p.get("in_car", ""))
		if in_car != "" and cars_by_name.has(in_car) and player.has_method("enter_car"):
			player.call_deferred("enter_car", cars_by_name[in_car])
	# Build the road region you saved in before anything can fall through it.
	var regions := level.get_node_or_null("Regions")
	if regions and regions.has_method("update_now"):
		regions.update_now()
	_finish_loading.call_deferred()


func _finish_loading() -> void:
	await get_tree().process_frame
	just_loaded = false


## A new game: every system back to how a new game starts, then the first level.
func new_game() -> void:
	_restore_systems({})
	Equipment.reset_to_starting_outfit()
	PlayerStats.recalculate()
	PlayerStats.refill()
	QuestManager.reset()
	pending_world = {}
	just_loaded = false
	_place = ""
	_close_all_menus()
	get_tree().paused = false
	get_tree().change_scene_to_file(FIRST_LEVEL)


func _close_all_menus() -> void:
	for m in UIManager._open.duplicate():
		UIManager.close_menu(m)


# --- The debug menu's quick save (one fixed slot) ---------------------------------------------

func save_game() -> bool:
	return save_to(quick_path(), "manual") != ""


## Restores the systems from the quick slot in place, without reloading the level (script tests).
func load_game() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(quick_path()))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("data"):
		return false
	_restore_systems(parsed.data)
	return true


func quick_path() -> String:
	return save_dir + QUICK_SLOT + ".json"
