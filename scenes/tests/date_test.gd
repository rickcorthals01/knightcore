extends Node
## Dating Rosie (Phase 20): flirting, asking her out, the three dates, a missed date, girlfriend,
## the packed lunch and the fade to black. Runs headless:
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/date_test.tscn

var _fails := 0
var _town: Node3D
var _player: Player
var _talk: TalkUI
var _hud: Node
var _rosie: NPC
var _dates: DateDirector


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f: String in StoryDirector.STORY_FLAGS:
		GameState.flags.erase(f)
	GameState.set_flag("made_character", true)
	GameState.set_flag("beat", 14)  # the story has nothing to do: dates only
	GameState.set_flag("rosie_stood_up", false)
	QuestManager.reset()
	Relationships.from_save_data({})
	Buffs.clear()
	Inventory.remove("packed_lunch", Inventory.count("packed_lunch"))
	Clock.day = 1
	Clock.set_stage(Clock.Stage.MORNING)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(preload("res://scenes/tests/auto_talk.gd").new())
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_talk = _player.get_node("TalkUI")
	_hud = _player.get_node("HUD")
	_rosie = _town.get_node("Rosie")
	_dates = _town.get_node("Dates")
	await _frames(10)
	_check("Rosie has a cottage", _town.has_node("RosieCottage") and _town.get_node("RosieCottage").has_node("RosieBed"))
	await _flirting()
	await _first_date()
	await _missed_date()
	await _second_date()
	await _girlfriend()
	await _third_date()
	_saving()
	await _after_all_dates()
	await _knight_dates()
	print("ALL PASSED" if _fails == 0 else "FAILED", ": %d failure(s)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _flirting() -> void:
	await _open_talk()
	_check("no Ask her out at 0 Affection", not "Ask her out" in _choice_labels())
	await _finish_talk([3])
	# Needs Charisma 3: three smokes.
	for i in 3:
		Buffs.add("silk_road_smokes")
	await _open_talk()
	await _finish_talk([1, 0, 2])  # Flirt, Compliment her looks, Leave
	_check("a compliment with Charisma 3 works (+10)", Relationships.get_affection("rosie") == 10)
	Relationships.change_affection("rosie", 10)


func _first_date() -> void:
	await _open_talk()
	_check("at 20 Affection you can ask her out", "Ask her out" in _choice_labels())
	await _finish_talk([2])
	_check("a date: the park, this afternoon", Relationships.has_date("rosie") and Relationships.date_spot("rosie") == "park")
	await _frames(3)
	_check("  it's on the tracker", _tracker().date_text() == "Date: Rosie, the park, afternoon")
	_check("  with a marker on the bench", QuestManager.marker() != null and (QuestManager.marker() as Vector3).distance_to(_dates.spots.park[0]) < 0.5)
	await _open_talk()
	_check("  one date at a time", not "Ask her out" in _choice_labels())
	await _finish_talk([3])
	Clock.set_stage(Clock.Stage.AFTERNOON)
	_player.global_position = Vector3(-7.6, 0.3, 36.0)
	await _frames(5)
	_check("afternoon: she waits by the bench", await _until(func() -> bool: return _at(_dates.spots.park[0]), 8.0))
	_player.global_position = _dates.spots.park[0] + Vector3(0, 0.3, 2.0)
	_check("walk up to her and the date starts", await _until(func() -> bool: return _talk.is_talking(), 3.0))
	var before := Relationships.get_affection("rosie")
	await _finish_talk([0, 0])  # the wizard story, cats
	_check("good answers +15, and the date +10", Relationships.get_affection("rosie") == before + 25)
	_check("  Smitten (+15 max Mana)", Buffs.has("smitten"))
	_check("  date done, off the tracker", Relationships.dates_done.get("rosie", 0) == 1 and _tracker().date_text() == "")
	_check("  no second date today", not Relationships.can_ask_out("rosie"))


func _missed_date() -> void:
	Clock.skip_stages(Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING)
	_check("next morning: ask her again", Relationships.can_ask_out("rosie"))
	await _open_talk()
	await _finish_talk([2])
	_check("date two: MagicBurger, this evening", Relationships.date_spot("rosie") == "terrace")
	var before := Relationships.get_affection("rosie")
	Clock.set_stage(Clock.Stage.NIGHT)
	await _frames(3)
	_check("miss it: -10 Affection", Relationships.get_affection("rosie") == before - 10 and not Relationships.has_date("rosie"))
	_check("  the HUD says so", _hud.notice_text() == "Missed your date with Rosie")
	_check("  and no asking again today", not Relationships.can_ask_out("rosie"))
	_player.global_position = _rosie.global_position + Vector3(0, 0.3, 1.5)
	await _open_talk()
	_check("  she's annoyed", _talk._text.text.contains("NOW you show up"))
	await _finish_talk([3])


func _second_date() -> void:
	Clock.skip_stages(Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING)
	await _open_talk()
	await _finish_talk([2])
	_check("too late isn't a thing in the morning", Relationships.has_date("rosie"))
	Clock.set_stage(Clock.Stage.EVENING)
	_player.global_position = _dates.spots.terrace[0] + Vector3(0, 0.3, 6.0)
	_check("evening: she's on the MagicBurger terrace", await _until(func() -> bool: return _at(_dates.spots.terrace[0]), 20.0))
	_player.global_position = _dates.spots.terrace[0] + Vector3(0, 0.3, 2.0)
	_check("the date starts", await _until(func() -> bool: return _talk.is_talking(), 3.0))
	var before := Relationships.get_affection("rosie")
	await _finish_talk([0, 0])  # the floating fry, the City
	_check("good answers +20, and the date +10", Relationships.get_affection("rosie") == before + 30)


func _girlfriend() -> void:
	Relationships.change_affection("rosie", 60 - Relationships.get_affection("rosie"))
	Clock.skip_stages(Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING)
	_player.global_position = _rosie.global_position + Vector3(0, 0.3, 1.5)
	await _open_talk()
	_check("at 60 she asks you to be hers", _talk._text.text.contains("Will you be my"))
	await _finish_talk([0, 3])
	_check("yes: she's your girlfriend", Relationships.is_girlfriend("rosie"))
	var lunches := Inventory.count("packed_lunch")
	Clock.skip_stages(Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING)
	_check("next morning: a packed lunch", Inventory.count("packed_lunch") == lunches + 1)
	_check("  the HUD says so", _hud.notice_text() == "Rosie left you a packed lunch")


func _third_date() -> void:
	Relationships.change_affection("rosie", 75 - Relationships.get_affection("rosie"))
	_player.global_position = _rosie.global_position + Vector3(0, 0.3, 1.5)
	await _open_talk()
	await _finish_talk([2])
	_check("date three: the Tavern, tonight", Relationships.date_spot("rosie") == "tavern")
	Clock.set_stage(Clock.Stage.NIGHT)
	_player.global_position = _dates.spots.tavern[0] + Vector3(0, 0.3, 0) + (_town.get_node("Tavern") as Node3D).global_basis.z * 6.0
	_check("night: she's in the Tavern", await _until(func() -> bool: return _at(_dates.spots.tavern[0]), 20.0))
	_player.global_position = _dates.spots.tavern[0] + Vector3(0, 0.3, 0) + (_town.get_node("Tavern") as Node3D).global_basis.z * 2.0
	_check("the date starts", await _until(func() -> bool: return _talk.is_talking(), 3.0))
	var day := Clock.day
	PlayerStats.use_energy(150.0)
	await _finish_talk([0, 0])  # dance, walk her home
	_check("80+: walk her home, fade to black", Relationships.get_affection("rosie") >= 80)
	_check("  you wake up at her cottage the next morning", await _until(func() -> bool: return _talk.is_talking(), 8.0)
		and Clock.day == day + 1 and Clock.stage == Clock.Stage.MORNING
		and _player.global_position.distance_to(_dates.spots.cottage_you[0]) < 2.0)
	_check("  she says good morning", _talk._text.text.contains("sleepyhead"))
	await _finish_talk()
	_check("  Smitten and full Energy", Buffs.has("smitten") and PlayerStats.energy >= PlayerStats.max_energy - 1.0)
	_check("  and a packed lunch", Inventory.count("packed_lunch") >= 2)
	Clock.set_stage(Clock.Stage.MIDDAY)
	_player.global_position = Vector3(-8, 0.3, 20)
	_check("later she's back in the park", await _until(func() -> bool: return _at(_dates.spots.home[0]), 30.0))


func _saving() -> void:
	var data := Relationships.to_save_data()
	var copy: Dictionary = JSON.parse_string(JSON.stringify(data))
	Relationships.from_save_data({})
	Relationships.from_save_data(copy)
	_check("saving keeps dates, girlfriend and Affection", Relationships.is_girlfriend("rosie")
		and Relationships.dates_done.get("rosie", 0) == 3 and Relationships.get_affection("rosie") >= 80)


## Phase 23 feedback: after all three dates you can keep asking her out (a random one each time),
## flirting with her never fails, and her Affection shows in the talk window.
func _after_all_dates() -> void:
	_check("all her dates done", Relationships.all_dates_done("rosie"))
	Buffs.clear()  # no Charisma at all
	Relationships.change_affection("rosie", 50 - Relationships.get_affection("rosie"))
	var girl: GirlType = _rosie.girl_type
	var r := Relationships.flirt("rosie", girl, "flex")
	_check("flirting can't fail now (flex, no Charisma)", r.success and Relationships.get_affection("rosie") == 60)
	_player.global_position = _rosie.global_position + Vector3(0, 0.3, 1.5)
	await _open_talk()
	_check("talking to her: the pink Affection bar", _talk.love_shown() and is_equal_approx(_talk.love_value(), 60.0))
	await _finish_talk([3])
	var spots := []
	for i in 6:
		Clock.skip_stages(Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING)
		Relationships.change_affection("rosie", 50 - Relationships.get_affection("rosie"))
		if not Relationships.can_ask_out("rosie"):
			_check("day %d: can ask her out again" % i, false)
			break
		Relationships.ask_out("rosie")
		spots.append(Relationships.date_spot("rosie"))
		Relationships.start_date("rosie")
		Relationships.finish_date("rosie")
	var repeats := 0
	for i in range(1, spots.size()):
		if spots[i] == spots[i - 1]:
			repeats += 1
	var kinds := {}
	for s: String in spots:
		kinds[s] = true
	_check("six more dates, mixed up (%s)" % [spots], spots.size() == 6 and repeats == 0 and kinds.size() >= 2)
	_check("  each one +10 Affection", Relationships.get_affection("rosie") == 60)


## Knight dates (Phase 24): a joust, a ride and a duel, for a Knight after Lance's courting lesson.
func _knight_dates() -> void:
	var morning := func() -> void:
		Clock.skip_stages(Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING)
		Relationships.change_affection("rosie", 40 - Relationships.get_affection("rosie"))
	morning.call()
	GameState.set_player_class(GameState.PlayerClass.NONE)
	await _open_talk()
	_check("not a Knight: no Knight date", not "Ask her out on a Knight date" in _choice_labels())
	await _finish_talk([_choice_labels().size() - 1])
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	Training.done.append("lance/courting")
	var kinds := []
	var car := Car.new()
	car.name = "TestKnightCar"
	car.knight = true
	_town.add_child(car)
	car.place(Vector3(20, 0.4, 40), 0.0)
	for kind: String in ["joust", "ride", "duel"]:
		await _open_talk()
		var labels := _choice_labels()
		_check("%s: a Knight can ask her on a Knight date" % kind, "Ask her out on a Knight date" in labels)
		await _finish_talk([labels.find("Ask her out on a Knight date")])
		_check("  she picks the %s" % kind, Relationships.knight_date_kind("rosie") == kind)
		var spot: Array = _dates.spots[Relationships.date_spot("rosie")]
		Clock.set_stage(int(Relationships.KNIGHT_DATES[Relationships.knight_dates_done % 3].stage))
		await _until(func() -> bool: return _at(spot[0]), 30.0)
		_check("  she's at the date spot", _at(spot[0]))
		var before := Relationships.get_affection("rosie")
		_player.global_position = _rosie.global_position + Vector3(0, 0.3, 1.5)
		await _until(func() -> bool: return _talk.is_talking(), 4.0)
		await _finish_talk()
		_check("  then the %s starts (%s)" % [kind, Relationships.date_text()], _dates.activity == kind and Relationships.date_text() != "")
		match kind:
			"joust":
				for jd: Node in get_tree().get_nodes_in_group("joust_dummies"):
					if (jd as Node3D).global_position.distance_to(_rosie.global_position) < 60.0:
						jd.joust(Vector3.FORWARD)
						await _frames(2)
			"ride":
				_check("  she gets in (out of sight)", not _rosie.visible)
				car.interact(_player)
				await _frames(3)
				for i in 140:
					car.place(Vector3(20, 0.4, 40) + Vector3(0, 0, (i % 40) * 4.5), 0.0)
					await get_tree().physics_frame
				_check("  drove her 600 m (%s)" % Relationships.date_text(), Relationships.date_text().ends_with("let her out"))
				_player.exit_car()
			"duel":
				var templar: NPC = _dates._templar
				_check("  a Templar shows up", is_instance_valid(templar) and templar.team == "templars")
				await _until(func() -> bool: return not templar.is_down() and templar.is_inside_tree(), 2.0)
				while is_instance_valid(templar) and templar.state != NPC.State.DEAD:
					templar.take_hit(Hit.make(999.0, Vector3(0, 1, 2), _player, "fist"))
					await _frames(10)
		await _until(func() -> bool: return _talk.is_talking(), 6.0)
		_check("  done: she talks", _talk.is_talking())
		await _finish_talk()
		_check("  +20 Affection and more (%d -> %d)" % [before, Relationships.get_affection("rosie")], Relationships.get_affection("rosie") >= before + 20 and not Relationships.has_date("rosie"))
		kinds.append(kind)
		morning.call()
	_check("Knight dates don't count as her dates", Relationships.knight_dates_done == 3)
	car.queue_free()
	GameState.set_player_class(GameState.PlayerClass.NONE)
	Training.done.erase("lance/courting")

# --- Helpers -------------------------------------------------------------------------------------

func _at(spot: Vector3) -> bool:
	return Vector2(_rosie.global_position.x - spot.x, _rosie.global_position.z - spot.z).length() < 1.5


func _open_talk() -> void:
	_player.global_position = _rosie.global_position + Vector3(0, 0.3, 1.5)
	_talk.talk_to(_rosie)
	await _until(func() -> bool: return _talk._choosing or not _talk.is_talking(), 5.0)
	for i in 60:
		if _talk._choosing or not _talk.is_talking():
			break
		if _talk._text.is_typing:
			_talk._text.skip_typing()
		elif _talk._waiting_to_advance:
			_talk._advance.emit()
		await _frames(1)
	await _frames(2)


func _choice_labels() -> Array:
	var out := []
	for b: Node in _talk._choices.get_children():
		if b is Button:
			out.append((b as Button).text.get_slice(".  ", 1))
	return out


func _tracker() -> QuestTracker:
	return _hud.find_children("QuestTracker", "", true, false)[0]


func _finish_talk(picks: Array = []) -> void:
	var give_up := Time.get_ticks_msec() + 30000
	var i := 0
	while _talk.is_talking() and Time.get_ticks_msec() < give_up:
		if _talk._choosing:
			var pick: int = picks[i] if i < picks.size() else 0
			i += 1
			await _frames(1)
			_talk._chosen.emit(mini(pick, _talk._choices.get_child_count() - 1))
		elif _talk._waiting_to_advance:
			_talk._advance.emit()
		elif _talk._text.is_typing:
			_talk._text.skip_typing()
		await _frames(1)
	await _frames(2)


func _until(cond: Callable, seconds: float) -> bool:
	for f in int(seconds * 60.0):
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(label: String, ok: bool) -> void:
	if ok:
		print("PASS  ", label)
	else:
		_fails += 1
		print("FAIL  ", label)
