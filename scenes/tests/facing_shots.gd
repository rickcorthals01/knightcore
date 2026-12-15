extends Node3D
## Which way do people face? Everyone stands at yaw 0; one picture from their -Z side, one from +Z.
##   godot --screen 1 --path . res://scenes/tests/facing_shots.tscn -- <folder>


func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.9, 0.5 + PI, 0)
	add_child(fill)
	var i := 0
	for n: NPC in [People.energy_knight(), People.tessa(), People.wizard(), People.morwen()]:
		add_child(n)
		n.set_physics_process(false)
		n.place_at(Vector3(i * 1.2 - 1.8, 0, 0), 0.0)
		n.model.play("walk", 0.0, 1.0)
		i += 1
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	for side: float in [-1.0, 1.0]:
		cam.look_at_from_position(Vector3(0, 1.4, side * 4.0), Vector3(0, 1.0, 0))
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir + ("from_minus_z.png" if side < 0 else "from_plus_z.png"))
	get_tree().quit()
