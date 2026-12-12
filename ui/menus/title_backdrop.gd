class_name TitleBackdrop
extends Control
## The main menu picture: a sunset sky, rolling hills with pines, Smalltowne's rooftops, and
## EnergyKnight leaning on the car (assets/ui/title_knight.png, a Meshy picture) on the right.

const KNIGHT := "res://assets/ui/title_knight.png"
const SKY_TOP := Color(0.32, 0.25, 0.52)
const SKY_MID := Color(0.86, 0.52, 0.62)
const SKY_LOW := Color(1.0, 0.78, 0.5)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	if ResourceLoader.exists(KNIGHT):
		var k := TextureRect.new()
		k.name = "Knight"
		k.texture = load(KNIGHT)
		k.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		k.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		k.anchor_left = 0.5
		k.anchor_right = 1.0
		k.anchor_top = 0.1
		k.anchor_bottom = 1.0
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(k)


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Sky: three bands blended top to bottom.
	var steps := 48
	for i in steps:
		var t := float(i) / steps
		var c := SKY_TOP.lerp(SKY_MID, t * 2.0) if t < 0.5 else SKY_MID.lerp(SKY_LOW, (t - 0.5) * 2.0)
		draw_rect(Rect2(0, h * 0.72 * t, w, h * 0.72 / steps + 1), c)
	draw_rect(Rect2(0, h * 0.72, w, h * 0.28), SKY_LOW)
	# The sun, low on the left.
	draw_circle(Vector2(w * 0.3, h * 0.6), h * 0.09, Color(1, 0.9, 0.62, 0.9))
	draw_circle(Vector2(w * 0.3, h * 0.6), h * 0.14, Color(1, 0.85, 0.6, 0.25))
	# Far hills, the town, near hills.
	_hills(h * 0.66, h * 0.05, Color(0.55, 0.42, 0.55), 3.0, 0.4)
	_pines(h * 0.68, 0.016, Color(0.36, 0.3, 0.42), 11)
	_town(h * 0.7)
	_hills(h * 0.76, h * 0.04, Color(0.34, 0.42, 0.33), 5.0, 1.7)
	_pines(h * 0.79, 0.03, Color(0.2, 0.3, 0.24), 23)
	_hills(h * 0.88, h * 0.03, Color(0.26, 0.36, 0.25), 2.0, 2.9)


func _hills(base: float, height: float, color: Color, waves: float, phase: float) -> void:
	var pts := PackedVector2Array()
	var n := 64
	for i in n + 1:
		var x := size.x * i / n
		var y := base - sin(i * waves * TAU / n + phase) * height - sin(i * waves * 2.3 * TAU / n) * height * 0.4
		pts.append(Vector2(x, y))
	pts.append(Vector2(size.x, size.y))
	pts.append(Vector2(0, size.y))
	draw_colored_polygon(pts, color)


func _pines(base: float, scale: float, color: Color, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := 0.0
	while x < size.x:
		var s := size.y * scale * rng.randf_range(0.7, 1.3)
		draw_colored_polygon(PackedVector2Array([Vector2(x - s * 0.5, base), Vector2(x + s * 0.5, base), Vector2(x, base - s * 2.2)]), color)
		x += rng.randf_range(s * 0.6, s * 2.5)


## Little rooftops between the far and near hills, left of the knight.
func _town(base: float) -> void:
	var u := size.y * 0.018
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var x := size.x * 0.08
	while x < size.x * 0.48:
		var bw := u * rng.randf_range(2.0, 3.6)
		var bh := u * rng.randf_range(1.6, 2.8)
		var wall := Color(0.62, 0.42, 0.42).lerp(Color(0.5, 0.45, 0.6), rng.randf())
		draw_rect(Rect2(x, base - bh, bw, bh), wall)
		draw_colored_polygon(PackedVector2Array([Vector2(x - u * 0.3, base - bh), Vector2(x + bw + u * 0.3, base - bh), Vector2(x + bw * 0.5, base - bh - u * 1.4)]), Color(0.35, 0.22, 0.28))
		if rng.randf() < 0.6:
			draw_rect(Rect2(x + bw * 0.4, base - bh * 0.6, u * 0.5, u * 0.5), Color(1, 0.85, 0.5))
		x += bw + u * rng.randf_range(0.3, 1.5)
