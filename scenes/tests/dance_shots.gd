extends Node3D
## Renders the dances from the front and the side, a few moments of each.
## Add "play" to play each one twice instead (with --write-movie file.avi for a video).
##   godot --path . res://scenes/tests/dance_shots.tscn -- <output folder>

func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.75, 0.8, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 200, 0)
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(6, 6)
	add_child(floor_)
	var models := []
	for k in 2:
		var m := CharacterModel.new("female")
		m.set_look(Looks.from_choice({"body": 1, "hair": 2, "hair_color": 3, "face": 1}))
		m.set_region_color(CharacterModel.Region.CHEST, Color(1.0, 0.4, 0.7))
		m.set_region_color(CharacterModel.Region.LEGS, Color(0.15, 0.1, 0.15))
		m.position.x = 0.75 - 1.5 * k
		m.rotation.y = PI * 0.5 * k
		add_child(m)
		models.append(m)
	var cam := Camera3D.new()
	cam.fov = 35
	cam.position = Vector3(0, 1.0, -3.6)
	cam.rotation.y = PI
	add_child(cam)
	await get_tree().process_frame
	if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "play":
		for d in [1, 2, 3]:
			for m: CharacterModel in models:
				m.play("dance_%d" % d, 0.2)
			for i in int(models[0].clip_length("dance_%d" % d) * 2.0 * Engine.get_frames_per_second() if not OS.has_feature("movie") else models[0].clip_length("dance_%d" % d) * 60.0):
				await get_tree().process_frame
		get_tree().quit()
		return
	for d in [1, 2, 3]:
		var clip := "dance_%d" % d
		var length: float = models[0].clip_length(clip)
		for s in 8:
			for m: CharacterModel in models:
				m.play(clip, 0.0)
				m.anim.seek(length * s / 8.0, true)
				m.anim.pause()
			for i in 3:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/d%d_%d.png" % [out, d, s])
		print(clip, " ", length)
	get_tree().quit()
