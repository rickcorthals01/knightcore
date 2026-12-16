extends Node3D
## One tree of each kind from six sides, and a count of faces that point the wrong way (those are
## see-through from outside). Windowed:
##   godot --screen 1 --path . res://scenes/tests/tree_shots.tscn -- <folder>


func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.9, 0.3, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	for v in 3:
		var wrong := _wrong_faces(WorldLook.trees()[v][0])
		print("%s tree %d: %d of %d trunk faces point inwards" % ["PASS   " if wrong[0] == 0 else "FAIL   ", v, wrong[0], wrong[1]])
	WorldLook.mesh(self, WorldLook.trees()[0][0], Vector3.ZERO, WorldLook.material("bark", 2.6, Color(1.75, 1.5, 1.2)))
	WorldLook.mesh(self, WorldLook.trees()[0][1], Vector3.ZERO, WorldLook.leaf_material(Color(1.1, 1.35, 0.85)))
	var sheet := Image.create(1500, 1128, false, Image.FORMAT_RGB8)
	for i in 6:
		var a := TAU * i / 6.0
		cam.position = Vector3(cos(a) * 7.0, 1.7, sin(a) * 7.0)
		cam.look_at(Vector3(0, 3.6, 0))
		for f in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(500, 564, Image.INTERPOLATE_BILINEAR) if im.get_width() < im.get_height() else im.resize(1002, 564)
		sheet.blit_rect(im, Rect2i((im.get_width() - 500) / 2, 0, 500, 564), Vector2i(i % 3 * 500, i / 3 * 564))
	sheet.save_png(dir + "/tree_sides.png")
	get_tree().quit()


## A ray from outside straight at a face must hit its drawn side: clockwise seen from there.
func _wrong_faces(m: Mesh) -> Array:
	var f := m.get_faces()
	var wrong := 0
	for i in range(0, f.size(), 3):
		if (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length() < 0.00001:
			continue  # (the tips)
		# Only this limb: the trunk is the first 96 faces, each branch 24.
		var n := i / 3
		var from := 0 if n < 96 else 96 + (n - 96) / 24 * 24
		var to := 96 if n < 96 else from + 24
		var mid := (f[i] + f[i + 1] + f[i + 2]) / 3.0
		var drawn := -(f[i + 1] - f[i]).cross(f[i + 2] - f[i]).normalized()
		# Going out along the drawn side, an odd number of other faces in the way means it points inwards.
		var hits := 0
		for j in range(from * 3, to * 3, 3):
			if j != i and Geometry3D.ray_intersects_triangle(mid + drawn * 0.001, drawn, f[j], f[j + 1], f[j + 2]) != null:
				hits += 1
		if hits % 2 == 1:
			wrong += 1
	return [wrong, f.size() / 3]
