extends "res://scenes/tests/feedback_test.gd"
## Automated test for GDD §29: nobody in the main quest starts talking by themselves. At the start
## of each beat that begins with someone: stand next to them, nothing happens, they have their
## icon; press E, and the scene starts.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/talk_first_test.tscn

## [beat, path, where to go first (City place, or ""), stage]
const BEATS := [
	[1, 1, "", -1], [3, 1, "", -1], [4, 1, "", -1], [5, 1, "stables", -1],
	[9, 1, "Gentleman's Club", 4], [10, 1, "Knight Hall", -1], [11, 1, "Arms Shop", -1], [12, 1, "Wizard Guild", 4],
	[14, 1, "Knight Hall", -1], [15, 1, "Knight Hall", -1], [16, 1, "Knight Hall", -1], [17, 1, "Knight Hall", -1],
	[18, 1, "Knight Hall", -1], [19, 1, "Knight Hall", -1], [21, 1, "keep", -1],
	[14, 2, "Wizard Guild", -1], [15, 2, "Wizard Guild", -1],
	[17, 3, "coven", -1], [19, 3, "coven", -1], [21, 3, "coven", -1],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.set_flag("made_character", true)
	StoryDirector.force_on = true
	StoryDirector.step_pause = 0.0
	StoryDirector.fight_pause = 0.0
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Wildlife.enabled = false
	Traffic.enabled = false
	for b: Array in BEATS:
		await _try(b)
	StoryDirector.force_on = false
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _try(b: Array) -> void:
	var path: int = [0, GameState.PlayerClass.KNIGHT, GameState.PlayerClass.WIZARD, GameState.PlayerClass.WITCH][b[1]]
	var label: String = "%s beat %d" % [["", "knight", "wizard", "witch"][b[1]], b[0]]
	StoryDirector.setup_beat(b[0], path)
	if b[3] >= 0:
		Clock.set_stage(b[3])
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	_talk = _player.get_node("TalkUI")
	var story: StoryDirector = _town.get_node("Story")
	await _frames(20)
	var to := Vector3.INF
	match b[2]:
		"": pass
		"stables": to = StoryDirector.BREEDER + Vector3(-10, 0.3, -3)
		"keep": to = KnightPath.keep_point() + Vector3(8, 0.5, 8)
		"coven": to = Coven.house_point(Vector2(0, 6)) + Vector3(0, 0.5, 0)
		_: to = City.to_world(City.place(b[2]) + Vector3(0, 0.5, 0))
	if to != Vector3.INF:
		_player.global_position = to
		_streamer.update_now()
	var who: Array = [null]
	await _until(func() -> bool:
		for n: NPC in get_tree().get_nodes_in_group("npcs"):
			if StoryDirector.is_asked(n):
				who[0] = n
		return who[0] != null or _talk.is_talking(), 40.0)
	if who[0] == null or _talk.is_talking():
		_check("%s: someone waits for you (talking: %s, objective: %s)" % [label, _talk.is_talking(), QuestManager.story_objective], false)
	else:
		var npc: NPC = who[0]
		_player.velocity = Vector3.ZERO
		_player.global_position = npc.global_position - npc.global_basis.z * 1.4 + Vector3.UP * 0.2
		var talked := false
		for i in 120:
			await get_tree().physics_frame
			talked = talked or _talk.is_talking()
		story.quest_icons.refresh()
		var icon := story.quest_icons.icon_of(npc)
		_check("%s: %s waits, with a yellow icon (%s)" % [label, npc.display_name, icon], not talked and icon in ["main_new", "main_done"])
		npc.interact(_player)
		await _frames(10)
		_check("  E starts it", _talk.is_talking())
	if _talk.is_talking():
		await _finish_talk(0)
	get_tree().paused = false
	_town.queue_free()
	await _frames(5)
