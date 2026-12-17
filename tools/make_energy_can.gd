extends SceneTree
## Makes the energy drink can out of the user's own picture (assets/models/energy_drink/picture.png):
## a 12-sided can with the picture wrapped round the front and again round the back, and its icon.
##   godot --headless --path . --script res://tools/make_energy_can.gd      (then import, and run it again)
## The shop shelves use the same picture: tools/make_shop_pictures.gd.

const DIR := "res://assets/models/energy_drink/"
## The can in the picture: its middle, and [row, half as wide] from top to bottom.
const MID := 318.5
const SHAPE := [[34, 95.0], [48, 96.0], [94, 117.0], [99, 120.5], [574, 120.5], [600, 97.0], [607, 86.0]]
const TOP := 28
const SIZE := Vector2i(242, 584)
const LID := 64
const SIDES := 12
## Metres tall, about the size of a tall half-litre can.
const TALL := 0.165

var _pic: Image
var _scale := 0.0


func _initialize() -> void:
	_pic = Image.load_from_file(DIR + "picture.png")
	_pic.convert(Image.FORMAT_RGBA8)
	var sheet := Image.create(SIZE.x + LID + 8, SIZE.y, false, Image.FORMAT_RGB8)
	sheet.blit_rect(flat(_pic), Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
	_lid(sheet, Vector2i(SIZE.x + 4, 4))
	sheet.save_png(ProjectSettings.globalize_path(DIR + "can.png"))
	_icon()
	if ResourceLoader.exists(DIR + "can.png"):
		_model()
	else:
		print("import, then run this again for the model")
	quit()


## Just the can, with its edge colours in the corners where the picture's background was.
static func flat(pic: Image) -> Image:
	var out := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	for y in SIZE.y:
		var half := half_at(y + TOP) - 5.0
		for x in SIZE.x:
			var px := clampf(x + MID - SIZE.x * 0.5, MID - half, MID + half)
			out.set_pixel(x, y, pic.get_pixel(int(px), clampi(y + TOP, 34, 604)))
	return out


static func half_at(y: float) -> float:
	for i in SHAPE.size() - 1:
		if y <= SHAPE[i + 1][0]:
			return lerpf(SHAPE[i][1], SHAPE[i + 1][1], clampf(inverse_lerp(SHAPE[i][0], SHAPE[i + 1][0], y), 0.0, 1.0))
	return SHAPE[-1][1]


## The top: a sunken grey plate with the hole and the ring to pull.
func _lid(im: Image, at: Vector2i) -> void:
	for y in LID:
		for x in LID:
			var p := (Vector2(x / 2 * 2, y / 2 * 2) + Vector2.ONE - Vector2.ONE * LID * 0.5) / (LID * 0.5)
			var v := 0.62 + 0.1 * p.x - 0.06 * p.y
			if p.length() > 0.9:
				v -= 0.16
			if Vector2(p.x / 0.34, (p.y - 0.42) / 0.27).length() < 1.0:
				v = 0.34
			var ring := Vector2(p.x / 0.22, (p.y + 0.12) / 0.34).length()
			if ring < 1.0:
				v = 0.8 if ring > 0.5 or p.y > -0.05 else 0.45
			im.set_pixel(at.x + x, at.y + y, Color(v, v, v * 1.02))


## The hotbar picture: only the can, no background.
func _icon() -> void:
	var im := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for y in SIZE.y:
		var half := half_at(y + TOP) - 2.0
		for x in SIZE.x:
			if absf(x - SIZE.x * 0.5) < half and y + TOP >= 33 and y + TOP <= 606:
				im.set_pixel(x, y, _pic.get_pixel(int(x + MID - SIZE.x * 0.5), y + TOP))
	im.resize(60, 145, Image.INTERPOLATE_LANCZOS)
	im.save_png(ProjectSettings.globalize_path(DIR + "icon.png"))


func _model() -> void:
	_scale = TALL / (SHAPE[-1][0] - SHAPE[0][0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SIDES:
		var a := TAU * i / SIDES
		var b := TAU * (i + 1) / SIDES
		var front := cos((a + b) * 0.5) > 0.0
		for k in SHAPE.size() - 1:
			var hi: Array = SHAPE[k]
			var lo: Array = SHAPE[k + 1]
			_face(st, [_at(a, hi), _at(b, hi), _at(b, lo), _at(a, lo)], [_uv(a, hi, front), _uv(b, hi, front), _uv(b, lo, front), _uv(a, lo, front)])
		# The rim, the step down and the plate; and the bottom.
		var grey := _px(Vector2(SIZE.x * 0.5, 12))
		var rim := [SHAPE[0][0], 84.0]
		var low := [SHAPE[0][0] + 9, 81.0]
		_face(st, [_at(a, rim), _at(b, rim), _at(b, SHAPE[0]), _at(a, SHAPE[0])], [grey, grey, grey, grey])
		_face(st, [_at(a, low), _at(b, low), _at(b, rim), _at(a, rim)], [grey, grey, grey, grey])
		_face(st, [_at(0, [low[0], 0.0]), _at(0, [low[0], 0.0]), _at(b, low), _at(a, low)], [_on_lid(0, 0), _on_lid(0, 0), _on_lid(b, 1), _on_lid(a, 1)])
		var foot: Array = SHAPE[-1]
		var dark := _px(Vector2(SIZE.x * 0.5, SIZE.y - 12))
		_face(st, [_at(a, foot), _at(b, foot), _at(0, [foot[0], 0.0]), _at(0, [foot[0], 0.0])], [dark, dark, dark, dark])
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(DIR + "can.png")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.45
	mat.metallic_specular = 0.6
	st.set_material(mat)
	var can := MeshInstance3D.new()
	can.name = "EnergyCan"
	can.mesh = st.commit()
	var scene := PackedScene.new()
	scene.pack(can)
	print("saved: ", ResourceSaver.save(scene, DIR + "can.tscn"), "  ", can.get_aabb().size)
	can.free()


## A point on the can: 0 = the middle of the front (+Z). Its middle is at the origin.
func _at(angle: float, row: Array) -> Vector3:
	var middle: float = (SHAPE[0][0] + SHAPE[-1][0]) * 0.5
	return Vector3(sin(angle) * row[1], middle - row[0], cos(angle) * row[1]) * _scale


func _uv(angle: float, row: Array, front: bool) -> Vector2:
	return _px(Vector2(SIZE.x * 0.5 + sin(angle) * (row[1] - 4.0) * (1.0 if front else -1.0), row[0] - TOP))


func _on_lid(angle: float, far: float) -> Vector2:
	return _px(Vector2(SIZE.x + 4, 4) + Vector2.ONE * LID * 0.5 + Vector2(sin(angle), cos(angle)) * far * (LID * 0.5 - 1.0))


func _px(p: Vector2) -> Vector2:
	return p / Vector2(SIZE.x + LID + 8, SIZE.y)


## Top left, top right, bottom right, bottom left, seen from outside (flat, like the picture's sides).
func _face(st: SurfaceTool, p: Array, uv: Array) -> void:
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		var n: Vector3 = ((p[t[2]] - p[t[0]]) as Vector3).cross(p[t[1]] - p[t[0]])
		if n.length() < 1e-9:
			continue
		for i: int in t:
			st.set_normal(n.normalized())
			st.set_uv(uv[i])
			st.add_vertex(p[i])
