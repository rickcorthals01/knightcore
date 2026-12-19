extends Node
## Pictures of the Knight car: what you see at the wheel, and the car from outside.
##   godot --screen 1 --path . --fixed-fps 60 res://scenes/tests/knight_car_shots.tscn -- <folder>


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Player.pretend_captured = true
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	var player: Player = room.get_node("Player")
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	var car := Car.new()
	car.knight = true
	car.paint = Color(0.15, 0.25, 0.6)
	room.add_child(car)
	car.place(Vector3(20, 0.4, 25), PI)
	await _frames(40)
	player.enter_car(car)
	await _frames(20)
	await _shot(out + "/driver.png")
	var cam := Camera3D.new()
	room.add_child(cam)
	cam.global_position = car.global_transform * Vector3(4.5, 2.2, 6.5)
	cam.look_at(car.global_transform * Vector3(0.3, 0.7, 1.5))
	cam.make_current()
	await _frames(10)
	await _shot(out + "/outside.png")
	get_tree().quit()


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
