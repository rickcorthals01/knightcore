class_name SignPost
extends StaticBody3D
## A wooden post with arrow boards (GDD §28). What they say comes from StreetMap.arrows().

const WOOD := Color(0.4, 0.27, 0.16)
const BOARD := Color(0.62, 0.45, 0.28)
const BOARD_H := 0.34
const LOWEST := 2.15

## [[text, yaw in the town's space]], for tests.
var arrows: Array = []


static func make(list: Array) -> SignPost:
	var s := SignPost.new()
	s.add_to_group("signposts")
	var n := list.size()
	var height := LOWEST + n * (BOARD_H + 0.06) + 0.1
	var post := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.07
	cyl.bottom_radius = 0.09
	cyl.height = height
	cyl.radial_segments = 8
	post.mesh = cyl
	post.material_override = _paint(WOOD)
	post.position.y = height * 0.5
	s.add_child(post)
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.12
	shape.height = height
	col.shape = shape
	col.position.y = height * 0.5
	s.add_child(col)
	for i in n:
		var d: Vector2 = list[i][1]
		var b := _board(String(list[i][0]))
		b.rotation.y = atan2(-d.y, d.x)  # the board's +x is where it points
		b.position.y = height - 0.1 - (i + 0.5) * (BOARD_H + 0.06)
		s.add_child(b)
		s.arrows.append([list[i][0], d])
	return s


static func _paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


static func _board(text: String) -> Node3D:
	var b := Node3D.new()
	var long := maxf(1.3, 0.35 + text.length() * 0.135)
	var plank := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(long, BOARD_H, 0.05)
	plank.mesh = box
	plank.visibility_range_end = 130.0
	plank.material_override = _paint(BOARD)
	plank.position.x = long * 0.5 - 0.15
	b.add_child(plank)
	var tip := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(BOARD_H, 0.26, 0.05)
	tip.mesh = prism
	tip.visibility_range_end = 130.0
	tip.material_override = plank.material_override
	tip.rotation.z = -PI * 0.5
	tip.position.x = long - 0.15 + 0.13
	b.add_child(tip)
	for side: float in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = text
		l.font_size = 56
		l.pixel_size = 0.0045
		l.outline_size = 0
		l.modulate = Color(0.12, 0.07, 0.03)
		l.double_sided = false
		l.position = Vector3(long * 0.5 - 0.08, 0, side * 0.032)
		l.rotation.y = 0.0 if side > 0.0 else PI
		l.visibility_range_end = 45.0
		b.add_child(l)
	return b
