extends Node
## Pictures of the pretty places in the Black Forest (GDD §30), by day and at night, and how fast
## each view draws.
##   godot --path . res://scenes/tests/forest_shots.tscn -- <output folder>

var _out := "user://"


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	var town: Node3D = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(town)
	var player: Node3D = town.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	(player.get_node("HUD") as CanvasLayer).visible = false
	player.visible = false
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.far = 3000.0
	add_child(cam)
	cam.make_current()
	var streamer: RegionStreamer = town.get_node("Regions")
	var started := Time.get_ticks_msec()
	player.global_position = RoadPath.point(700.0, 0.0) + Vector3.UP
	streamer.update_now()
	print("build ms ", Time.get_ticks_msec() - started)
	var all := RoadRegion.spots()
	# [name, spot, from (along, out, up), to (along, out, up), stage]
	for shot: Array in [
		["1_road", 0, Vector3(-60, 1, 1.7), Vector3(0, 6, 2.5), 2],
		["2_path", 0, Vector3(-32, 5, 1.7), Vector3(-8, 24, 1.0), 2],
		["3_pond", 0, Vector3(-11, 20, 1.7), Vector3(3, 32, 0.0), 2],
		["4_pond_back", 0, Vector3(4, 43, 1.8), Vector3(-2, 22, 0.8), 2],
		["5_glade", 1, Vector3(-12, 19, 1.7), Vector3(2, 31, 1.6), 2],
		["6_fallen", 2, Vector3(-27, 12, 1.7), Vector3(-6, 22, 2.2), 2],
		["7_fallen_pond", 2, Vector3(4, 19, 1.7), Vector3(-6, 33, 1.0), 2],
		["8_night", 3, Vector3(-11, 20, 1.7), Vector3(3, 32, 0.5), 6],
		["9_creepy_turn", -1, Vector3(-16, 1, 1.7), Vector3(0, -10, 1.5), 5],
	]:
		var spot: Dictionary = all[shot[1]] if shot[1] >= 0 else {"s": Coven.path_s(), "side": 1.0}
		Clock.set_stage(shot[4])
		var put := func(v: Vector3) -> Vector3:
			var p := RoadPath.point(spot.s + v.x, v.y * spot.side)
			p.y = RoadRegion.height(spot.s + v.x, v.y * spot.side) + v.z
			return p
		cam.global_position = put.call(shot[2])
		cam.look_at(put.call(shot[3]))
		player.global_position = cam.global_position + Vector3(0, 0.5, 0)
		streamer.update_now()
		for i in 40:
			await get_tree().process_frame
		var t := Time.get_ticks_usec()
		for i in 60:
			await get_tree().process_frame
		var fps := 60.0e6 / (Time.get_ticks_usec() - t)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out + "/forest_%s.png" % shot[0])
		print("shot ", shot[0], " fps ", roundi(fps))
	get_tree().quit()
