extends Node
## Phase 13 look pass: Smalltowne at all 7 time stages, from a street view and from the hill.
##   godot --path . res://scenes/tests/look_shots.tscn -- <output folder>

var _out := "user://"
var _town: Node3D
var _cam: Camera3D


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	GameState.set_flag("made_character", true)
	StoryDirector.force_on = false
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	_cam = Camera3D.new()
	_cam.fov = 75
	_cam.far = 600
	add_child(_cam)
	_cam.make_current()
	var hud := _town.get_node("Player/HUD") as CanvasLayer
	hud.visible = false
	for s in Clock.STAGE_COUNT:
		_set_stage(s)
		var n := "%d_%s" % [s, Clock.STAGE_NAMES[s].to_lower()]
		await _view("look_%s_street.png" % n, Vector3(14, 1.7, 14), Vector3(30, 2.5, 2))
		await _view("look_%s_hill.png" % n, Vector3(0, 7.5, 108), Vector3(0, 2, 20))
	print("saved look shots")
	get_tree().quit()


func _set_stage(s: int) -> void:
	Clock.stage = s as Clock.Stage
	Clock.stage_time = Clock.STAGE_LENGTH * 0.5
	for l: StreetLamp in _town.find_children("*", "StreetLamp", true, false):
		l.refresh()


func _view(file: String, from: Vector3, at: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP)
	for i in 15:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + "/" + file)
