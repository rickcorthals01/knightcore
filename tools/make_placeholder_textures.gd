extends SceneTree
## Generates simple placeholder textures for grey-box levels.
## Run from the project folder with:
##   godot --headless --script res://tools/make_placeholder_textures.gd

func _init() -> void:
	# A 1-metre grid tile: light fill, faint 25 cm lines, a soft 1 m border (lightened in Phase 13).
	# Materials tint it with albedo_color, so one texture serves every surface.
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var c := Color(0.82, 0.82, 0.82)
			if x % 16 == 0 or y % 16 == 0:
				c = Color(0.78, 0.78, 0.78)
			if x == 0 or y == 0 or x == size - 1 or y == size - 1:
				c = Color(0.68, 0.68, 0.68)
			img.set_pixel(x, y, c)
	var err := img.save_png("res://assets/textures/grid_1m.png")
	print("grid_1m.png: ", error_string(err))
	quit()
