extends "res://scenes/tests/feedback_test.gd"
## Automated test for the quest log (GDD §37): the one list, tracking and primary quests, the dots, the lines
## on screen, the messages, the menu and its tabs, and saving.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/quest_log_test.tscn
## Windowed with "-- <folder>" it takes pictures too.

var _log: QuestLog
var _t: QuestTracker


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	StoryDirector.force_on = true
	StoryDirector.setup_beat(15, GameState.PlayerClass.KNIGHT)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Wildlife.enabled = false
	Traffic.enabled = false
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	Player.pretend_captured = true
	await _frames(60)
	_log = _player.get_node("HUD").find_child("QuestLog", true, false)
	_t = _tracker()
	await _until(func() -> bool: return QuestManager.has_story_target, 60.0)
	await _new_quests()
	await _one_per_type()
	await _menu()
	await _finishing()
	_saving()
	await _paths()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _dots(id: String) -> Array:
	return QuestManager.markers().filter(func(m: Dictionary) -> bool: return m.id == id)


func _ids() -> Array:
	return QuestManager.entries().map(func(e: Dictionary) -> String: return e.id)


func _press(action: String) -> void:
	for on: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = on
		Input.parse_input_event(e)
		await _frames(2)


func _new_quests() -> void:
	_check("the story is in the list, primary, with a dot", "story" in _ids() and QuestManager.is_primary("story") and _dots("story").size() == 1 and _dots("story")[0].primary)
	_check("  and on screen", _t.objective_text() != "")
	GameState.set_flag("gq_started")
	await _frames(60)
	_check("a new side quest is tracked and primary by itself", "granny" in _ids() and QuestManager.is_tracked("granny") and QuestManager.is_primary("granny"))
	_check("  with a message", _t.news_text().begins_with("Granny Smalltowne\nNew quest"))
	await _shot("log_1_new_quest")
	_check("the part of the day is at the top right", _t.day_part_text() == "Midday")
	Clock.set_stage(Clock.Stage.EVENING)
	await _frames(2)
	_check("  and changes with the time", _t.day_part_text() == "Evening")
	Clock.set_stage(Clock.Stage.MIDDAY)
	await _frames(330)
	_check("  that goes away again", _t.news_text() == "")
	GameState.set_flag("gq_met")
	GameState.set_flag("gq_thugs")
	GameState.set_flag("boar_hunt", "hunt")
	await _frames(60)
	_check("the Boar Hunt is tracked too, but not primary", "boar_hunt" in _ids() and QuestManager.is_tracked("boar_hunt") and not QuestManager.is_primary("boar_hunt"))


func _one_per_type() -> void:
	_check("one line for a quest with more jobs", _t.side_text().count("\n") == 0 and _t.side_text() != "")
	_check("every job of a tracked quest has its dot", _dots("granny").size() >= 2 and _dots("granny").all(func(m: Dictionary) -> bool: return m.primary))
	QuestManager.set_primary("boar_hunt")
	_check("another one primary: its line is on screen", QuestManager.is_primary("boar_hunt") and not QuestManager.is_primary("granny") and _t.side_text().contains("0/20"))
	_check("  the first keeps its dot, without the glow", not _dots("granny").is_empty() and not _dots("granny")[0].primary)
	QuestManager.set_tracked("granny", false)
	_check("untracked: no dot", _dots("granny").is_empty() and "granny" in _ids())
	QuestManager.set_tracked("boar_hunt", false)
	_check("untracking the primary: no line, no primary side quest", _t.side_text() == "" and QuestManager.primary.side == "")
	QuestManager.set_primary("granny")
	_check("making a quest primary tracks it too", QuestManager.is_tracked("granny") and not _dots("granny").is_empty())
	_check("the story still has its own", QuestManager.is_primary("story"))
	QuestManager.take_job("goblin_trouble")
	HubQuests.take("lodge", "wolves_5")
	await _frames(5)
	_check("the job is the primary job, the board quest isn't", QuestManager.is_primary("job") and "hub_lodge" in _ids() and not QuestManager.is_primary("hub_lodge"))
	_check("  board quests have grey dots", _dots("hub_lodge").size() == 1 and _dots("hub_lodge")[0].kind == "job")


func _menu() -> void:
	Relationships.date = {}
	_look(_dots("story")[0].at)
	await _frames(30)
	await _shot("log_2_on_screen")
	if _dir != "":
		(_town.find_children("*", "MapBoard", true, false)[0] as MapBoard).interact(_player)
		await _frames(10)
		await _shot("log_5_map")
		await _press("pause")
	await _press("quest_log")
	_check("L opens the log and pauses", _log.visible and get_tree().paused)
	_check("  all of them, by type", _log.ids() == ["story", "granny", "boar_hunt", "job", "hub_lodge"])
	_log.select("granny")
	_check("  a quest: who, now and so far", _log.page_text().contains("From: Granny") and _log.page_text().contains("Now") and _log.page_text().contains("You found them at Strange Potions."))
	_check("  not what's to come, nor the reward", not _log.page_text().contains("Boris back") and not _log.page_text().contains("Sweater"))
	await _shot("log_3_active")
	_log.select("boar_hunt")
	_log.button("Track").pressed.emit()
	_check("  Track", QuestManager.is_tracked("boar_hunt") and _log.button("Untrack") != null)
	_log.button("Primary").pressed.emit()
	_check("  Primary, then it's greyed", QuestManager.is_primary("boar_hunt") and _log.button("Primary").disabled)
	_check("  no Quit for side quests", _log.button("Quit") == null)
	_log.select("hub_lodge")
	_check("  a board quest shows its pay", _log.page_text().contains("50 silver"))
	_log.button("Quit").pressed.emit()
	_check("  Quit asks first", not HubQuests.taken("lodge").is_empty() and _log.button("Yes") != null)
	_log.button("Yes").pressed.emit()
	_check("  then it's gone", HubQuests.taken("lodge").is_empty() and not "hub_lodge" in _log.ids())
	_log.show_tab("completed")
	_check("Completed: the chapters, newest first", _log.ids().size() == 14 and _log.ids()[0] == "beat_14" and _log.ids()[-1] == "beat_1")
	_log.select("beat_5")
	_check("  with steps and reward", _log.page_text().contains("They all died") and _log.page_text().contains("Fireball"))
	await _shot("log_4_completed")
	await _press("quest_log")
	_check("L closes it", not _log.visible and not get_tree().paused)


func _finishing() -> void:
	QuestManager.set_primary("boar_hunt")
	for s: String in ["boar_hunt", "boar_hunt_done"]:
		GameState.set_flag(s, "done" if s == "boar_hunt" else true)
	await _frames(40)
	_check("a finished quest leaves the list", not "boar_hunt" in _ids())
	_check("  the newest tracked one takes over", QuestManager.is_primary("granny"))
	await _until(func() -> bool: return _t.news_text().contains("Finished"), 8.0)
	_check("  with a message", _t.news_text().begins_with("Boar Hunt\nFinished"))
	_check("  and it's under Completed, with the day", "boar_hunt" in QuestInfo.completed().side and QuestManager.finished_on.has("boar_hunt"))
	_check("  with all its steps", QuestInfo.so_far("boar_hunt").size() == 9)


func _saving() -> void:
	QuestManager.set_tracked("job", false)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(QuestManager.to_save_data()))
	var old := saved.duplicate(true)
	old.erase("log")
	QuestManager.reset()
	QuestManager.from_save_data(saved)
	_check("a save keeps what you track, what's primary and when you finished",
		not QuestManager.is_tracked("job") and QuestManager.is_primary("granny") and QuestManager.finished_on.has("boar_hunt") and QuestManager.primary.job == "")
	QuestManager.from_save_data(old)
	_check("an old save: all tracked", QuestManager.is_tracked("job") and QuestManager.is_tracked("granny") and QuestManager.is_primary("story"))
	_check("  and Completed still works", QuestInfo.completed().side == ["boar_hunt"] and QuestInfo.completed().main.size() == 14)


## Every chapter and quest of every class has its words.
func _paths() -> void:
	await _frames(40)
	_check("an old save doesn't announce quests you already had", QuestManager.is_primary("granny") and not _t.news_text().contains("New quest"))
	var missing: Array = []
	for c: int in [1, 2, 3]:
		GameState.player_class = c as GameState.PlayerClass
		for b in range(1, StoryDirector.PATH_BEATS_FROM + QuestInfo.PATHS[c].size()):
			var i := QuestInfo.of("beat_%d" % b)
			if not i.has("giver") or i.get("steps", []).is_empty() or i.title in ["", "The End", "To be continued"]:
				missing.append("%d/%d" % [c, b])
	_check("every chapter has a title, a giver and steps %s" % [missing], missing.is_empty())
	var far: Array = []
	for p: Array in [["Smalltowne", Vector3(0, 0, 0)], ["Black Forest", RoadPath.point(500.0, 0.0)], ["Mana Well", ManaWell.get_land().spot(Vector2(190, 150))], ["the City", City.to_world(Vector3(0, 0, 0))]]:
		if not QuestInfo.place_name(p[1]).contains(p[0]):
			far.append("%s is %s" % [p[0], QuestInfo.place_name(p[1])])
	_check("places have names %s" % [far], far.is_empty())
