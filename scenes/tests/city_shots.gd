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
		["01_arriving", Vector3(-365, 3, 98), Vector3(-270, 4, 98)],
		["02_west_road", Vector3(-205, 2.5, 99), Vector3(-120, 3, 50)],
		["03_roundabout", Vector3(-33, 4, 30), Vector3(0, 6, 0)],
		["04_shopping", Vector3(-60, 4, 146), Vector3(-95, 2, 100)],
		["05_hospital", Vector3(-3, 3, 118), Vector3(26, 3, 90)],
		["06_knight_hq", Vector3(-78, 4, -66), Vector3(-131, 6, -62)],
		["07_wizard_hq", Vector3(68, 3, 128), Vector3(85, 8, 159)],
		["08_town_hall", Vector3(10, 4, 26), Vector3(60, 7, 0)],
		["09_nightclub", Vector3(8, 3, -139), Vector3(70, 5, -139)],
		["10_nice_houses", Vector3(-6, 3, -110), Vector3(20, 3, -60)],
		["11_shady_gate", Vector3(172, 3, 30), Vector3(195, 3, 40)],
		["12_shady_inside", Vector3(200, 2.5, 38), Vector3(284, 3, 42)],
		["13_club_inside", Vector3(264, 1.8, 47), Vector3(264, 1.5, 55)],
		["14_hospital_inside", Vector3(14, 1.8, 92), Vector3(40, 1, 92)],
		["15_arms_inside", Vector3(-78, 1.8, 86), Vector3(-66, 1.5, 79)],
		["16_knight_inside", Vector3(-116, 1.8, -62), Vector3(-135, 1.5, -62)],
		# [name, camera, looking at, "hospital"]: inside the Hospital, in its own space (door at +z).
		["17_reception", Vector3(0, 1.7, 14.0), Vector3(0, 1.4, 7.6), "hospital"],
		["18_wake_up", Vector3(0, 1.75, 2.0), Vector3(0, 1.5, 18.0), "hospital"],
		# [name, camera, looking at, building node, where to stand first (a debug place)]: in that building's space.
		["19_club_stage", Vector3(-3, 1.6, 2.5), Vector3(0, 1.6, -5.5), "GentlemansClub", "Gentleman's Club"],
		["19_club_floor", Vector3(9, 1.9, 6), Vector3(-2, 1.0, -1), "GentlemansClub", "Gentleman's Club"],
		["19_shady_inn", Vector3(7.75, 1.75, -3.2), Vector3(0, 1.4, 6), "ShadyInn", "Shady Inn"],
		["19_range", Vector3(-16.5, 1.7, -4.2), Vector3(18.5, 1.4, -4.75), "ArmsShop", "Arms Shop"],
		["19_knight_hq_door", Vector3(2, 1.7, 36), Vector3(0, 2.0, 25), "KnightHall", "Knight Hall"],
		["20_top_centre", Vector3(20, 300, 32), Vector3(20, 0, 32.01)],
		["21_top_west", Vector3(-160, 230, 20), Vector3(-160, 0, 20.01)],
		["22_top_east", Vector3(200, 230, 30), Vector3(200, 0, 30.01)],
		["23_close_west", Vector3(-190, 130, 60), Vector3(-190, 0, 60.01)],
		["24_close_south", Vector3(-70, 130, 150), Vector3(-70, 0, 150.01)],
		["25_close_north", Vector3(20, 130, -130), Vector3(20, 0, -129.99)],
		["26_top_all", Vector3(20, 420, 32), Vector3(20, 0, 32.01)],
		["27_square", Vector3(-30, 3, 26), Vector3(8, 8, -40)],
		["28_canal", Vector3(4, 3.2, 56), Vector3(-60, 1, 46)],
		["30_terrace", Vector3(-156, 2, 100), Vector3(-158, 4, 200)],
		["31_ramparts", Vector3(60, 2.5, 240), Vector3(160, 4, 228)],
		["32_reie_south", Vector3(128, 3, 108), Vector3(134, 1, 60)],
		["33_wizard_hq", Vector3(10, 2.5, 42), Vector3(0, 9, 0), "WizardGuild", "Wizard Guild"],
		["34_stairs", Vector3(12.5, 1.8, 14.3), Vector3(12.5, 4.5, 2), "WizardGuild", "Wizard Guild"],
		["35_sanctum", Vector3(-12, 6.4, 13.5), Vector3(0, 5.6, 2), "WizardGuild", "Wizard Guild"],
		["36_spell_range", Vector3(-2, 6.4, -4.5), Vector3(-12, 5.8, -9), "WizardGuild", "Wizard Guild"],
		["37_orb_room", Vector3(7.2, 6.4, -4), Vector3(10, 6.3, -9), "WizardGuild", "Wizard Guild"],
		["38_knight_bar", Vector3(6, 1.7, 14), Vector3(-15, 1.2, 2), "KnightHall", "Knight Hall"],
		["39_knight_courtyard", Vector3(0, 2.2, -26), Vector3(0, 1, -37), "KnightHall", "Knight Hall"],
		["40_knight_above", Vector3(0, 70, -10), Vector3(0, 0, -9.99), "KnightHall", "Knight Hall"],
		["41_jousting_lane", Vector3(-176, 4, -50), Vector3(-188, 1, -66)],
		["42_subaru_front", Vector3(-94, 3, -60), Vector3(-101, 1, -76)],
		["43_potion_stall", Vector3(36, 2.5, 125), Vector3(30, 1, 135)],
		["44_workshop_bay", Vector3(-168, 3, 24), Vector3(-176, 1, 9)],
		["45_keep_spot", Vector3(154, 5, -195), Vector3(154.5, 1, -222)],
		["47_castle", Vector3(12, 2.5, 20), Vector3(70, 40, -260)],
		["48_castle_street", Vector3(60, 2.5, -52), Vector3(95, 50, -400)],
		# The Keep: the look to hold on to (GDD 48.17).
		["80_keep_square", Vector3(16, 1.8, -20), Vector3(62, 46, -230)],
		["81_keep_street", Vector3(84, 1.8, -66), Vector3(92, 62, -300)],
		["82_keep_gate", Vector3(150, 1.8, -188), Vector3(105, 96, -440)],
		["83_keep_canal", Vector3(4, 3.2, 56), Vector3(50, 48, -230)],
		["84_keep_north", Vector3(8, 1.8, -139), Vector3(80, 86, -440)],
		["85_keep_front", Vector3(95, 150, -170), Vector3(95, 130, -440)],
		["86_keep_side", Vector3(-170, 150, -380), Vector3(95, 130, -440)],
		["87_keep_roofs", Vector3(60, 60, 60), Vector3(90, 85, -440)],
		["49_gate", Vector3(-225, 2.5, 100), Vector3(-275, 5, 98)],
		["46_camp_spot", Vector3(-355, 6, 95), Vector3(-371, 1, 133)],
		["50_burgers", Vector3(9, 2.2, 25), Vector3(-1, 3.2, 0), "Burgers", "Burgers"],
		["51_burgers_lane", Vector3(-15, 2.5, 12), Vector3(-7, 2, -3), "Burgers", "Burgers"],
		["52_burgers_inside", Vector3(1.5, 1.75, 3.6), Vector3(-1, 1.7, -4), "Burgers", "Burgers"],
		["53_burgers_above", Vector3(-10, 45, 12), Vector3(-10, 0, 11.99), "Burgers", "Burgers"],
		["54_night_shop", Vector3(-7, 2, 20), Vector3(0, 2.6, 2), "NightShop", "City night shop"],
		["55_night_shop_inside", Vector3(0, 1.75, 3.2), Vector3(0, 1.6, -3), "NightShop", "City night shop"],
		["56_night_shop_east", Vector3(8, 2, 23), Vector3(0, 2.6, 2), "NightShopEast", "City Hospital"],
		["60_dance_floor", Vector3(26, 3, -158), Vector3(42, 1, -170)],
		["61_club_front", Vector3(28, 2, -134), Vector3(60, 6, -141)],
		["62_market", Vector3(20, 2.2, 23), Vector3(34, 1.5, 10)],
		["63_park", Vector3(-205, 3, 30), Vector3(-225, 1, -20)],
		["64_hq_gate", Vector3(-149, 3, -130), Vector3(-157, 5, -180)],
		["65_shady_alley", Vector3(238, 2.5, 34), Vector3(238, 2, -20)],
		["66_back_street", Vector3(-120, 2, 174), Vector3(-40, 3, 174)],
		["67_quay", Vector3(30, 2.2, 45), Vector3(110, 2, 48)],
		["68_parking", Vector3(-58, 5, 124), Vector3(-90, 0, 98)],
		["69_barrel", Vector3(205, 2.5, 91), Vector3(215, 1, 97.5)],
		["57_night_shop_shady", Vector3(-8, 2, 19), Vector3(0, 2.6, 2), "ShadyNightShop", "Shady Inn"],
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
