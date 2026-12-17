extends Node
## The energy drink is the user's own can: in your hand, in the hotbar, on the buffs and in the shops.
##   godot --screen 1 --path . --fixed-fps 60 res://scenes/tests/energy_can_test.tscn -- <folder for pictures>

var _fails := 0
var _dir := ""
var _cam: Camera3D


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Player.pretend_captured = true
	var town: Node3D = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(town)
	var player: Player = town.get_node("Player")
	await _frames(40)
	Inventory.add("energy_drink", 3)
	Buffs.add("energy_drink")
	await _frames(5)
	var hud := player.get_node("HUD")
	var pictures := hud.find_children("*", "TextureRect", true, false).filter(func(t: TextureRect) -> bool: return t.texture == Database.get_item("energy_drink").icon and t.is_visible_in_tree())
	_check("its picture is in the hotbar and with the buffs", pictures.size() == 2)
	player.use_quick_slot(0)
	await _frames(12)
	_check("you hold the can", player.find_child("EnergyCan", true, false) != null)
	for i in 6:
		await _shot("hold_%d" % i)
		await _frames(9)
	await _frames(60)
	_check("and it's gone when it's empty", player.find_child("EnergyCan", true, false) == null and Inventory.count("energy_drink") == 2)
	# From close by, and the fridge in the shop.
	_cam = Camera3D.new()
	_cam.fov = 35.0
	add_child(_cam)
	_cam.make_current()
	hud.visible = false
	for i in 3:
		var can: Node3D = load("res://assets/models/energy_drink/can.tscn").instantiate()
		add_child(can)
		can.global_position = Vector3(0.12 * (i - 1), 1.4, 30.0)
		can.rotation = [Vector3.ZERO, Vector3(0.9, 0.5, 0), Vector3(0, PI * 0.5, 0)][i]
	_cam.global_position = Vector3(0, 1.42, 30.5)
	_cam.look_at(Vector3(0, 1.4, 30.0))
	await _frames(5)
	await _shot("can_close")
	var shop := town.find_child("MysticalEast", true, false) as Node3D
	if shop:
		var b := shop
		player.global_position = b.to_global(Vector3(2.0, 0.4, 0.5))
		await _frames(20)
		_cam.fov = 60.0
		_cam.global_position = b.to_global(Vector3(2.6, 1.7, -0.6))
		_cam.look_at(b.to_global(Vector3(3.0, 1.5, -3.3)))
		await _frames(10)
		await _shot("can_shop")
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _shot(file: String) -> void:
	if _dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_dir + file + ".png")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
