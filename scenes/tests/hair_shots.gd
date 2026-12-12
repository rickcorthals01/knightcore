extends Node3D
## Close-ups of every hairstyle and beard on both bodies, plus a small and a big person.
##   godot --path . res://scenes/tests/hair_shots.tscn -- <output folder>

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
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 20, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.current = true
	var rows := [
		["male", ["none", "short", "long"], ["none", "full", "goatee"]],
		["female", ["none", "long", "bob", "sleek", "short"], ["none"]],
		["walk", ["short", "long", "none", "short"], ["full", "goatee"]],
		["side", ["none", "short", "long"], ["full", "goatee"]],
	]
	for row: Array in rows:
		var models: Array[CharacterModel] = []
		var i := 0
		for hair: String in row[1]:
			for beard: String in row[2]:
				var m := CharacterModel.new()
				add_child(m)
				if row[0] == "side":
					m.rotation.y = -PI * 0.5
				if row[0] == "walk":
					m.scale = Vector3.ONE * [0.72, 1.0, 1.18][i % 3]
				m.set_look({"body": "male" if row[0] in ["walk", "side"] else row[0], "hair": hair, "hair_color": Looks.COLORS[i % Looks.COLORS.size()], "beard": beard, "beard_color": Looks.COLORS[(i + 3) % Looks.COLORS.size()], "skin": Looks.FACES[i % Looks.FACES.size()]})
				m.position = Vector3(i * 0.7, 0, 0)
				if row[0] == "walk":
					m.play(["walk", "run", "idle"][i % 3])
				models.append(m)
				i += 1
		cam.position = Vector3((i - 1) * 0.35, 1.7, -(2.6 + i * 0.1))
		cam.rotation = Vector3(-0.08, PI, 0)
		for t in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out + "/hair_%s.png" % row[0])
		for m in models:
			m.queue_free()
		await get_tree().process_frame
	print("saved hair shots")
	get_tree().quit()
