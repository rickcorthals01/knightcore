extends Node
## The whole built world from straight above, as it really is in the game: everything loaded at
## once, no fog. One picture of it all and one of each place.
##   godot --path . res://scenes/tests/aerial_shots.tscn -- <output folder>

var _out := "user://"
var _view: SubViewport
var _cam: Camera3D


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	var town: Node3D = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(town)
	var player: Node3D = town.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	(player.get_node("HUD") as CanvasLayer).visible = false
	for i in 10:
		await get_tree().process_frame
	var streamer: RegionStreamer = town.get_node("Regions")
	streamer.process_mode = Node.PROCESS_MODE_DISABLED
	for spec: Array in streamer._specs:
		if not streamer.regions.has(spec[0]):
			await streamer._load(spec[0], spec[1], spec[2], false)
	streamer.coven = Coven.new()
	town.add_child(streamer.coven)
	streamer.coven.build()
	streamer.city = streamer._new_city()
	await streamer.city.build(false)
	for i in 400:
		if streamer.regions.values().all(func(r: RoadRegion) -> bool: return r.ready_to_use):
			break
		await get_tree().process_frame
	for g: GeometryInstance3D in town.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = 0.0
	_view = SubViewport.new()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.world_3d = town.get_world_3d()
	add_child(_view)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.rotation = Vector3(-PI * 0.5, 0, 0)  # straight down, north up
	_cam.near = 1.0
	_cam.far = 1500.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.2, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.75
	_cam.environment = env
	_view.add_child(_cam)
	# [name, middle (x, z), metres across, metres down, pixels across]
	var coven := Coven.to_world(Vector3(0, 0, Coven.AREA_Z * 0.5))
	var city := City.to_world(Vector3(30, 0, 47))
	for shot: Array in [
		["world", Vector2(420, -2600), 2900.0, 5700.0, 1600],
		["smalltowne", Vector2(25, 25), 270.0, 260.0, 1400],
		["creepy", Vector2(coven.x + 40, coven.z), 420.0, 320.0, 1400],
		["mountain_start", Vector2(-640, -2620), 260.0, 340.0, 1200],
		["city", Vector2(city.x, city.z), 980.0, 980.0, 1500],
	]:
		_view.size = Vector2i(shot[4], roundi(shot[4] * shot[3] / shot[2]))
		_cam.size = shot[3]
		_cam.position = Vector3(shot[1].x, 700, shot[1].y)
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_view.get_texture().get_image().save_png(_out + "/air_%s.png" % shot[0])
		print("shot ", shot[0])
	get_tree().quit()
