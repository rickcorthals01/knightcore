class_name Coven
extends GreyBoxLevel
## The Creepy Path and the witch's cottage (Phase 27, a PLACEHOLDER until the reference photos):
## a dirt path off the forest road's west side, into the trees, to a cottage with a door you
## knock on and a basement (an altar and the Lord of Darkness's statue), reached by a trapdoor.
## Its own area next to the road strip; RegionStreamer loads it when you're near.
##
## Local space: +z runs out from the road (z 0 is the strip's edge), +x along it, y 0 the road's height.

const AREA_X := 85.0  # half its width along the road
const AREA_Z := 300.0  # how far out it goes
const PATH_W := 3.2
const COTTAGE_Z := 120.0
const COTTAGE := Vector2(10.0, 8.0)  # size (x, z)
const COTTAGE_H := 3.4
## The basement: under the cottage, deep enough to be its own closed room.
const BASEMENT_Y := -20.0
## Phase 28, behind the cottage: the Coven (your home) and Dancing Hill. Plain shapes for now.
const HOUSE := Vector3(-38.0, 0.0, 205.0)
const HOUSE_SIZE := Vector2(20.0, 13.0)
const HILL := Vector3(38.0, 0.0, 222.0)
const HILL_H := 5.0
const HILL_TOP := 16.0  # radius of its flat top
const HILL_FOOT := 32.0
const STONE_Z := 13.0  # the giant stone, behind the fire
## The Broodmother's Cave (Phase 29), north of the Coven: its mouth up here, the cave deep below.
const CAVE_MOUTH := Vector3(-66.0, 0.0, 250.0)
const CAVE := Vector3(-48.0, BASEMENT_Y, 232.0)  # the front cave's middle
const CAVE_SIZE := Vector2(26.0, 30.0)
const DEN_SIZE := Vector2(20.0, 20.0)  # the Broodmother's, behind it
const CAVE_H := 6.0

const DIRT := Color(0.42, 0.33, 0.22)
const MUD := Color(0.24, 0.3, 0.2)
const WOOD := Color(0.35, 0.24, 0.15)
const DARK := Color(0.12, 0.1, 0.12)

## True once built.
var ready_to_use := false
var door: CottageDoor
var trapdoor: Interactable
var ladder: Interactable
## Dancing Hill: the bonfire, the séance candles and the shadow on the stone (off until needed).
var fire: Node3D
var candles: Node3D
var shadow: Node3D
var bed: Interactable
var scenery: CreepyScenery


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

## On top of Dancing Hill (x, z from the fire), and inside the Coven (its building space: door at +z).
static func hill_point(local_xz: Vector2) -> Vector3:
	return to_world(HILL + Vector3(local_xz.x, HILL_H + 0.1, local_xz.y))

static func house_point(local_xz: Vector2) -> Vector3:
	return to_world(HOUSE + Vector3(-local_xz.x, 0.2, -local_xz.y))

## Outside the cave's mouth, and inside it (x, z from the front cave's middle; +z is deeper).
static func cave_mouth() -> Vector3:
	return to_world(CAVE_MOUTH + Vector3(0, 0.2, -4.0))

static func cave_point(local_xz: Vector2) -> Vector3:
	return to_world(CAVE + Vector3(local_xz.x, 0.1, local_xz.y))

## Is this (world) point down in the cave?
static func in_cave(p: Vector3) -> bool:
	var l := frame().affine_inverse() * p - CAVE
	return absf(l.x) < CAVE_SIZE.x * 0.5 and l.y > -3.0 and l.y < CAVE_H and l.z > -CAVE_SIZE.y * 0.5 and l.z < CAVE_SIZE.y * 0.5 + DEN_SIZE.y

## Facing (world yaw) for someone in the cottage looking towards the door (-z, back to the road).
static func to_door_yaw() -> float:
	var f := frame().basis * Vector3(0, 0, -1)
	return atan2(-f.x, -f.z)


func _ready() -> void:
	pass


func build() -> void:
	transform = frame()
	scenery = CreepyScenery.new()
	scenery.name = "Scenery"
	add_child(scenery)
	_ground()
	_path()
	_cottage()
	_basement()
	_coven_house()
	_dancing_hill()
	_cave()
	_trees()
	ready_to_use = true


func _ground() -> void:
	_box(Vector3(0, -0.15, AREA_Z * 0.5), Vector3(AREA_X * 2.0, 0.3, AREA_Z), MUD)
	# Earth banks where it meets the road strip (its edge is hills), with a gap for the path.
	for side: float in [-1.0, 1.0]:
		var w := AREA_X - PATH_W * 1.5
		(_box(Vector3(side * (PATH_W * 1.5 + w * 0.5), 5.0, -1.0), Vector3(w, 14.0, 2.0), MUD.darkened(0.3)).get_child(0) as Node3D).visible = false  # (the mounds cover it)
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


## The path in from the road (CreepyScenery paves it), with skulls on sticks by the start.
func _path() -> void:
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
	var stones: Array[Node] = []
	stones.append(_box(Vector3(0, COTTAGE_H * 0.5, cz + hd), Vector3(COTTAGE.x, COTTAGE_H, 0.3), wall))  # back
	for side: float in [-1.0, 1.0]:
		stones.append(_box(Vector3(side * hw, COTTAGE_H * 0.5, cz), Vector3(0.3, COTTAGE_H, COTTAGE.y), wall))
		# The front, either side of the door.
		stones.append(_box(Vector3(side * (hw + 0.8) * 0.5, COTTAGE_H * 0.5, cz - hd), Vector3(hw - 0.8, COTTAGE_H, 0.3), wall))
	stones.append(_box(Vector3(0, COTTAGE_H - 0.4, cz - hd), Vector3(1.6, 0.8, 0.3), wall))  # over the door
	# A steep roof (two slabs) and a crooked chimney.
	for side: float in [-1.0, 1.0]:
		var slab := _box(Vector3(side * hw * 0.5, COTTAGE_H + 1.4, cz), Vector3(hw * 1.25, 0.25, COTTAGE.y + 1.2), Color(0.22, 0.2, 0.18))
		slab.rotation.z = side * -0.6
		# Slates, in rows down the slope.
		(slab.get_child(0) as Node3D).visible = false
		var slates := MeshInstance3D.new()
		slates.mesh = WorldLook.slab(Vector3(COTTAGE.y + 1.2, 0.25, hw * 1.36))
		slates.rotation.y = side * PI * 0.5
		slates.material_override = WorldLook.material("roof", 2.4)
		slab.add_child(slates)
	stones.append(_box(Vector3(hw * 0.5, COTTAGE_H + 2.6, cz + 1.5), Vector3(0.8, 2.0, 0.8), Color(0.4, 0.35, 0.3)))
	# The stone ends under the roof.
	var gable := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(COTTAGE.x, 3.1, COTTAGE.y + 0.3)
	gable.mesh = prism
	gable.material_override = WorldLook.material("stone_wall", 2.4)
	gable.position = Vector3(0, COTTAGE_H + 1.5, cz)
	add_child(gable)
	for s: Node in stones:
		WorldLook.dress(s, "stone_wall", 2.4)
	for side: float in [-1.0, 1.0]:
		WorldLook.window(self, Vector3(side * 2.9, 1.7, cz - hd - 0.16), 0.0)
		WorldLook.window(self, Vector3(side * (hw + 0.16), 1.7, cz), -side * PI * 0.5)
	WorldLook.window(self, Vector3(0, COTTAGE_H + 0.9, cz - hd - 0.16), 0.0)
	var porch := OmniLight3D.new()
	porch.position = Vector3(0, 2.2, cz - hd - 2.0)
	porch.light_color = Color(1.0, 0.7, 0.35)
	porch.light_energy = 1.2
	porch.omni_range = 8.0
	add_child(porch)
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
	_lord_statue(Vector3(0, y, cz + 3.5), self)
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
	for i in 330:
		var p := Vector3(rng.randf_range(-AREA_X + 3, AREA_X - 3), 0, rng.randf_range(6, AREA_Z - 3))
		if absf(p.x) < 13.0 and p.z < COTTAGE_Z:
			continue  # the path
		if Vector2(p.x, p.z - COTTAGE_Z).length() < 14.0:
			continue  # the cottage's clearing
		var q := Vector2(p.x, p.z)
		if q.distance_to(Vector2(HILL.x, HILL.z)) < HILL_FOOT + 2.0 or q.distance_to(Vector2(HOUSE.x, HOUSE.z)) < 17.0 or q.distance_to(Vector2(CAVE_MOUTH.x, CAVE_MOUTH.z)) < 9.0 or _on_back_path(q):
			continue  # Dancing Hill, the Coven and the paths to them
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.5)), p))
	scenery.build(_back_paths(), trees)


# --- Phase 28: the Coven and Dancing Hill ------------------------------------------------------------

## The two dirt paths round the cottage: to the Coven's door and to the hill's foot.
static func _back_paths() -> Array:
	var door := Vector2(HOUSE.x, HOUSE.z - HOUSE_SIZE.y * 0.5 - 1.0)
	var foot := Vector2(HILL.x, HILL.z - HILL_FOOT)
	return [[Vector2(-1.0, 111.0), Vector2(-9.0, 114.0)], [Vector2(-9.0, 114.0), Vector2(-9.0, 130.0)], [Vector2(-9.0, 130.0), door],
		[Vector2(1.0, 111.0), Vector2(9.0, 114.0)], [Vector2(9.0, 114.0), Vector2(9.0, 130.0)], [Vector2(9.0, 130.0), foot],
		[Vector2(-50.0, 196.0), Vector2(-58.0, 215.0)], [Vector2(-58.0, 215.0), Vector2(CAVE_MOUTH.x, CAVE_MOUTH.z - 4.0)]]


static func _on_back_path(p: Vector2) -> bool:
	for seg: Array in _back_paths():
		if Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1]).distance_to(p) < PATH_W + 1.5:
			return true
	return false


## The longhouse the witches live in: a table, six beds (one's yours) and the cauldron.
func _coven_house() -> void:
	var b := _building("CovenHouse", HOUSE, HOUSE_SIZE, 4.0, Color(0.28, 0.24, 0.26), Color(0.2, 0.18, 0.2), PI, 0.0, 1.8, WOOD.darkened(0.2))
	_sign("The Coven", Vector3(0, 3.5, HOUSE_SIZE.y * 0.5 + 0.1), b, 110)
	_box(Vector3(0, 0.55, 0.5), Vector3(3.6, 0.8, 1.2), WOOD, b)
	_cyl(Vector3(6.5, 0.6, 0.5), 0.7, 0.5, 0.9, DARK, b, true)
	for x: float in [-8.0, -5.0, -2.0, 2.0, 5.0]:
		_box(Vector3(x, 0.4, -4.8), Vector3(1.2, 0.5, 2.2), Color(0.3, 0.14, 0.2), b)
	bed = _bed(Vector3(8.2, 0.15, -4.8), b)
	bed.name = "CovenBed"
	bed.set("price", 0)


## A round hill with a flat top: the bonfire in a ring of petals, the giant stone behind it, the
## séance candles, and the Lord's shadow on the stone.
func _dancing_hill() -> void:
	var hill := Node3D.new()
	hill.name = "DancingHill"
	add_child(hill)
	hill.position = HILL
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = HILL_TOP
	cyl.bottom_radius = HILL_FOOT
	cyl.height = HILL_H
	cyl.radial_segments = 32
	cyl.rings = 1
	mesh.mesh = cyl
	mesh.material_override = WorldLook.ground_material([])
	mesh.position.y = HILL_H * 0.5
	hill.add_child(mesh)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = cyl.create_convex_shape()
	body.add_child(col)
	body.position.y = HILL_H * 0.5
	hill.add_child(body)
	var top := Node3D.new()
	top.position.y = HILL_H
	hill.add_child(top)
	# Petals: a ring and a five-pointed star.
	var petal := Color(0.6, 0.08, 0.2)
	for i in 40:
		var a := TAU * i / 40.0
		_deco(Vector3(cos(a) * 5.0, 0.02, sin(a) * 5.0), Vector3(0.3, 0.03, 0.2), petal, top, false)
	for i in 5:
		var p := Vector2.from_angle(TAU * i / 5.0 - PI * 0.5) * 5.0
		var q := Vector2.from_angle(TAU * (i + 2) / 5.0 - PI * 0.5) * 5.0
		for k in range(1, 14):
			var m := p.lerp(q, k / 14.0)
			_deco(Vector3(m.x, 0.02, m.y), Vector3(0.25, 0.03, 0.18), petal, top, false)
	_box(Vector3(0, 4.5, STONE_Z), Vector3(8.0, 9.0, 1.6), Color(0.4, 0.4, 0.43), top).name = "GiantStone"
	_cyl(Vector3(0, 0.15, 0), 0.9, 1.1, 0.3, WOOD.darkened(0.4), top)
	fire = Node3D.new()
	fire.name = "Bonfire"
	top.add_child(fire)
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.8
	cone.height = 2.4
	flame.mesh = cone
	flame.material_override = Fireball.fire_material()
	flame.position.y = 1.4
	fire.add_child(flame)
	var glow := OmniLight3D.new()
	glow.position.y = 2.5
	glow.light_color = Color(1.0, 0.5, 0.2)
	glow.light_energy = 4.0
	glow.omni_range = 24.0
	fire.add_child(glow)
	candles = Node3D.new()
	candles.name = "Candles"
	top.add_child(candles)
	for i in 8:
		var a := TAU * i / 8.0
		_cyl(Vector3(cos(a) * 3.2, 0.25, sin(a) * 3.2), 0.06, 0.06, 0.5, Color(0.9, 0.88, 0.8), candles)
	_deco(Vector3(0, 0.45, -1.9), Vector3(1.2, 0.3, 0.8), WOOD, candles, false)  # offerings
	var candle_glow := OmniLight3D.new()
	candle_glow.position.y = 1.5
	candle_glow.light_color = Color(1.0, 0.75, 0.4)
	candle_glow.light_energy = 2.0
	candle_glow.omni_range = 12.0
	candles.add_child(candle_glow)
	# The Lord of Darkness: a flat black horned shape on the stone's face.
	shadow = Node3D.new()
	shadow.name = "LordShadow"
	top.add_child(shadow)
	shadow.position = Vector3(0, 0, STONE_Z - 0.84)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.01, 0.0, 0.02)
	for part: Array in [[Vector3(0, 2.6, 0), Vector3(3.0, 5.2, 0.04), 0.0], [Vector3(0, 6.0, 0), Vector3(1.3, 1.5, 0.04), 0.0],
			[Vector3(-0.95, 7.2, 0), Vector3(0.35, 1.8, 0.04), 0.5], [Vector3(0.95, 7.2, 0), Vector3(0.35, 1.8, 0.04), -0.5],
			[Vector3(-2.2, 4.2, 0), Vector3(0.5, 3.2, 0.04), 0.6], [Vector3(2.2, 4.2, 0), Vector3(0.5, 3.2, 0.04), -0.6]]:
		var d := _deco(part[0], part[1], DARK, shadow, false)
		d.material_override = black
		d.rotation.z = part[2]
	for n: Node3D in [fire, candles, shadow]:
		n.visible = false


## Phase 29: the cave's mouth (a heap of rocks with a dark hole) and the two caves below.
func _cave() -> void:
	var rock := Color(0.3, 0.29, 0.3)
	var m := CAVE_MOUTH
	for r: Array in [[Vector3(-3.0, 1.8, 1.0), Vector3(3.0, 3.6, 5.0)], [Vector3(3.0, 1.8, 1.0), Vector3(3.0, 3.6, 5.0)], [Vector3(0, 4.0, 1.0), Vector3(7.0, 1.4, 5.0)], [Vector3(0, 1.8, 3.0), Vector3(4.0, 3.6, 1.0)]]:
		_box(m + r[0], r[1], rock)
	_deco(m + Vector3(0, 1.65, 2.4), Vector3(3.0, 3.3, 0.1), Color(0.02, 0.02, 0.03), self, false)
	_sign("Broodmother's Cave", m + Vector3(0, 5.2, -1.6), self, 110, Color(1, 0.95, 0.8), PI)
	_hatch("Go in", m + Vector3(0, 0.12, 0.8), func(p: Node) -> void: _go(p, cave_point(Vector2(0, -CAVE_SIZE.y * 0.5 + 4.0)), true)).name = "CaveIn"
	var y := CAVE.y
	var front := CAVE_SIZE.y * 0.5
	var mid := CAVE.z + front + DEN_SIZE.y * 0.5
	var w := CAVE_SIZE.x
	_box(Vector3(CAVE.x, y - 0.15, CAVE.z), Vector3(w, 0.3, CAVE_SIZE.y), rock.darkened(0.3))
	_box(Vector3(CAVE.x, y - 0.15, mid), Vector3(w, 0.3, DEN_SIZE.y), rock.darkened(0.4))
	_box(Vector3(CAVE.x, y + CAVE_H + 0.15, CAVE.z + DEN_SIZE.y * 0.5), Vector3(w, 0.3, CAVE_SIZE.y + DEN_SIZE.y), rock)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(CAVE.x + side * w * 0.5, y + CAVE_H * 0.5, CAVE.z), Vector3(0.6, CAVE_H, CAVE_SIZE.y), rock)
		_box(Vector3(CAVE.x + side * DEN_SIZE.x * 0.5, y + CAVE_H * 0.5, mid), Vector3(0.6, CAVE_H, DEN_SIZE.y), rock)
		_box(Vector3(CAVE.x + side * (w * 0.25 + 1.5), y + CAVE_H * 0.5, CAVE.z + front), Vector3(w * 0.5 - 3.0, CAVE_H, 0.6), rock)  # the gap into the den
	for z: float in [CAVE.z - front, CAVE.z + front + DEN_SIZE.y]:
		_box(Vector3(CAVE.x, y + CAVE_H * 0.5, z), Vector3(w, CAVE_H, 0.6), rock)
	for p: Vector2 in [Vector2(-8, -7), Vector2(8, 3), Vector2(-7, 10), Vector2(0, 26), Vector2(0, -12)]:
		var glow := OmniLight3D.new()
		glow.position = CAVE + Vector3(p.x, 3.0, p.y)
		glow.light_color = Color(0.45, 0.9, 0.6)
		glow.light_energy = 1.3
		glow.omni_range = 13.0
		add_child(glow)
	var out := _hatch("Go out", CAVE + Vector3(0, 0.1, -front + 1.6), func(p: Node) -> void: _go(p, cave_mouth(), false))
	out.name = "CaveOut"
