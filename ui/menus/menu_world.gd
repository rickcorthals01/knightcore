class_name MenuWorld
extends Node3D
## The live world behind the main menu (GDD §18): the place of your newest save, at that time of day, with
## everyone in it but you, seen by a camera that stands still. Time stands still too and nothing is saved.
## Only Smalltowne has a shot so far, so every save shows Smalltowne.

signal ready_to_show

## place -> [where the camera stands, what it looks at, field of view]
const SHOTS := {
	"smalltowne": [Vector3(25, 7, 18), Vector3(-6, 2.5, 1), 65.0],
}
## These stop while the menu is open: time, and what runs out with it.
const FROZEN: Array[String] = ["Clock", "Buffs", "PlayerStats", "Consumption"]

var camera: Camera3D
var level: Node3D
var place := "smalltowne"
var _modes := {}


func _ready() -> void:
	for n in FROZEN:
		var system := get_node("/root/" + n)
		_modes[n] = system.process_mode
		system.process_mode = Node.PROCESS_MODE_DISABLED
	_load.call_deferred()


func _exit_tree() -> void:
	for n: String in _modes:
		get_node("/root/" + n).process_mode = _modes[n]


func _load() -> void:
	ResourceLoader.load_threaded_request(SaveSystem.FIRST_LEVEL)
	while ResourceLoader.load_threaded_get_status(SaveSystem.FIRST_LEVEL) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var scene := ResourceLoader.load_threaded_get(SaveSystem.FIRST_LEVEL) as PackedScene
	if scene == null or not is_inside_tree():
		return
	var shot: Array = SHOTS[place]
	SaveSystem.prepare_menu_world(shot[0])
	level = scene.instantiate() as Node3D
	var player := level.get_node("Player") as Player
	player.process_mode = Node.PROCESS_MODE_DISABLED  # no keys, no falling
	add_child(level)
	MouseGrab.free_mouse()
	_hide_you(player)
	player.global_position = shot[0]
	var story := level.get_node_or_null("Story")
	if story:
		story.process_mode = Node.PROCESS_MODE_DISABLED
	camera = Camera3D.new()
	camera.fov = shot[2]
	camera.far = 1500.0
	add_child(camera)
	camera.look_at_from_position(shot[0], shot[1])
	camera.make_current()
	for i in 20:  # let people find their places and the shaders load
		await get_tree().process_frame
		if not is_inside_tree():
			return
	MouseGrab.free_mouse()
	ready_to_show.emit()


## You aren't in the picture: no body, no bars, no bumping into anyone.
func _hide_you(player: Player) -> void:
	player.visible = false
	player.collision_layer = 0
	player.collision_mask = 0
	for layer: Node in level.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	player.music.process_mode = Node.PROCESS_MODE_ALWAYS  # but you do hear the town's tune
