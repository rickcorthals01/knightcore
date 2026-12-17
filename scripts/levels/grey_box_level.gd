class_name GreyBoxLevel
extends Node3D
## Shared building blocks for grey-box levels (the test room and Smalltowne): boxes, ramps,
## beds, shop counters, people, signs and simple buildings with walk-in interiors.
## Every helper takes an optional parent; positions are local to that parent (default: the level).

const GRID: Texture2D = preload("res://assets/textures/grid_1m.png")
## Trees are drawn in patches this many metres across, out to TREE_DRAW_DISTANCE (crowns; trunks half that).
const TREE_PATCH := 80.0
const TREE_DRAW_DISTANCE := 600.0

## Fixed looks for the named characters (indexes into Looks).
const NAMED_LOOKS := {
	"tessa": {"body": 1, "hair": 6, "hair_color": 0, "beard": 0, "beard_color": 0, "face": 0},
	"pym": {"hair": 1, "hair_color": 1, "beard": 2, "beard_color": 1, "face": 1},
	"rosie": {"body": 1, "hair": 1, "hair_color": 2, "beard": 0, "beard_color": 2, "face": 0},
	"gerald": {"hair": 0, "hair_color": 4, "beard": 1, "beard_color": 5, "face": 0},
	"vex": {"body": 1, "hair": 4, "hair_color": 0, "beard": 0, "beard_color": 0, "face": 0},
	"daisy": {"body": 1, "hair": 2, "hair_color": 3, "beard": 0, "beard_color": 0, "face": 2},
}

var _materials: Dictionary = {}

## What buildings are called on signposts and maps (the City's shops use the name on their front).
const MAP_NAMES := {"MagicBurger": "MagicBurger", "MysticalEast": "MysticalEast", "Tavern": "Tavern", "JobCenter": "Job Center",
	"RosieCottage": "Rosie's cottage", "GasShop": "Gas station", "Globbys": "Globby's", "Barn": "Horse breeder", "MarketHall": "Market Hall"}


## Opens the character creator on a new game (only when this level is the running scene).
func _open_creator_if_new() -> void:
	if get_tree().current_scene == self and not GameState.get_flag("made_character"):
		var player := get_node_or_null("Player")
		if player:
			player.creator.call_deferred("open")


## A grid-textured material (one tile per metre), shared per colour.
func _material(color: Color, grid: bool = true) -> StandardMaterial3D:
	var key := "%s%s" % [color.to_html(), grid]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if grid:
		mat.albedo_texture = GRID
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE
	_materials[key] = mat
	return mat


## A solid box. rot_y in radians.
func _box(center: Vector3, size: Vector3, color: Color, parent: Node3D = null, rot_y: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.rotation.y = rot_y
	(parent if parent else self).add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _material(color)
	body.set_meta("mat", mesh.material_override)  # what your footsteps sound like (Footing)
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return body


## A box you can see but not bump into (signs, water, decoration).
func _deco(center: Vector3, size: Vector3, color: Color, parent: Node3D = null, grid: bool = true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = center
	mesh.material_override = _material(color, grid)
	(parent if parent else self).add_child(mesh)
	return mesh


## A ramp rising toward -Z, starting at `start` (ground level) with the given angle and length.
func _ramp(start: Vector3, angle_deg: float, length: float, width: float, color: Color) -> void:
	var a := deg_to_rad(angle_deg)
	var thickness := 0.4
	var size := Vector3(width, thickness, length)
	var body := _box(Vector3.ZERO, size, color)
	body.rotation.x = a
	var half_len := length * 0.5
	body.position = start + Vector3(0, sin(a) * half_len - cos(a) * thickness * 0.5, -cos(a) * half_len)


## A placeholder bed: wooden frame, white sheet, pillow. Also the respawn point when you die.
func _bed(at: Vector3, parent: Node3D = null, rot_y: float = 0.0) -> StaticBody3D:
	var p: Node3D = parent if parent else self
	var bed: StaticBody3D = load("res://scripts/world/bed.gd").new()
	bed.name = "Bed"
	bed.position = at
	bed.rotation.y = rot_y
	bed.price = 10  # The Tavern room.
	var respawn := Marker3D.new()
	respawn.name = "Respawn"
	respawn.add_to_group("respawn")
	respawn.position = at + (Vector3(1.3, 0.05, 0.6)).rotated(Vector3.UP, rot_y)
	p.add_child(respawn)
	p.add_child(bed)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 0.6, 2.2)
	col.shape = shape
	col.position.y = 0.3
	bed.add_child(col)
	for part: Array in [
		[Vector3(1.2, 0.35, 2.2), Vector3(0, 0.175, 0), Color(0.45, 0.3, 0.18)],  # frame
		[Vector3(1.1, 0.18, 2.1), Vector3(0, 0.44, 0), Color(0.92, 0.9, 0.85)],  # mattress
		[Vector3(0.7, 0.12, 0.4), Vector3(0, 0.59, -0.8), Color(1, 1, 1)],  # pillow
		[Vector3(1.2, 0.8, 0.1), Vector3(0, 0.4, -1.1), Color(0.4, 0.27, 0.16)],  # headboard
	]:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mesh.mesh = box
		mesh.position = part[1]
		mesh.material_override = _material(part[2], false)
		bed.add_child(mesh)
	return bed


## A person. dialogue_path and girl_type_path can be "". rot_y: which way they face.
func _npc(id: String, display_name: String, at: Vector3, color: Color, one_liners: Array, dialogue_path: String, girl_type_path: String, resolve: NPC.Resolve = NPC.Resolve.COWARDLY, rot_y: float = 0.0) -> NPC:
	var npc := NPC.new()
	npc.resolve = resolve
	npc.name = display_name.replace(" ", "")
	npc.npc_id = id
	npc.display_name = display_name
	npc.body_color = color
	npc.look = Looks.from_choice(NAMED_LOOKS.get(id, Looks.random_choice()))
	npc.one_liners.assign(one_liners)
	if dialogue_path != "":
		npc.dialogue = load(dialogue_path)
	if girl_type_path != "":
		npc.girl_type = load(girl_type_path)
	npc.position = at
	npc.rotation.y = rot_y
	add_child(npc)
	return npc


## A shop counter with the shop's name above it. Look at it and press E.
func _counter(shop_path: String, at: Vector3, color: Color, parent: Node3D = null, rot_y: float = 0.0, show_sign: bool = true) -> ShopCounter:
	var counter := ShopCounter.new()
	counter.shop = load(shop_path)
	counter.name = counter.shop.display_name.replace(" ", "")
	counter.position = at
	counter.rotation.y = rot_y
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 1.1, 0.8)
	col.shape = shape
	col.position.y = 0.55
	counter.add_child(col)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = shape.size
	mesh.mesh = box
	mesh.position.y = 0.55
	mesh.material_override = _material(color)
	counter.add_child(mesh)
	if show_sign:
		var sign_label := Label3D.new()
		sign_label.text = counter.shop.display_name
		sign_label.font_size = 64
		sign_label.outline_size = 12
		sign_label.position = Vector3(0, 1.9, 0)
		sign_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		counter.add_child(sign_label)
	(parent if parent else self).add_child(counter)
	return counter


## A flat sign with big letters, facing local +Z of `parent`.
func _sign(text: String, at: Vector3, parent: Node3D = null, size: int = 160, color: Color = Color(1, 0.95, 0.8), rot_y: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = size / 6
	l.modulate = color
	l.position = at
	l.rotation.y = rot_y
	l.double_sided = false
	(parent if parent else self).add_child(l)
	return l


## A building you can walk into: floor, four walls, a doorway, a ceiling and a roof.
## Built in its own node at `center` (ground level), turned by rot_y. Local +Z is the front.
## door: offset of the doorway along the front wall (local x). Returns the building node;
## add the inside (counters, furniture) to it in local coordinates.
## A building is 'closed' (no doorway) when door_width is 0.
func _building(building_name: String, center: Vector3, size: Vector2, height: float, wall: Color, roof: Color,
		rot_y: float = 0.0, door: float = 0.0, door_width: float = 1.8, floor_color: Color = Color(0.5, 0.45, 0.4)) -> Node3D:
	var b := Node3D.new()
	b.name = building_name
	b.position = center
	b.rotation.y = rot_y
	add_child(b)
	b.add_to_group("buildings")
	b.set_meta("size", size)
	if MAP_NAMES.has(building_name):
		b.set_meta("map_name", MAP_NAMES[building_name])
	b.set_meta("size", size)
	var t := 0.3  # wall thickness
	var fy := 0.15  # floor top (same as the pavement)
	var w := size.x
	var d := size.y
	_box(Vector3(0, fy - 0.2, 0), Vector3(w, 0.4, d), floor_color, b)
	var wy := fy + height * 0.5
	# Back and sides.
	_box(Vector3(0, wy, -d * 0.5 + t * 0.5), Vector3(w, height, t), wall, b)
	_box(Vector3(-w * 0.5 + t * 0.5, wy, 0), Vector3(t, height, d), wall, b)
	_box(Vector3(w * 0.5 - t * 0.5, wy, 0), Vector3(t, height, d), wall, b)
	# Front, with a doorway 2.6 m high.
	var fz := d * 0.5 - t * 0.5
	if door_width <= 0.0:
		_box(Vector3(0, wy, fz), Vector3(w, height, t), wall, b)
	else:
		var left := (door - door_width * 0.5) - (-w * 0.5)
		var right := w * 0.5 - (door + door_width * 0.5)
		_box(Vector3(-w * 0.5 + left * 0.5, wy, fz), Vector3(left, height, t), wall, b)
		_box(Vector3(w * 0.5 - right * 0.5, wy, fz), Vector3(right, height, t), wall, b)
		var lintel := height - 2.6
		_box(Vector3(door, fy + 2.6 + lintel * 0.5, fz), Vector3(door_width, lintel, t), wall, b)
	# Roof with a small overhang.
	_box(Vector3(0, fy + height + 0.15, 0), Vector3(w + 0.6, 0.3, d + 0.6), roof, b)
	# Indoor light.
	if door_width > 0.0:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, fy + height - 0.6, 0)
		lamp.omni_range = maxf(w, d) * 0.8
		lamp.light_energy = 1.2
		lamp.light_color = Color(1.0, 0.88, 0.7)
		b.add_child(lamp)
	return b


## A cylinder you can see (and bump into if solid).
func _cyl(at: Vector3, r_top: float, r_bottom: float, height: float, color: Color, parent: Node3D = null, solid: bool = false, segments: int = 12) -> void:
	var p: Node3D = parent if parent else self
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r_top
	cyl.bottom_radius = r_bottom
	cyl.height = height
	cyl.radial_segments = segments
	cyl.rings = 1
	mesh.mesh = cyl
	mesh.position = at
	mesh.material_override = _material(color)
	p.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		body.position = at
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(r_top, r_bottom)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		p.add_child(body)


## One multimesh per tree part, and one body holding every trunk's collision.
func _plant(trees: Array[Transform3D], pine: bool, crown_color: Color = Color(0, 0, 0, 0), solid: bool = true) -> void:
	if trees.is_empty():
		return
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.28
	trunk.height = 2.4
	trunk.radial_segments = 6
	trunk.rings = 1
	var crown: Mesh
	if pine:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.7
		cone.height = 5.0
		cone.radial_segments = 7
		cone.rings = 1
		crown = cone
	else:
		var ball := SphereMesh.new()
		ball.radius = 1.9
		ball.height = 3.4
		ball.radial_segments = 8
		ball.rings = 4
		crown = ball
	var crown_y := 4.4 if pine else 3.6
	# In patches (TREE_PATCH metres across), so trees off screen or far away aren't drawn (Phase 21).
	var patches: Dictionary = {}
	for t: Transform3D in trees:
		var key := Vector2i(floori(t.origin.x / TREE_PATCH), floori(t.origin.z / TREE_PATCH))
		if not patches.has(key):
			patches[key] = []
		patches[key].append(t)
	for part: Array in [[trunk, 1.2, Color(0.4, 0.28, 0.18)], [crown, crown_y, crown_color if crown_color.a > 0.0 else (Color(0.17, 0.36, 0.2) if pine else Color(0.3, 0.5, 0.22))]]:
		for key: Vector2i in patches:
			var group: Array = patches[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = group.size()
			for i in group.size():
				var t: Transform3D = group[i]
				mm.set_instance_transform(i, t.translated_local(Vector3(0, part[1], 0)))
			var mmi := MultiMeshInstance3D.new()
			mmi.name = ("Pine" if pine else "Oak") + ("Trunks" if part[0] == trunk else "Crowns")
			mmi.multimesh = mm
			mmi.material_override = _material(part[2], false)
			mmi.visibility_range_end = TREE_DRAW_DISTANCE if part[0] != trunk else TREE_DRAW_DISTANCE * 0.5
			mmi.visibility_range_end_margin = 40.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(mmi)
	if not solid:
		return
	var body := StaticBody3D.new()
	body.name = "PineCollision" if pine else "OakCollision"
	# All the shapes go on before the body joins the world: adding them one by one to a body
	# that's already in it rebuilds the body every time (thousands of trees took 13 s).
	for t: Transform3D in trees:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.35 * t.basis.get_scale().x
		shape.height = 3.0
		col.shape = shape
		col.position = t.origin + Vector3(0, 1.5, 0)
		body.add_child(col)
	add_child(body)


## Gives an Interactable a box you can see and bump into (sitting on its origin).
func _solid_box(body: Node3D, size: Vector3, color: Color) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position.y = size.y * 0.5
	body.add_child(col)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position.y = size.y * 0.5
	mesh.material_override = _material(color)
	body.add_child(mesh)


## A gas pump you can use (look at it and press E).
func _pump(at: Vector3, parent: Node3D) -> void:
	var pump := FuelPump.new()
	pump.name = "Pump%d" % parent.get_child_count()
	pump.position = at + Vector3(0, 0.2, 0)
	_solid_box(pump, Vector3(0.6, 1.6, 1.0), Color(0.9, 0.9, 0.9))
	parent.add_child(pump)


## The Lord of Darkness: a tall black figure with horns, 2.9 m high.
func _lord_statue(at: Vector3, parent: Node3D) -> Node3D:
	var dark := Color(0.12, 0.1, 0.12)
	var lord := Node3D.new()
	lord.name = "LordStatue"
	parent.add_child(lord)
	lord.position = at
	_cyl(Vector3(0, 1.1, 0), 0.35, 0.55, 2.2, dark, lord, true)
	_cyl(Vector3(0, 2.45, 0), 0.3, 0.3, 0.5, dark, lord)
	for side: float in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.08
		c.height = 0.55
		horn.mesh = c
		horn.material_override = _material(Color(0.3, 0.05, 0.05), false)
		horn.position = Vector3(side * 0.22, 2.85, 0)
		horn.rotation.z = side * -0.5
		lord.add_child(horn)
	return lord


# --- Signposts and map boards (GDD §28) ------------------------------------------------------------

## The town's street map, once it's built (_put_signs).
var street_map: StreetMap
## Things that stand in the way: [flat transform, half size].
var _solid_shapes: Array = []


## Every building's place and size for the map, in this level's space: [name, centre, size, rot_y].
func _map_buildings() -> Array:
	var out: Array = []
	var inv := global_transform.affine_inverse()
	for b: Node3D in find_children("*", "Node3D", true, false):
		if b.has_meta("size"):
			var t := inv * b.global_transform
			out.append([String(b.get_meta("map_name", "")), Vector2(t.origin.x, t.origin.z), b.get_meta("size"), t.basis.get_euler().y])
	return out


## In front of a building's door, `off` metres out.
static func _door_of(b: Array, off: float = 3.0) -> Vector2:
	return b[1] + Vector2(sin(b[3]), cos(b[3])) * (float(b[2].y) * 0.5 + off)


func _find_solids() -> void:
	_solid_shapes.clear()
	var inv := global_transform.affine_inverse()
	for c: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
		var half := Vector3.ZERO
		if c.shape is BoxShape3D:
			half = (c.shape as BoxShape3D).size * 0.5
		elif c.shape is CylinderShape3D:
			half = Vector3(c.shape.radius, c.shape.height * 0.5, c.shape.radius)
		elif c.shape is CapsuleShape3D:
			half = Vector3(c.shape.radius, c.shape.height * 0.5, c.shape.radius)
		else:
			continue
		var t := inv * c.global_transform
		if t.origin.y + half.y < 0.4 or t.origin.y - half.y > 2.6 or c.get_parent() is CharacterBody3D:
			continue  # the ground, or over your head
		_solid_shapes.append([t, Vector2(half.x, half.z)])


## Nothing within `room` metres of p.
func _is_free(p: Vector2, room: float) -> bool:
	for s: Array in _solid_shapes:
		var t: Transform3D = s[0]
		var half: Vector2 = s[1]
		if Vector2(t.origin.x, t.origin.z).distance_to(p) > half.length() + room:
			continue
		var l := t.affine_inverse() * Vector3(p.x, t.origin.y, p.y)
		if Vector2(maxf(absf(l.x) - half.x, 0.0), maxf(absf(l.z) - half.y, 0.0)).length() < room:
			return false
	for b: Array in street_map.buildings:
		var q := ((p - b[1]) as Vector2).rotated(b[3]).abs()
		if q.x < b[2].x * 0.5 + room and q.y < b[2].y * 0.5 + room:
			return false
		if b[0] != "" and p.distance_to(_door_of(b, 1.5)) < 3.0 + room:
			return false
	return true


## Signposts at `posts` and map boards at `boards` (points on the streets; each looks for a free
## spot beside the road). `ok` can rule out more ground; `say` gives a post's arrows.
## In the background it's spread over frames (await it).
func _put_signs(posts: Array, boards: Array, ok: Callable, say: Callable, background: bool = false) -> void:
	_find_solids()
	for at: Vector2 in boards:
		if background:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		var p := street_map.spot_by(at, func(q: Vector2) -> bool: return ok.call(q) and _is_free(q, 1.9), 2.0)
		if p == Vector2.INF:
			push_warning("No room for a map board at %s" % at)
			continue
		var b := MapBoard.make(street_map)
		add_child(b)
		b.name = "MapBoard%d" % boards.find(at)
		b.position = Vector3(p.x, 0.0, p.y)
		var d := at - p
		b.rotation.y = atan2(d.x, d.y)  # its front to the street
		_solid_shapes.append([b.transform, Vector2(1.6, 1.0)])
	var planned: Array = []  # [point, arrows, the places that could be on it]
	for at: Vector2 in posts:
		if background:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		var p := street_map.spot_by(at, func(q: Vector2) -> bool: return ok.call(q) and _is_free(q, 1.0))
		if p == Vector2.INF:
			push_warning("No room for a signpost at %s" % at)
			continue
		planned.append([p, say.call(p), street_map.places])
		_solid_shapes.append([Transform3D(Basis(), Vector3(p.x, 0, p.y)), Vector2(1.5, 1.5)])
	if background:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	# A place that's on no sign at all goes on the nearest one.
	for b: Array in street_map.buildings:
		if b[0] == "" or planned.any(func(s: Array) -> bool: return s[1].any(func(a: Array) -> bool: return a[0] == b[0])):
			continue
		var best: Array = []
		var add: Array = []
		for s: Array in planned:
			if not s[2].any(func(pl: Array) -> bool: return pl[0] == b[0]):
				continue
			street_map.places = [[b[0], _door_of(b)]]
			var a := street_map.arrows(s[0], 1)
			if not a.is_empty() and (add.is_empty() or a[0][2] < add[2]):
				best = s
				add = a[0]
		if not best.is_empty():
			best[1].append(add)
	for i in planned.size():
		if background:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		if planned[i][1].is_empty():
			continue
		var s := SignPost.make(planned[i][1])
		add_child(s)
		s.name = "SignPost%d" % i
		s.position = Vector3(planned[i][0].x, 0.0, planned[i][0].y)
