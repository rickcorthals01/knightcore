extends Node
## Pictures of the Deep Black Forest (GDD §30.2), and how fast each view draws.
##   godot --path . res://scenes/tests/deep_shots.tscn -- <output folder>


func _ready() -> void:
	var out := "user://" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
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
	player.global_position = RoadPath.point(DeepForest.entry_s(), 0.0) + Vector3.UP
	streamer.update_now()
	var started := Time.get_ticks_msec()
	player.global_position = DeepForest.spot(Vector2(0, 30), 1.0)
	streamer.update_now()
	print("build ms ", Time.get_ticks_msec() - started)
	# [name, from (x, z), eye height, to (x, z), height, stage]
	for shot: Array in [
		["01_turnoff", Vector2(22, -54), 1.7, Vector2(-2, -20), 1.5, 2],
		["02_track", Vector2(1, 14), 1.7, Vector2(-3, 60), 2.0, 2],
		["03_sign", Vector2(-2, 92), 1.7, Vector2(0, 120), 2.2, 2],
		["04_log", Vector2(2, 146), 1.7, Vector2(2, 180), 3.0, 2],
		["05_gate", Vector2(2, 234), 1.7, Vector2(-70, 284), 12.0, 2],
		["06_oak", Vector2(-40, 258), 1.7, Vector2(-82, 297), 13.0, 2],
		["07_oak_under", Vector2(-64, 273), 1.7, Vector2(-84, 300), 16.0, 2],
		["08_pond_day", Vector2(-118, 294), 1.8, Vector2(-131, 303), 0.0, 2],
		["09_pond_night", Vector2(-118, 295), 1.8, Vector2(-131, 303), 0.5, 6],
		["10_den", Vector2(-46, 325), 1.7, Vector2(-36, 338), 1.0, 2],
		["11_rave_day", Vector2(-97, 105), 1.7, Vector2(-127, 105), 2.0, 2],
		["12_rave_night", Vector2(-99, 104), 1.8, Vector2(-127, 105), 2.5, 5],
		["13_rave_in", Vector2(-136, 114), 1.7, Vector2(-124, 100), 2.0, 6],
		["13b_stone", Vector2(-127, 96), 1.7, Vector2(-137, 84), 2.0, 5],
		["14_goblins", Vector2(42, 224), 1.7, Vector2(60, 230), 1.2, 2],
		["15_goblins_night", Vector2(46, 226), 1.8, Vector2(62, 231), 1.2, 5],
		["16_sticks", Vector2(34, 385), 1.7, Vector2(50, 402), 2.0, 4],
		["16b_skulls", Vector2(21, 381), 1.7, Vector2(22, 388), 0.3, 2],
		["17_top", Vector2(-55, 219), 420.0, Vector2(-55, 220), 0.0, 2],
	]:
		Clock.set_stage(shot[5])
		cam.global_position = DeepForest.spot(shot[1], shot[2])
		var to := DeepForest.spot(shot[3], shot[4])
		if shot[0] == "01_turnoff":  # on the road
			cam.global_position = RoadPath.point(DeepForest.entry_s() - 17.0, 1.0) + Vector3.UP * 1.7
			to = RoadPath.point(DeepForest.entry_s() + 2.0, -18.0) + Vector3.UP * 1.5
		cam.look_at(to, Vector3.UP if shot[2] < 100.0 else Vector3.BACK)
		var env: Environment = (town.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
		env.fog_enabled = shot[2] < 100.0
		# Near enough to see who lives there, far enough that they don't come.
		player.global_position = cam.global_position + Vector3(30, 60 if shot[2] < 100.0 else -300, 30)
		streamer.update_now()
		for i in 90:
			await get_tree().process_frame
		await get_tree().create_timer(1.3).timeout
		var t := Time.get_ticks_usec()
		for i in 60:
			await get_tree().process_frame
		var fps := 60.0e6 / (Time.get_ticks_usec() - t)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/deep_%s.png" % shot[0])
		print("shot ", shot[0], " fps ", roundi(fps))
	get_tree().quit()
