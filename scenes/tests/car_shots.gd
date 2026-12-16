extends Node
## Renders the cars: parked outside, the driver's view by day and night, the drive-through, the pumps.
##   godot --path . res://scenes/tests/car_shots.tscn -- <output folder>

var _out := "user://"
var _town: Node3D
var _cam: Camera3D


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	GameState.set_flag("made_character", true)
	GameState.set_flag("has_car_keys", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.day = 2
	_stage(Clock.Stage.MIDDAY)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	var player: CharacterBody3D = _town.get_node("Player")
	var car: Car = _town.get_node("StarterCar")
	_cam = Camera3D.new()
	_cam.far = 500
	add_child(_cam)
	await _frames(60)
	await _free_view("car_01_parked", Vector3(15, 2.2, 18), Vector3(22, 0.6, 12))
	await _free_view("car_02_red", Vector3(30, 2.0, -21), Vector3(34, 0.6, -27))
	player.global_position = Vector3(20, 0.3, 16)
	await _frames(3)
	car.interact(player)
	await _frames(3)
	player.get_node("Head/Camera3D").make_current()
	car.place(Smalltowne_dir(315) * 20.0 + Vector3.UP * 0.3, atan2(Smalltowne_dir(315).x, Smalltowne_dir(315).z))
	await _frames(30)
	await _shot("car_03_driver_view")
	for item: String in ["beer", "magic_burger", "silk_road_smokes"]:
		Inventory.add(item)
		QuickSlots.slots[0] = item
		player.use_quick_slot(0)
		for i in 3:
			await get_tree().create_timer(Database.get_item(item).use_time * 0.27).timeout
			await _shot("car_03_%s_%d" % [item, i])
		await get_tree().create_timer(1.2).timeout
	# The dash up close: a quarter tank, about half speed (needles: left to right).
	car.set_physics_process(false)
	var fuel0 := car.fuel
	car.fuel = 0.25
	car._update_inside(15.0)
	await _free_view("car_09_gauges", car.to_global(Vector3(0.25, 0.97, 0.12)), car.to_global(Vector3(0.25, 0.9, 0.325)))
	car.fuel = fuel0
	car.set_physics_process(true)
	player.get_node("Head/Camera3D").make_current()
	player.call("_rotate_view", Vector2(-70, 8))
	await _frames(5)
	await _shot("car_04_look_left")
	player.call("_rotate_view", Vector2(70, -8))
	car.place(Vector3(-10.25, 0.3, -31.0), 0.0)
	player.call("_rotate_view", Vector2(80, 0))
	await _frames(30)
	await _shot("car_05_drive_through")
	player.call("_rotate_view", Vector2(-80, 0))
	_stage(Clock.Stage.NIGHT)
	car.place(Smalltowne_dir(225) * 25.0 + Vector3.UP * 0.3, atan2(Smalltowne_dir(225).x, Smalltowne_dir(225).z))
	await _frames(30)
	await _shot("car_06_night_drive")
	_stage(Clock.Stage.MIDDAY)
	car.take_damage(60.0)
	player.exit_car()
	_cam.make_current()
	await _frames(30)
	var gas: Node3D = _town.get_node("NorthWestRoad/GasStation")
	await _free_view("car_07_gas_station", gas.to_global(Vector3(12, 4, 10)), gas.to_global(Vector3(0, 1, 0)))
	await _free_view("car_08_smoking", car.global_transform * Vector3(4, 2.5, 6), car.global_position + Vector3.UP)
	# A Knight car (Phase 24): the lance and the bumper shield.
	var kc := Car.new()
	kc.knight = true
	kc.paint = Color(0.15, 0.25, 0.6)
	_town.add_child(kc)
	kc.place(Vector3(10, 0.4, 30), PI * 0.25)
	await _frames(20)
	await _free_view("car_10_knight_car", kc.global_transform * Vector3(-4, 2.2, 7), kc.global_position + Vector3.UP * 0.8)
	print("saved car shots")
	get_tree().quit()


static func Smalltowne_dir(a: float) -> Vector3:
	var r := deg_to_rad(a)
	return Vector3(sin(r), 0, -cos(r))


func _stage(s: Clock.Stage) -> void:
	Clock.stage = s
	Clock.stage_time = Clock.STAGE_LENGTH * 0.5


func _free_view(file: String, from: Vector3, at: Vector3) -> void:
	_cam.make_current()
	_cam.global_position = from
	_cam.look_at(at)
	await _frames(10)
	await _shot(file)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + "/" + file + ".png")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
