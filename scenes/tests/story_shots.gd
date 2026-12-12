extends Node
## Screenshots of the story beats and jobs (Phase 11).
##   godot --path . res://scenes/tests/story_shots.tscn -- <output folder>

var _out := "user://"
var _town: Node3D
var _player: Player


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	StoryDirector.force_on = true
	StoryDirector.chant_time = 600.0
	NPC.block_chance = 0.0
	# Beat 1: waking on the hill.
	await _load(1)
	await _seconds(0.8)
	await _shot("story_01_hill")
	await _seconds(2.5)
	await _shot("story_02_energyknight")
	# Beat 3: the bar.
	await _load(3)
	_player.global_position = (_town.get_node("Tavern") as Node3D).to_global(Vector3(0.5, 0.4, -1.0))
	_look_at(_town.get_node("Greta").global_position + Vector3.UP * 1.4)
	await _seconds(2.0)
	await _shot("story_03_tavern")
	await _skip_talk()
	_player.global_position = Vector3(16, 0.4, 6)
	_look_at(Vector3(23, 1.2, 12))
	await _seconds(1.2)
	await _shot("story_04_templars")
	# Beat 4: the Job Center queue.
	await _load(4)
	GameState.set_flag("b4_told")
	await _load(4)
	var jc: Node3D = _town.get_node("JobCenter")
	_player.global_position = jc.to_global(Vector3(2.5, 0.4, 6.5))
	_look_at(jc.to_global(Vector3(-1.5, 1.2, 0)))
	await _seconds(0.6)
	await _shot("story_05_job_queue")
	# Beat 5: the horses.
	await _load(5)
	_player.global_position = StoryDirector.BREEDER + Vector3(-12, 0.4, -4)
	_look_at(StoryDirector.BREEDER + Vector3(4, 1, 10))
	await _seconds(1.0)
	await _shot("story_06_breeder")
	await _skip_talk()
	await _seconds(1.5)
	await _shot("story_07_frenzy")
	# A job: the goblin camp.
	await _load(5)
	QuestManager.take_job("goblin_trouble")
	var camp: Node3D = _town.get_node("JobGoblinCamp")
	_player.global_position = camp.global_position + Vector3(-9, 0.4, 6)
	_look_at(camp.global_position + Vector3.UP)
	await _seconds(0.8)
	await _shot("story_08_goblin_job")
	print("saved story shots")
	get_tree().quit()


func _load(beat: int) -> void:
	if _town:
		_town.queue_free()
		await get_tree().process_frame
	var keep: bool = GameState.get_flag("b4_told") and beat == 4
	for f: String in StoryDirector.STORY_FLAGS:
		GameState.flags.erase(f)
	QuestManager.reset()
	GameState.set_flag("beat", beat)
	var flags := ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open"]
	var upto := {1: 0, 2: 2, 3: 2, 4: 4 + (1 if keep else 0), 5: 8}
	for i in upto.get(beat, 0):
		GameState.set_flag(flags[i])
	Clock.day = 1 if beat <= 3 else 2
	Clock.set_stage(Clock.Stage.EVENING if beat == 3 else Clock.Stage.MIDDAY)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	await _seconds(0.5)


func _look_at(at: Vector3) -> void:
	var to := at - _player.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	var head: Node3D = _player.get_node("Head")
	head.rotation.x = clampf(atan2(to.y - 1.6, Vector2(to.x, to.z).length()), -1.2, 1.2)


func _skip_talk() -> void:
	var talk: TalkUI = _player.get_node("TalkUI")
	for i in 400:
		if not talk.is_talking():
			if i > 30:
				return
		elif talk._choosing:
			talk._chosen.emit(0)
		elif talk._waiting_to_advance:
			talk._advance.emit()
		elif talk._text.is_typing:
			talk._text.skip_typing()
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + "/" + file + ".png")


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout
