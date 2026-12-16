extends Node
## Pictures of the City (Phase 15): arriving on the west road, the roundabout and the King, the
## shopping block, the Hospital, the guild halls, the Town Hall, the Nightclub, the shady district
## and some insides, plus views from above.
##   godot --path . res://scenes/tests/city_shots.tscn -- <output folder> [name prefix] [time of day, e.g. night]

var _out := "user://"
var _town: Node3D
var _player: Node3D


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.set_flag("beat", 10)  # Knight Hall shows its "temporarily closed" door
	Clock.set_stage(Clock.Stage.MIDDAY)
	if OS.get_cmdline_user_args().size() > 2:  # a third argument picks the time of day, e.g. "night"
		var wanted := OS.get_cmdline_user_args()[2].to_upper()
		if Clock.Stage.has(wanted):
			Clock.set_stage(Clock.Stage[wanted])
			Clock.stage_time = Clock.STAGE_LENGTH * 0.5  # the middle of it, not the blend from the one before
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	(_player.get_node("HUD") as CanvasLayer).visible = false
	_player.visible = false
	var cam := Camera3D.new()
	cam.far = 3000.0
	add_child(cam)
	cam.make_current()
	await _frames(10)
	var shots := [
		# [name, camera (City space), looking at (City space)]
		["01_arriving", Vector3(-520, 3, 168), Vector3(-400, 2, 168)],
		["02_west_road", Vector3(-300, 2.5, 140), Vector3(-200, 2, 75)],
		["03_roundabout", Vector3(-45, 4, 45), Vector3(0, 6, 0)],
		["04_shopping", Vector3(-80, 4, 250), Vector3(-150, 2, 140)],
		["05_hospital", Vector3(-6, 3, 140), Vector3(45, 3, 110)],
		["06_knight_hq", Vector3(-110, 4, -95), Vector3(-185, 5, -110)],
		["07_wizard_hq", Vector3(128, 3, 184), Vector3(135, 8, 235)],
		["08_town_hall", Vector3(95, 3, 40), Vector3(150, 6, 10)],
		["09_nightclub", Vector3(45, 3, -228), Vector3(110, 4, -228)],
		["10_nice_houses", Vector3(25, 3, -40), Vector3(0, 3, -110)],
		["11_shady_gate", Vector3(231, 3, 20), Vector3(255, 3, 60)],
		["12_shady_inside", Vector3(275, 2.5, 66), Vector3(420, 3, 80)],
		["13_club_inside", Vector3(420, 1.8, 76), Vector3(420, 1.5, 84)],
		["14_hospital_inside", Vector3(30, 1.8, 115), Vector3(60, 1.0, 115)],
		["15_arms_inside", Vector3(-125, 1.8, 103), Vector3(-110, 1.5, 96)],
		["16_knight_inside", Vector3(-160, 1.8, -110), Vector3(-185, 1.5, -110)],
		# [name, camera, looking at, "hospital"]: inside the Hospital, in its own space (door at +z).
		["17_reception", Vector3(0, 1.7, 14.0), Vector3(0, 1.4, 7.6), "hospital"],
		["18_wake_up", Vector3(0, 1.75, 2.0), Vector3(0, 1.5, 18.0), "hospital"],
		# [name, camera, looking at, building node, where to stand first (a debug place)]: in that building's space.
		["19_club_stage", Vector3(-3, 1.6, 2.5), Vector3(0, 1.6, -5.5), "GentlemansClub", "Gentleman's Club"],
		["19_club_floor", Vector3(9, 1.9, 6), Vector3(-2, 1.0, -1), "GentlemansClub", "Gentleman's Club"],
		["19_shady_inn", Vector3(7.75, 1.75, -3.2), Vector3(0, 1.4, 6), "ShadyInn", "Shady Inn"],
		["19_range", Vector3(-16.5, 1.7, -4.2), Vector3(18.5, 1.4, -4.75), "ArmsShop", "Arms Shop"],
		["19_knight_hq_door", Vector3(2, 1.7, 36), Vector3(0, 2.0, 25), "KnightHall", "Knight Hall"],
		["20_top_centre", Vector3(0, 380, 60), Vector3(0, 0, 60.01)],
		["21_top_west", Vector3(-280, 300, 20), Vector3(-280, 0, 20.01)],
		["22_top_east", Vector3(300, 300, 40), Vector3(300, 0, 40.01)],
		["23_close_west", Vector3(-220, 140, 60), Vector3(-220, 0, 60.01)],
		["24_close_south", Vector3(-40, 140, 190), Vector3(-40, 0, 190.01)],
		["25_close_north", Vector3(0, 140, -110), Vector3(0, 0, -109.99)],
		["26_top_all", Vector3(0, 470, 60), Vector3(0, 0, 60.01)],
		["27_square", Vector3(-40, 3, 40), Vector3(0, 10, -73.3)],
		["28_canal", Vector3(6.7, 3.5, 77.3), Vector3(-76, 1, 53.3)],
		["30_terrace", Vector3(26.7, 2, 180), Vector3(400, 4, 180)],
		["31_ramparts", Vector3(80, 2.5, 400), Vector3(266.7, 4, 390.7)],
		["32_reie_south", Vector3(260, 3, 336), Vector3(213.3, 1, 240)],
		["33_wizard_hq", Vector3(10, 2.5, 42), Vector3(0, 9, 0), "WizardGuild", "Wizard Guild"],
		["34_stairs", Vector3(12.5, 1.8, 14.3), Vector3(12.5, 4.5, 2), "WizardGuild", "Wizard Guild"],
		["35_sanctum", Vector3(-12, 6.4, 13.5), Vector3(0, 5.6, 2), "WizardGuild", "Wizard Guild"],
		["36_spell_range", Vector3(-2, 6.4, -4.5), Vector3(-12, 5.8, -9), "WizardGuild", "Wizard Guild"],
		["37_orb_room", Vector3(7.2, 6.4, -4), Vector3(10, 6.3, -9), "WizardGuild", "Wizard Guild"],
		["38_knight_bar", Vector3(6, 1.7, 14), Vector3(-15, 1.2, 2), "KnightHall", "Knight Hall"],
		["39_knight_courtyard", Vector3(0, 2.2, -26), Vector3(0, 1, -37), "KnightHall", "Knight Hall"],
		["40_knight_above", Vector3(0, 70, -10), Vector3(0, 0, -9.99), "KnightHall", "Knight Hall"],
		["41_jousting_lane", Vector3(-205, 4, -140), Vector3(-262, 1, -152)],
		["42_subaru_front", Vector3(-112, 3, -152), Vector3(-136, 1, -140)],
		["43_potion_stall", Vector3(62, 2.5, 198), Vector3(55, 1, 213)],
		["44_workshop_bay", Vector3(-222, 3, -6), Vector3(-235, 1, -22)],
		["45_keep_spot", Vector3(200, 5, -245), Vector3(200, 1, -280)],
		["47_castle", Vector3(30, 2.5, 52), Vector3(90, 60, -300)],
		["48_castle_street", Vector3(60, 2.5, -60), Vector3(126, 60, -460)],
		["49_gate", Vector3(-395, 2.5, 168), Vector3(-470, 5, 168)],
		["46_camp_spot", Vector3(-505, 6, 165), Vector3(-525, 1, 215)],
	]
	var streamer: RegionStreamer = _town.get_node("Regions")
	var only := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for shot: Array in shots:
		if only != "" and not String(shot[0]).begins_with(only):
			continue
		var inside := shot.size() == 4
		if shot.size() > 4:
			_player.global_position = City.to_world(City.place(shot[4]))
			streamer.update_now()
			await _frames(5)
			var b: Node3D = streamer.city.get_node(String(shot[3]))
			shot[1] = City.to_city(b.to_global(shot[1]))
			shot[2] = City.to_city(b.to_global(shot[2]))
		elif not inside:
			shot[1] = City.at3(shot[1])
			shot[2] = City.at3(shot[2])
		var at := City.hospital_point(shot[1]) if inside else City.to_world(shot[1])
		var target := City.hospital_point(shot[2]) if inside else City.to_world(shot[2])
		_player.global_position = Vector3(target.x, at.y, target.z) if City.contains(target) else at
		streamer.update_now()
		for i in 600:
			if streamer.ground_ready_at(at) and streamer.city and streamer.city.ready_to_use:
				break
			await get_tree().process_frame
		await _frames(20)
		var top_view := String(shot[0]).begins_with("2")
		if top_view and cam.environment == null:
			var env: Environment = get_viewport().find_world_3d().environment
			if env == null:
				var we := get_tree().root.find_children("*", "WorldEnvironment", true, false)
				if not we.is_empty():
					env = (we[0] as WorldEnvironment).environment
			if env:
				cam.environment = env.duplicate()
				cam.environment.fog_enabled = false
				cam.environment.volumetric_fog_enabled = false
		cam.global_position = at
		var up := Vector3.UP if absf((target - at).normalized().y) < 0.95 else City.frame().basis.z * -1.0
		cam.look_at(target, up)
		await _frames(4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out + "/city_%s.png" % shot[0])
		print("shot ", shot[0])
	print("saved city shots")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
