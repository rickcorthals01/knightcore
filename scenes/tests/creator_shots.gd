extends Node
## Screenshots: the character creator, the character screen, and people in the room.

var _out := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	var player: Node3D = room.get_node("Player")
	await _frames(10)
	player.creator.open()
	await _frames(20)
	await _shot("creator_default")
	player.creator.step("hair", 1)
	player.creator.step("beard", 1)
	player.creator.step("hair_color", 2)
	player.creator.step("beard_color", 2)
	await _frames(10)
	await _shot("creator_changed")
	player.creator.finish()
	await _frames(5)
	player.get_node("CharacterScreen").open()
	await _frames(20)
	await _shot("character_screen")
	player.get_node("CharacterScreen").close()
	await _frames(5)
	# People in the room: look at Tessa, Pym, Rosie and Gerald.
	player.global_position = Vector3(-4, 0.05, 15)
	player.rotation.y = 0.0
	player.get_node("Head").rotation.x = 0.0
	await _frames(30)
	await _shot("room_people")
	People.spawn_templar_fight(player)
	await get_tree().create_timer(3.0).timeout
	await _shot("room_fight")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file + ".png"))
	print("saved ", file)
