extends Node3D
## Look test: a small grey-box street used to compare render resolutions and the PS1 shader.
## Command-line options (after "--"):
##   --ps1            use the PS1 shader instead of normal materials
##   --orbit          slowly orbit the camera (for videos)
##   --shot=PATH      save one screenshot, scaled to 1280x720, then quit

const PS1_SHADER := preload("res://assets/shaders/ps1.gdshader")

var _use_ps1 := false
var _orbit := false
var _shot_path := ""
var _camera: Camera3D
var _time := 0.0
var _frames := 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--ps1":
			_use_ps1 = true
		elif arg == "--orbit":
			_orbit = true
		elif arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
	_build_world()


func _process(delta: float) -> void:
	_time += delta
	if _orbit:
		var angle := _time * 0.35
		_camera.position = Vector3(sin(angle) * 14.0, 3.5, cos(angle) * 14.0)
		_camera.look_at(Vector3(0, 1.2, 0))
	_frames += 1
	if _shot_path != "" and _frames == 20:
		var img := get_viewport().get_texture().get_image()
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
		img.save_png(_shot_path)
		get_tree().quit()


func _checker(a: Color, b: Color, size: int = 64, cell: int = 8) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var odd := ((x / cell) + (y / cell)) % 2 == 1
			# Slight noise so it reads as a texture, not a flat pattern.
			var c := b if odd else a
			c = c.darkened(randf() * 0.08)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _material(tex: ImageTexture, uv_scale: Vector2) -> Material:
	if _use_ps1:
		var sm := ShaderMaterial.new()
		sm.shader = PS1_SHADER
		sm.set_shader_parameter("albedo_tex", tex)
		sm.set_shader_parameter("uv_scale", uv_scale)
		return sm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1)
	return m


func _add_mesh(mesh: Mesh, mat: Material, pos: Vector3, rot_y: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	add_child(mi)


func _build_world() -> void:
	seed(42)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.5, 0.78)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.85)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.78, 0.85)
	env.fog_density = 0.01
	env.fog_sky_affect = 0.25
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var grass := _checker(Color(0.33, 0.52, 0.25), Color(0.29, 0.47, 0.22))
	var road := _checker(Color(0.42, 0.42, 0.44), Color(0.36, 0.36, 0.38))
	var wall := _checker(Color(0.85, 0.78, 0.62), Color(0.72, 0.62, 0.48), 64, 16)
	var roof := _checker(Color(0.62, 0.22, 0.16), Color(0.5, 0.17, 0.12), 64, 8)
	var stone := _checker(Color(0.6, 0.6, 0.62), Color(0.5, 0.5, 0.53), 64, 16)
	var cloth := _checker(Color(0.8, 0.62, 0.2), Color(0.7, 0.5, 0.15), 64, 32)

	# Big ground quads (one polygon each) show PS1 texture warping clearly.
	var ground := PlaneMesh.new()
	ground.size = Vector2(80, 80)
	_add_mesh(ground, _material(grass, Vector2(40, 40)), Vector3.ZERO)
	var street := PlaneMesh.new()
	street.size = Vector2(6, 80)
	_add_mesh(street, _material(road, Vector2(3, 40)), Vector3(0, 0.02, 0))

	var house := BoxMesh.new()
	house.size = Vector3(5, 3.5, 5)
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(5.6, 2.0, 5.6)
	for i in 3:
		for side: float in [-1.0, 1.0]:
			var pos := Vector3(side * 7.0, 1.75, -12.0 + i * 9.0)
			_add_mesh(house, _material(wall, Vector2(2, 2)), pos)
			_add_mesh(roof_mesh, _material(roof, Vector2(2, 2)), pos + Vector3(0, 2.75, 0))

	# The fountain: a stone ring with a statue on top.
	var basin := CylinderMesh.new()
	basin.top_radius = 2.0
	basin.bottom_radius = 2.2
	basin.height = 0.8
	basin.radial_segments = 10
	_add_mesh(basin, _material(stone, Vector2(3, 1)), Vector3(0, 0.4, 2))
	var statue := CapsuleMesh.new()
	statue.radius = 0.45
	statue.height = 2.2
	statue.radial_segments = 8
	statue.rings = 2
	_add_mesh(statue, _material(stone, Vector2(1, 1)), Vector3(0, 1.9, 2))

	# A person, for scale.
	var person := CapsuleMesh.new()
	person.radius = 0.35
	person.height = 1.8
	person.radial_segments = 8
	person.rings = 2
	_add_mesh(person, _material(cloth, Vector2(1, 1)), Vector3(1.8, 0.9, 6))

	_camera = Camera3D.new()
	_camera.position = Vector3(3.0, 2.2, 12.0)
	add_child(_camera)
	_camera.look_at(Vector3(0, 1.4, 0))
	_camera.current = true
