class_name MapBoard
extends Interactable
## A board with the town's map on it (GDD §28). Use it to read the map (MapUI).

const SIZE := Vector2(2.6, 1.8)

var map: StreetMap
static var _picture_size := Vector2i(780, 540)


static func make(m: StreetMap) -> MapBoard:
	var b := MapBoard.new()
	b.map = m
	b.prompt = "Look at map"
	b.reach = 3.5
	b.add_to_group("map_boards")
	b.add_to_group("no_merge")
	var wood := SignPost._paint(SignPost.WOOD)
	for x: float in [-SIZE.x * 0.5 - 0.08, SIZE.x * 0.5 + 0.08]:
		b._part(Vector3(x, 1.35, 0), Vector3(0.16, 2.7, 0.16), wood)
	b._part(Vector3(0, 1.6, 0), Vector3(SIZE.x, SIZE.y, 0.08), SignPost._paint(SignPost.BOARD))
	b._part(Vector3(0, 2.78, 0), Vector3(SIZE.x + 0.7, 0.1, 0.7), wood)  # a little roof
	var l := Label3D.new()
	l.text = m.title
	l.font_size = 44
	l.pixel_size = 0.004
	l.outline_size = 0
	l.modulate = Color(0.12, 0.07, 0.03)
	l.double_sided = false
	l.position = Vector3(0, 2.62, 0.09)
	b.add_child(l)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x + 0.3, 2.8, 0.3)
	col.shape = shape
	col.position.y = 1.4
	b.add_child(col)
	return b


func _part(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = at
	add_child(mesh)
	return mesh


## The map itself, drawn once onto the board.
func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = _picture_size
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var view := MapView.new()
	view.map = map
	view.names = false  # too small to read from here
	view.size = Vector2(_picture_size)
	vp.add_child(view)
	var quad := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = SIZE - Vector2(0.16, 0.16)
	quad.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = vp.get_texture()
	mat.albedo_texture_force_srgb = true
	mat.roughness = 1.0
	quad.material_override = mat
	quad.position = Vector3(0, 1.6, 0.045)
	add_child(quad)


func interact(player: Node) -> void:
	MapUI.open(player, map)
