class_name Coven
extends GreyBoxLevel
## The Creepy Path and the witch's cottage (Phase 27, a PLACEHOLDER until the reference photos):
## a dirt path off the forest road's west side, into the trees, to a cottage with a door you
## knock on and a basement (an altar and the Lord of Darkness's statue), reached by a trapdoor.
## Its own area next to the road strip; RegionStreamer loads it when you're near.
##
## Local space: +z runs out from the road (z 0 is the strip's edge), +x along it, y 0 the road's height.

const AREA_X := 70.0  # half its width along the road
const AREA_Z := 170.0  # how far out it goes
const PATH_W := 3.2
const COTTAGE_Z := 120.0
const COTTAGE := Vector2(10.0, 8.0)  # size (x, z)
const COTTAGE_H := 3.4
## The basement: under the cottage, deep enough to be its own closed room.
const BASEMENT_Y := -20.0

const DIRT := Color(0.42, 0.33, 0.22)
const MUD := Color(0.24, 0.3, 0.2)
const WOOD := Color(0.35, 0.24, 0.15)
const DARK := Color(0.12, 0.1, 0.12)

## True once built.
var ready_to_use := false
var door: CottageDoor
var trapdoor: Interactable
var ladder: Interactable


## The Creepy Path's distance along the road.
static func path_s() -> float:
	return RoadPath.s_at(RoadPath.stretched(RoadPath.CREEPY_PATH_AT))


## Where the area sits and which way it faces (world).
static func frame() -> Transform3D:
	var s := path_s()
	var out := -RoadPath.right(s)
	var o := RoadPath.point(s, -RoadPath.HALF_WIDTH)
	o.y = RoadPath.centre(s).y
	var x := Vector3.UP.cross(out).normalized()
	return Transform3D(Basis(x, Vector3.UP, out), o)


static func to_world(local: Vector3) -> Vector3:
	return frame() * local


static func contains(p: Vector3, margin: float = 0.0) -> bool:
	var l := frame().affine_inverse() * p
	return absf(l.x) < AREA_X + margin and l.z > -margin and l.z < AREA_Z + margin and l.y > BASEMENT_Y - 10.0


static func distance_to(p: Vector3) -> float:
	var l := frame().affine_inverse() * p
	var dx := maxf(0.0, absf(l.x) - AREA_X)
	var dz := maxf(0.0, maxf(-l.z, l.z - AREA_Z))
	return Vector2(dx, dz).length()


## Spots (local): the door's front step, the bed, the basement, and where you wake up on the path.
static func door_step() -> Vector3:
	return to_world(Vector3(0, 0.1, COTTAGE_Z - COTTAGE.y * 0.5 - 2.0))

static func path_start() -> Vector3:
	return to_world(Vector3(0, 0.1, 6.0))

static func basement_point(local_xz: Vector2) -> Vector3:
	return to_world(Vector3(local_xz.x, BASEMENT_Y + 0.1, COTTAGE_Z + local_xz.y))

static func inside_point(local_xz: Vector2) -> Vector3:
	return to_world(Vector3(local_xz.x, 0.15, COTTAGE_Z + local_xz.y))

## Facing (world yaw) for someone in the cottage looking towards the door (-z, back to the road).
static func to_door_yaw() -> float:
	var f := frame().basis * Vector3(0, 0, -1)
	return atan2(f.x, f.z)


func _ready() -> void:
	pass


func build() -> void:
	transform = frame()
	_ground()
	_path()
	_cottage()
	_basement()
	_trees()
	ready_to_use = true


func _ground() -> void:
	_box(Vector3(0, -0.15, AREA_Z * 0.5), Vector3(AREA_X * 2.0, 0.3, AREA_Z), MUD)
	# Earth banks where it meets the road strip (its edge is hills), with a gap for the path.
	for side: float in [-1.0, 1.0]:
		var w := AREA_X - PATH_W * 1.5
		_box(Vector3(side * (PATH_W * 1.5 + w * 0.5), 5.0, -1.0), Vector3(w, 14.0, 2.0), MUD.darkened(0.3))
	# Invisible walls round the other three sides.
	var edges := StaticBody3D.new()
	edges.name = "Edges"
	for e: Array in [[Vector3(-AREA_X, 5, AREA_Z * 0.5), Vector3(1, 20, AREA_Z)], [Vector3(AREA_X, 5, AREA_Z * 0.5), Vector3(1, 20, AREA_Z)], [Vector3(0, 5, AREA_Z), Vector3(AREA_X * 2.0, 20, 1)]]:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = e[1]
		col.shape = shape
		col.position = e[0]
		edges.add_child(col)
	add_child(edges)


## The dirt path in from the road, with skulls on sticks by the start.
func _path() -> void:
	_deco(Vector3(0, 0.02, COTTAGE_Z * 0.5 - 4.0), Vector3(PATH_W, 0.05, COTTAGE_Z - 8.0), DIRT, self, false)
	var bone := Color(0.9, 0.87, 0.78)
	for p: Vector2 in [Vector2(-3.2, 6), Vector2(3.2, 6), Vector2(-3.4, 14), Vector2(3.0, 22)]:
		_deco(Vector3(p.x, 1.0, p.y), Vector3(0.1, 2.0, 0.1), WOOD, self, false)
		var skull := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.2
		m.height = 0.36
		skull.mesh = m
		skull.material_override = _material(bone, false)
		skull.position = Vector3(p.x, 2.15, p.y)
		add_child(skull)
	_sign("Creepy Path", Vector3(4.5, 2.4, 3.0), self, 110)


func _cottage() -> void:
	var cz := COTTAGE_Z
	var hw := COTTAGE.x * 0.5
	var hd := COTTAGE.y * 0.5
	var wall := Color(0.3, 0.27, 0.24)
	_box(Vector3(0, 0.05, cz), Vector3(COTTAGE.x, 0.1, COTTAGE.y), WOOD.darkened(0.2))  # the floor
	_box(Vector3(0, COTTAGE_H * 0.5, cz + hd), Vector3(COTTAGE.x, COTTAGE_H, 0.3), wall)  # back
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * hw, COTTAGE_H * 0.5, cz), Vector3(0.3, COTTAGE_H, COTTAGE.y), wall)
		# The front, either side of the door.
		_box(Vector3(side * (hw + 0.8) * 0.5, COTTAGE_H * 0.5, cz - hd), Vector3(hw - 0.8, COTTAGE_H, 0.3), wall)
	_box(Vector3(0, COTTAGE_H - 0.4, cz - hd), Vector3(1.6, 0.8, 0.3), wall)  # over the door
	# A steep roof (two slabs) and a crooked chimney.
	for side: float in [-1.0, 1.0]:
		var slab := _box(Vector3(side * hw * 0.5, COTTAGE_H + 1.4, cz), Vector3(hw * 1.25, 0.25, COTTAGE.y + 1.2), Color(0.22, 0.2, 0.18))
		slab.rotation.z = side * -0.6
	_box(Vector3(hw * 0.5, COTTAGE_H + 2.6, cz + 1.5), Vector3(0.8, 2.0, 0.8), Color(0.4, 0.35, 0.3))
	door = CottageDoor.new()
	door.name = "CottageDoor"
	add_child(door)
	door.position = Vector3(0, 0, cz - hd)
	# Inside: a table, a bed (where you wake after the ritual) and the trapdoor.
	_box(Vector3(-3.0, 0.45, cz + 2.0), Vector3(1.6, 0.9, 1.0), WOOD)
	var bed := _box(Vector3(3.2, 0.3, cz + 2.4), Vector3(1.2, 0.6, 2.2), Color(0.35, 0.15, 0.2))
	bed.name = "CottageBed"
	trapdoor = _hatch("Go down", Vector3(0, 0.12, cz + 2.5), func(p: Node) -> void: _go(p, basement_point(Vector2(0, -2.0)), true))
	trapdoor.name = "Trapdoor"
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, COTTAGE_H - 0.6, cz)
	lamp.light_color = Color(1.0, 0.6, 0.35)
	lamp.omni_range = 7.0
	add_child(lamp)


## The basement: a closed stone room with the altar, the Lord's statue and candles.
func _basement() -> void:
	var cz := COTTAGE_Z
	var y := BASEMENT_Y
	var stone := Color(0.25, 0.23, 0.25)
	var w := COTTAGE.x
	var d := COTTAGE.y
	_box(Vector3(0, y - 0.15, cz), Vector3(w, 0.3, d), stone)
	_box(Vector3(0, y + 3.15, cz), Vector3(w, 0.3, d), stone)
	_box(Vector3(0, y + 1.5, cz - d * 0.5), Vector3(w, 3.0, 0.3), stone)
	_box(Vector3(0, y + 1.5, cz + d * 0.5), Vector3(w, 3.0, 0.3), stone)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * w * 0.5, y + 1.5, cz), Vector3(0.3, 3.0, d), stone)
	_box(Vector3(0, y + 0.5, cz + 2.4), Vector3(2.4, 1.0, 1.1), Color(0.18, 0.12, 0.12)).name = "Altar"
	# The Lord of Darkness: a tall black figure with horns.
	var lord := Node3D.new()
	lord.name = "LordStatue"
	add_child(lord)
	lord.position = Vector3(0, y, cz + 3.5)
	_cyl(Vector3(0, 1.1, 0), 0.35, 0.55, 2.2, DARK, lord, true)
	_cyl(Vector3(0, 2.45, 0), 0.3, 0.3, 0.5, DARK, lord)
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
	for p: Vector2 in [Vector2(-1.6, 1.6), Vector2(1.6, 1.6), Vector2(-2.6, 0), Vector2(2.6, 0)]:
		_cyl(Vector3(p.x, y + 0.25, cz + p.y), 0.06, 0.06, 0.5, Color(0.9, 0.88, 0.8))
		var flame := OmniLight3D.new()
		flame.position = Vector3(p.x, y + 0.7, cz + p.y)
		flame.light_color = Color(1.0, 0.45, 0.2)
		flame.omni_range = 4.0
		add_child(flame)
	ladder = _hatch("Go up", Vector3(0, y + 0.1, cz - 2.8), func(p: Node) -> void: _go(p, inside_point(Vector2(0, 1.0)), false))
	ladder.name = "Ladder"
	_deco(Vector3(0, y + 1.5, cz - 3.7), Vector3(0.8, 3.0, 0.1), WOOD, self, false)


## Something flat to use with E (the trapdoor, the ladder's foot).
func _hatch(prompt: String, at: Vector3, use: Callable) -> Interactable:
	var h := CottageHatch.new()
	h.prompt = prompt
	h.use = use
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 0.25, 1.4)
	col.shape = shape
	h.add_child(col)
	var mesh := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.2, 0.06, 1.2)
	mesh.mesh = b
	mesh.material_override = _material(WOOD.darkened(0.3), false)
	h.add_child(mesh)
	add_child(h)
	h.position = at
	return h


## A short fade, and you're up (or down) the ladder.
func _go(player: Node, to: Vector3, down: bool) -> void:
	var hud: Node = player.get_node("HUD")
	await hud.fade_out(0.4)
	player.global_position = to
	player.rotation.y = to_door_yaw() + (PI if down else 0.0)
	player.set("velocity", Vector3.ZERO)
	await hud.fade_in(0.5)


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6660
	var trees: Array[Transform3D] = []
	for i in 260:
		var p := Vector3(rng.randf_range(-AREA_X + 3, AREA_X - 3), 0, rng.randf_range(6, AREA_Z - 3))
		if absf(p.x) < PATH_W + 3.0 and p.z < COTTAGE_Z:
			continue  # the path
		if Vector2(p.x, p.z - COTTAGE_Z).length() < 14.0:
			continue  # the cottage's clearing
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.5)), p))
	_plant(trees, true, Color(0.12, 0.2, 0.14))
