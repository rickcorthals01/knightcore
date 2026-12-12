extends Node
## Frame rate at spots in Smalltowne, on the road and in the City: frame time (average and worst),
## draw calls and objects, looking 4 ways from each spot. Run windowed (it measures rendering):
##   godot --screen 1 --path . res://scenes/tests/perf_test.tscn
## Prints one line per spot; the worst spots are what the frame rate pass works on.

const SETTLE := 3.0  # seconds after arriving, for streaming to finish
const FRAMES_PER_LOOK := 45

var _town: Node3D
var _player: Player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	GameState.set_flag("made_character", true)
	GameState.set_flag("beat", 14)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	await _seconds(2.0)
	var spots: Array = [["Smalltowne roundabout", Vector3(0, 1.0, 30)]]
	for f: float in [0.15, 0.5, 0.85]:
		spots.append(["Road %d%%" % int(f * 100), RoadPath.centre(RoadPath.length() * f) + Vector3(0, 1.0, 0)])
	for label: String in ["City", "City Hospital", "Arms Shop", "Wizard Guild", "Knight Hall", "Shady district", "Gentleman's Club", "City gas station"]:
		spots.append([label, City.to_world(City.place(label) + Vector3(0, 0.7, 0))])
	var night: Array = [["City (night)", City.to_world(City.place("City") + Vector3(0, 0.7, 0))]]
	var results: Array = []
	for s: Array in spots:
		results.append(await _measure(s[0], s[1]))
	Clock.set_stage(Clock.Stage.NIGHT)
	for s: Array in night:
		results.append(await _measure(s[0], s[1]))
	print("\nspot                      avg ms   worst ms   draw calls   objects   primitives")
	for r: Dictionary in results:
		print("%-24s %7.2f %10.2f %12d %9d %12d" % [r.label, r.avg, r.worst, r.draws, r.objects, r.prims])
	get_tree().quit()


func _measure(label: String, at: Vector3) -> Dictionary:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	var streamer := get_tree().get_first_node_in_group("region_streamer")
	if streamer:
		streamer.update_now()
	await _seconds(SETTLE)
	var total := 0.0
	var worst := 0.0
	var n := 0
	var draws := 0
	var objects := 0
	var prims := 0
	for look in 4:
		_player.rotation.y = look * PI * 0.5
		await _frames(5)
		for f in FRAMES_PER_LOOK:
			var t := Time.get_ticks_usec()
			await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			total += ms
			worst = maxf(worst, ms)
			n += 1
			draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			objects = maxi(objects, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
			prims = maxi(prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	return {"label": label, "avg": total / n, "worst": worst, "draws": draws, "objects": objects, "prims": prims}


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
