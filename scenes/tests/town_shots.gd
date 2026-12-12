extends Node
## Renders Smalltowne from fixed cameras: overview, each building (inside and out), the exits, night.
##   godot --path . res://scenes/tests/town_shots.tscn -- <output folder>

var _out := "user://"
var _town: Node3D
var _cam: Camera3D


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	GameState.set_flag("made_character", true)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.day = 1
	_set_stage(Clock.Stage.MIDDAY)
	_cam = Camera3D.new()
	_cam.fov = 70
	_cam.far = 600
	add_child(_cam)
	_cam.make_current()
	await _frames(20)
	var tavern: Node3D = _town.get_node("Tavern")
	var up := 0.15 + 3.5
	var nw := Smalltowne_dir(315)
	var views: Array = [
		["01_overview", Vector3(25, 170, 75), Vector3(20, 0, 5)],
		["02_arrival", Vector3(0, 1.8, 30), Vector3(0, 2.5, 0)],
		["03_magicburger", Vector3(14, 6, -8), Vector3(0, 2, -28)],
		["04_drive_through", Vector3(-22, 5, -16), Vector3(-8, 1, -32)],
		["05_tavern", Vector3(12, 5, 12), Vector3(34, 3, 4)],
		["06_tavern_bar", tavern.to_global(Vector3(-5, 1.8, 6)), tavern.to_global(Vector3(3, 1.0, -5))],
		["07_tavern_room", tavern.to_global(Vector3(4, up + 1.7, 3)), tavern.to_global(Vector3(-3, up, -5.5))],
		["08_job_center_day1", Vector3(30, 3, -27), Vector3(30, 2, -46)],
		["09_mysticaleast", Vector3(-27.5, 1.8, 2.5), Vector3(-32, 1, -1)],
		["10_park", Vector3(-1, 4, 45), Vector3(-9, 0.5, 30)],
		["11_gas_and_globbys", nw * 36 + Vector3(0, 9, 0), nw * 58],
		["12_horse_breeder", Vector3(88, 8, -4), Vector3(110, 0, -30)],
		["13_starting_hill", Vector3(0, 4, 82), Vector3(0, 4, 112)],
		["14_road_closed", Smalltowne_dir(225) * 88 + Vector3(0, 2.5, 0), Smalltowne_dir(225) * 104],
	]
	var env: Environment = (_town.get_node("WorldEnvironment") as WorldEnvironment).environment
	env.fog_enabled = false
	await _view(views[0][0], views[0][1], views[0][2])
	env.fog_enabled = true
	for v: Array in views.slice(1):
		await _view(v[0], v[1], v[2])
	Clock.day = 2
	_set_stage(Clock.Stage.MORNING)
	for d: VenueDoor in _doors():
		d.refresh()
	await _view("15_job_center_day2", Vector3(30, 3, -27), Vector3(30, 2, -46))
	_set_stage(Clock.Stage.NIGHT)
	await _view("16_night_roundabout", Vector3(4, 2.2, 27), Vector3(0, 2, 0))
	await _view("17_night_terrace", Vector3(12, 3, -10), Vector3(0, 1.5, -26))
	_set_stage(Clock.Stage.MIDNIGHT)
	await _view("18_midnight_overview", Vector3(25, 60, 60), Vector3(5, 0, -5))
	# Rosie's cottage, and Rosie on her dates.
	var cottage: Node3D = _town.get_node("RosieCottage")
	var dates: Node = _town.get_node("Dates")
	dates.process_mode = Node.PROCESS_MODE_DISABLED
	var rosie: Node3D = _town.get_node("Rosie")
	_set_stage(Clock.Stage.MIDDAY)
	await _view("19_rosie_cottage", Vector3(-3, 3, 38), Vector3(-10, 1.5, 50))
	rosie.place_at(dates.spots.cottage[0], dates.spots.cottage[1])
	await _view("20_cottage_inside", cottage.to_global(Vector3(2.8, 1.7, 2.6)), cottage.to_global(Vector3(-1.5, 0.8, -1.5)))
	rosie.place_at(dates.spots.park[0], dates.spots.park[1])
	_set_stage(Clock.Stage.AFTERNOON)
	await _view("21_date_park", dates.spots.park[0] + Vector3(-3.5, 1.6, 1.5), dates.spots.park[0] + Vector3(0, 1.1, 0))
	rosie.place_at(dates.spots.terrace[0], dates.spots.terrace[1])
	_set_stage(Clock.Stage.EVENING)
	await _view("22_date_terrace", dates.spots.terrace[0] + Vector3(0.5, 1.7, 3.8), dates.spots.terrace[0] + Vector3(0, 1.1, 0))
	rosie.place_at(dates.spots.tavern[0], dates.spots.tavern[1])
	_set_stage(Clock.Stage.NIGHT)
	await _view("23_date_tavern", tavern.to_global(Vector3(-2.5, 1.8, 7.0)), dates.spots.tavern[0] + Vector3(0, 1.1, 0))
	print("saved town shots")
	get_tree().quit()


static func Smalltowne_dir(a: float) -> Vector3:
	var r := deg_to_rad(a)
	return Vector3(sin(r), 0, -cos(r))


func _doors() -> Array:
	return _town.find_children("*", "VenueDoor", true, false)


func _set_stage(s: Clock.Stage) -> void:
	Clock.stage = s
	Clock.stage_time = Clock.STAGE_LENGTH * 0.5
	if _town:
		for l: StreetLamp in _town.find_children("*", "StreetLamp", true, false):
			l.refresh()


func _view(file: String, from: Vector3, at: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP if absf((at - from).normalized().y) < 0.99 else Vector3.FORWARD)
	await _frames(15)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + "/" + file + ".png")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
