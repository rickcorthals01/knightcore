extends Node
## Pictures along the road to the City (Phase 14): leaving town, the Black Forest, the Creepy Path,
## the Mountain Start gas station, the Beach turn-off, Mountain Drive and the City gate.
##   godot --path . res://scenes/tests/road_shots.tscn -- <output folder>

var _out := "user://"
var _town: Node3D
var _player: Node3D


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	(_player.get_node("HUD") as CanvasLayer).visible = false
	_player.visible = false  # keeps your arms out of the pictures
	var cam := Camera3D.new()
	cam.far = 3000.0
	add_child(cam)
	cam.make_current()
	await _frames(10)
	var gs := RoadPath.s_at(RoadPath.stretched(RoadPath.GAS_STATION_AT))
	var cp := RoadPath.s_at(RoadPath.stretched(RoadPath.CREEPY_PATH_AT))
	var shots := [
		# [name, s, u, height above road, look ahead (m), look side]
		["01_leaving_town", 0.0, 0.0, 2.0, 60.0, 0.0],
		["02_forest", 700.0, 0.0, 1.6, 50.0, 0.0],
		["03_creepy_path", cp - 25.0, 1.0, 1.8, 25.0, -12.0],
		["04_gas_station", gs - 10.0, -2.0, 3.0, 30.0, 22.0],
		["05_beach_turnoff", gs - 55.0, 2.0, 2.0, 25.0, -14.0],
		["06_mountain_drive", RoadPath.mountain_start_end() + 500.0, 0.0, 1.6, 50.0, 0.0],
		["07_mountain_view", RoadPath.mountain_start_end() + 1200.0, 3.0, 2.5, 40.0, 30.0],
		["08_city_gate", RoadPath.length() - 60.0, 0.0, 2.0, 50.0, 0.0],
		# From above (look ahead 0 = straight down).
		["10_top_town_exit", 30.0, 0.0, 140.0, 0.0, 0.0],
		["11_top_gas_station", gs, 0.0, 120.0, 0.0, 0.0],
		["12_top_forest", 900.0, 0.0, 160.0, 0.0, 0.0],
	]
	for shot: Array in shots:
		var s: float = shot[1]
		var at := RoadPath.point(s, shot[2]) + Vector3(0, shot[3], 0)
		_player.global_position = at + Vector3(0, -1.0, 0)
		var streamer: RegionStreamer = _town.get_node("Regions")
		streamer.update_now()
		for i in 600:
			if streamer.ground_ready_at(at):
				break
			await get_tree().process_frame
		await _frames(20)
		cam.global_position = at
		if shot[4] == 0.0:
			cam.look_at(at - Vector3(0, 1, 0), Vector3.FORWARD)
		else:
			var target := RoadPath.point(s + shot[4], shot[5]) + Vector3(0, shot[3] * 0.5, 0)
			cam.look_at(target, Vector3.UP)
		await _frames(4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out + "/road_%s.png" % shot[0])
		print("shot ", shot[0], " regions=", streamer.regions.keys())
	print("saved road shots")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
