extends Node3D
## Renders the female body: hair, faces, her own clips and the borrowed male clips, and a ragdoll.
## Pass an output folder after --.

var _out := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.35, 0.38, 0.45)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var looks := [
		{"body": "male", "hair": "short", "hair_color": Looks.COLORS[1], "beard": "full", "beard_color": Looks.COLORS[1]},
		{"body": "female", "hair": "none", "skin": Looks.FEMALE_FACES[0]},
		{"body": "female", "hair": "sleek", "hair_color": Looks.COLORS[0], "skin": Looks.FEMALE_FACES[0]},
		{"body": "female", "hair": "bob", "hair_color": Looks.COLORS[2], "skin": Looks.FEMALE_FACES[1]},
		{"body": "female", "hair": "bob", "hair_color": Looks.COLORS[3], "skin": Looks.FEMALE_FACES[2]},
	]
	var models := []
	for i in looks.size():
		var m := CharacterModel.new()
		add_child(m)
		m.position = Vector3((i - 2) * 1.2, 0, 0)
		m.rotation.y = PI
		m.set_look(looks[i])
		models.append(m)
	cam.position = Vector3(0, 1.0, 5.0)
	await _frames(5)
	for m: CharacterModel in models:
		m.anim.stop()
		m.skeleton.reset_bone_poses()
	await _frames(3)
	await _shot("f_rest")
	for m: CharacterModel in models:
		m.play("idle", 0.0, 1.0, true)
	cam.position = Vector3(0, 1.0, 5.0)
	await _frames(20)
	await _shot("f_lineup")
	for i in [2, 3, 4]:
		var x: float = models[i].position.x
		cam.position = Vector3(x + 0.35, 1.55, 0.9)
		cam.look_at(Vector3(x, 1.5, 0))
		await _shot("f_head_%d" % i)
	cam.position = Vector3(0, 1.0, 5.0)
	cam.rotation = Vector3.ZERO
	for clip: String in ["idle", "walk", "run", "flirt", "jab_right", "block", "hit", "stand_up", "sit", "drink"]:
		var length: float = models[2].clip_length(clip)
		for i in models.size():
			var t := length * (0.3 + 0.4 * float(i) / float(models.size()))
			models[i].anim.play(clip, 0.0)
			models[i].anim.seek(t, true)
			models[i].anim.pause()
		await _frames(3)
		await _shot("f_clip_" + clip)
	for m: CharacterModel in models:
		m.anim.play("idle", 0.0)
		m.anim.play()
	await _frames(5)
	var floor_body := StaticBody3D.new()
	var fc := CollisionShape3D.new()
	var fs := BoxShape3D.new()
	fs.size = Vector3(20, 0.2, 20)
	fc.shape = fs
	fc.position.y = -0.1
	floor_body.add_child(fc)
	add_child(floor_body)
	for i in models.size():
		models[i].start_ragdoll(self, Vector3.ZERO, Vector3(0, 1, 3 if i % 2 == 0 else -3))
	await get_tree().create_timer(2.5).timeout
	cam.position = Vector3(0, 2.6, 3.5)
	cam.look_at(Vector3(0, 0, 0))
	await _shot("f_ragdolls")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file + ".png"))
	print("saved ", file)
