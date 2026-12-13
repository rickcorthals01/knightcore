extends "res://scenes/tests/story_test.gd"
## Pictures of the Wizard's spells (Phase 26): the spell book, the Fire Stream, Divination, the
## teleport shots and a chicken. Windowed:
##   godot --screen 1 --path . res://scenes/tests/wizard_shots.tscn -- <folder>

var _dir := "user://wizard_shots/"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_dir)
	for f: String in StoryDirector.STORY_FLAGS:
		GameState.flags.erase(f)
	GameState.set_flag("made_character", true)
	StoryDirector.setup_beat(16, GameState.PlayerClass.WIZARD)
	Clock.set_stage(Clock.Stage.MIDDAY)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_story = _town.get_node("Story")
	await _frames(10)
	_player.capture_mouse()
	Player.pretend_captured = true
	var wp := _story.wizard_path
	_player.global_position = City.to_world(City.place("Wizard Guild") + Vector3(0, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _until(func() -> bool: return wp.guild() != null and is_instance_valid(_story.wizard), 20.0)
	await _seconds(2.0)
	var g := wp.guild()
	var c := _player.combat
	PlayerStats.refill()
	# The spell book.
	_player.get_node("SpellBook").open()
	await _seconds(0.5)
	await _shot("1_spell_book")
	_player.get_node("SpellBook").close()
	# Fire Stream at the dummy.
	var dummy := g.get_node("SanctumDummy") as Node3D
	_player.global_position = g.to_global(Vector3(-5.0, City.SANCTUM_FLOOR + 0.1, -7.5))
	c.set_cycle(["flames", "divination", "teleport", "transfigure"])
	c.set_weapon("flames")
	_aim(dummy.global_position + Vector3(0, 1.0, 0))
	c.spells.start_flames()
	await _seconds(0.6)
	await _shot("2_fire_stream")
	c.spells.stop_flames()
	# Divination on Archibald.
	var w := _story.wizard
	_player.global_position = w.global_position + w.global_basis.z * 3.0 + Vector3(0, 0.1, 0)
	c.set_weapon("divination")
	_aim(w.global_position + Vector3(0, 1.5, 0))
	await _frames(3)
	c._cooldown = 0.0
	c.attack()
	await _seconds(0.5)
	await _shot("3_divination")
	# An apple, then a chicken.
	var apple := Apple.new()
	g.add_child(apple)
	apple.position = Vector3(-8, City.SANCTUM_FLOOR + 0.2, -7)
	_player.global_position = g.to_global(Vector3(-8, City.SANCTUM_FLOOR + 0.1, -4.5))
	await _seconds(0.5)
	_aim(apple.global_position)
	await _shot("4_apple")
	c.set_weapon("transfigure")
	c._cooldown = 0.0
	await _frames(2)
	c.attack()
	await _seconds(0.8)
	var ch: Array = get_tree().get_nodes_in_group("chickens")
	if not ch.is_empty():
		_aim((ch[0] as Node3D).global_position)
	await _frames(2)
	await _shot("5_chicken")
	# Teleport: the blue shot.
	c.set_weapon("teleport")
	c._cooldown = 0.0
	if not ch.is_empty():
		_aim((ch[0] as Node3D).global_position + Vector3(0, 0.2, 0))
	c.attack()
	await _frames(1)
	await _shot("6_teleport_blue")
	print("saved wizard shots")
	get_tree().quit()


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + "wizard_" + n + ".png")
	print("shot " + n)
