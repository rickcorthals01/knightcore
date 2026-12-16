extends "res://scenes/tests/feedback_test.gd"
## Automated test for the quest icons above people's heads (GDD §27): main (yellow), jobs, dates.
## Side quests: see loverboy_test.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/icons_test.tscn

var _story: StoryDirector


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	StoryDirector.setup_beat(7)
	Relationships.from_save_data({})
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Wildlife.enabled = false
	StoryDirector.force_on = true
	StoryDirector.step_pause = 0.0
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	_talk = _player.get_node("TalkUI")
	Player.pretend_captured = true
	_story = _town.get_node("Story")
	await _frames(60)
	await _main()
	await _job()
	await _date()
	StoryDirector.force_on = false
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _icon(n: NPC) -> String:
	_story.quest_icons.refresh()
	return _story.quest_icons.icon_of(n)


## Stand in front of them and take a picture.
func _see(n: NPC, label: String) -> void:
	await _go(n.global_position - n.global_basis.z * 2.6 + Vector3.UP * 0.2)
	_look(n.global_position + Vector3.UP * 1.9)
	await _frames(15)
	await _shot(label)


func _main() -> void:
	var globby: NPC = _town.get_node("Globby")
	_check("beat 7: a yellow ! above Globby", _icon(globby) == "main_new")
	await _see(globby, "icon_main")
	var board: MapBoard = _town.find_children("MapBoard*", "MapBoard", true, false)[0]
	board.interact(_player)
	await _frames(2)
	var ui: MapUI = _player.get_node("MapUI")
	var spot := ui.view.spot(board.map.to_map(globby.global_position))
	_check("the map shows his ! too", ui.view.quests().any(func(q: Array) -> bool: return q[1] == "main_new" and q[0].distance_to(spot) < 40.0))
	_check("  but no jobs", not ui.view.quests().any(func(q: Array) -> bool: return q[1].begins_with("job")))
	await _shot("icon_map")
	ui.close()
	_story._mark(globby, "done")
	_check("  turn in: a yellow X", _icon(globby) == "main_done")
	await _shot("icon_main_done")
	_story._mark(globby, "new")
	_check("  only one icon node", globby.find_children("*", "Sprite3D", false, false).size() == 1)
	_story._track_point(Vector3.ZERO)
	_check("  a place to go: nobody has one", _icon(globby) == "")
	_story._track(globby)
	_talk.talk_to(globby, "start")
	await _frames(3)
	_check("  hidden while you talk", _icon(globby) == "")
	await _finish_talk()


func _job() -> void:
	var clerk: NPC = _town.get_node("Clerk")
	_check("the clerk has jobs: a contract", _icon(clerk) == "job_new")
	await _see(clerk, "icon_job")
	QuestManager.take_job("goblin_trouble")
	_check("  taken: nothing", _icon(clerk) == "")
	QuestManager.add_job_progress(99)
	_check("  done: a grey X", _icon(clerk) == "job_done")
	await _frames(10)
	await _shot("icon_job_done")
	Clock.set_stage(Clock.Stage.NIGHT)
	_check("  closed: nothing", _icon(clerk) == "")
	Clock.set_stage(Clock.Stage.MIDDAY)
	QuestManager.hand_in()
	_check("  paid: the contract again", _icon(clerk) == "job_new")


func _date() -> void:
	var rosie: NPC = _town.get_node("Rosie")
	_check("Rosie barely knows you: nothing", _icon(rosie) == "")
	Relationships.change_affection("rosie", 60)
	_check("she'd say yes: a heart outline", _icon(rosie) == "date_new")
	await _see(rosie, "icon_date")
	Relationships.ask_out("rosie")
	await _frames(20)
	_check("  asked: nothing until the date", _icon(rosie) == "")
	_player.global_position = Vector3(0, 1.0, 60)
	Clock.set_stage(int(Relationships.date["rosie"].stage))
	await _frames(60)
	await _until(func() -> bool: return rosie.dialogue_cue.begins_with("date"), 30.0)
	_check("  she's waiting at the date: a filled heart", _icon(rosie) == "date_done")
	_story.process_mode = Node.PROCESS_MODE_PAUSABLE
	_player.global_position = rosie.global_position - rosie.global_basis.z * 4.6 + Vector3.UP * 0.3
	await _frames(5)
	_look(rosie.global_position + Vector3.UP * 1.9)
	await _shot("icon_date_now")
