class_name CharacterPreview
extends SubViewportContainer
## Shows your character (look and worn gear) standing still, facing you, in its own little 3D world.
## Used by the character screen and the character creator. Works while the game is paused.

var model: CharacterModel

var _viewport: SubViewport


func _init() -> void:
	stretch = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.65, 0.62, 0.6)
	_viewport.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 35, 0)
	_viewport.add_child(key)
	var cam := Camera3D.new()
	cam.name = "Camera"
	var cam_at := Vector3(0, 1.0, 3.3)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.95, 0) - cam_at), cam_at)
	cam.fov = 40.0
	_viewport.add_child(cam)
	model = CharacterModel.new()
	model.rotation.y = PI  # Face the camera.
	_viewport.add_child(model)
	refresh()


## A wider view (degrees; it starts at 40): you look smaller.
func step_back(view: float) -> void:
	(_viewport.get_node("Camera") as Camera3D).fov = view


## Shows the player's current look and gear.
func refresh() -> void:
	model.set_look(Looks.from_choice(GameState.appearance))
	model.wear(Equipment.slots, Equipment.dyes)


## Shows a look without saving it (the creator's choices).
func show_look(choice: Dictionary) -> void:
	model.set_look(Looks.from_choice(choice))

