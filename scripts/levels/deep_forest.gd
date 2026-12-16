class_name DeepForest
extends GreyBoxLevel
## The Deep Black Forest (GDD §30.2), off the left side of the forest road: the Great Oak in its
## fenced clearing, the Glowing Pond, the wolves' den, the Druid Rave and the Goblin Camp. Its own
## area next to the road strip; RegionStreamer loads it when you're near.
##
## Layout is in local space (x, z): +z runs out from the road (z 0 is the strip's edge), +x is south
## (back towards Smalltowne), y 0 the road's height. Everything is placed in world space (the node
## sits at the origin), like the road regions.

const ENTRY_AT := Vector3(-380.0, 0.0, -1420.0)
const BOUNDS := Rect2(-225.0, 0.0, 340.0, 440.0)
const GRID_STEP := 3.0
const RIDGE := 9.0  # how high the land rises at its edges
const CLEARING := Rect2(-158.0, 205.0, 143.0, 160.0)
const OAK := Vector2(-80.0, 295.0)
const POND := Vector2(-128.0, 300.0)
const POND_R := 8.0
const DEN := Vector2(-38.0, 336.0)
const RAVE := Vector2(-127.0, 105.0)
const RAVE_R := 24.0
const GOBLINS := Vector2(60.0, 230.0)
const GOBLIN_R := 15.0
const SKULLS := Vector2(22.0, 388.0)
const STICKS := Vector2(47.0, 400.0)

## The trodden paths.
const TRACKS := [
	[Vector2(0, -3), Vector2(2, 30), Vector2(-4, 68), Vector2(-2, 107), Vector2(3, 150), Vector2(1, 204), Vector2(4, 236), Vector2(8, 290), Vector2(14, 345), Vector2(32, 382), Vector2(52, 408)],
	[Vector2(-2, 107), Vector2(-30, 101), Vector2(-60, 108), Vector2(-96, 105), Vector2(-112, 105)],
	[Vector2(-127, 122), Vector2(-129, 140), Vector2(-138, 165), Vector2(-122, 190), Vector2(-112, 212), Vector2(-104, 240), Vector2(-92, 262)],
	[Vector2(4, 236), Vector2(-14, 243), Vector2(-38, 256), Vector2(-62, 270)],
	[Vector2(-92, 262), Vector2(-62, 270), Vector2(-52, 298), Vector2(-68, 322), Vector2(-96, 324), Vector2(-110, 298), Vector2(-92, 262)],
	[Vector2(1, 204), Vector2(24, 214), Vector2(46, 225)],
]
## Level ground: [middle, radius].
const FLATS := [[OAK, 34.0], [POND, 13.0], [DEN, 12.0], [RAVE, 28.0], [GOBLINS, 18.0], [STICKS, 16.0]]

const WOLVES := 4
const WOLVES_AT_NIGHT := 6
const GOBLIN_COUNT := 5
const DRUIDS := 8
const DRUIDS_BY_DAY := 2
## The wolves, goblins and druids are there while you're this near.
const PEOPLE_NEAR := 150.0
const PEOPLE_FAR := 210.0

const BONE := Color(0.9, 0.87, 0.78)
const WOOD := Color(0.35, 0.24, 0.15)

var ready_to_use := false
var look: ForestLook
var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _rave_lights: Array[OmniLight3D] = []
var _rave_glow: StandardMaterial3D
var _rave_beams: ShaderMaterial
var _rave_nodes: Array[Node3D] = []
var _beat := 0.0
var _flames: Array[MeshInstance3D] = []

static var _frame: Transform3D
static var _has_frame := false
static var _noise: FastNoiseLite
static var _segments: Array = []


# --- Where it is ------------------------------------------------------------------------------------

## The track's distance along the road.
static func entry_s() -> float:
	return RoadPath.s_at(ENTRY_AT)


static func frame() -> Transform3D:
	if not _has_frame:
		var s := entry_s()
		var out := -RoadPath.right(s)
		var o := RoadPath.point(s, -RoadPath.HALF_WIDTH)
		_frame = Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out), o)
		_has_frame = true
	return _frame


static func to_local_xz(world: Vector3) -> Vector2:
	var l := frame().affine_inverse() * world
	return Vector2(l.x, l.z)


## A spot on the ground (world), `up` above it.
static func spot(at: Vector2, up: float = 0.0) -> Vector3:
	return frame() * Vector3(at.x, height(at) + up, at.y)


static func contains(p: Vector3, margin: float = 0.0) -> bool:
	return BOUNDS.grow(margin).has_point(to_local_xz(p))


static func distance_to(p: Vector3) -> float:
	var l := to_local_xz(p)
	return l.distance_to(l.clamp(BOUNDS.position, BOUNDS.end))


## How deep in the forest a point is, 0 to 1 (for the haze and the fireflies).
static func depth(p: Vector3) -> float:
	return 1.0 - smoothstep(0.0, 25.0, distance_to(p))


static func segments() -> Array:
	if _segments.is_empty():
		for t: Array in TRACKS:
			for i in t.size() - 1:
				_segments.append([t[i], t[i + 1]])
	return _segments


static func track_distance(p: Vector2) -> float:
	var best := INF
	for s: Array in segments():
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_squared_to(p))
	return sqrt(best)


## How high the land is (local).
static func height(p: Vector2) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 3003
		_noise.frequency = 0.02
	var bumps := _noise.get_noise_2d(p.x, p.y) * 4.0
	for f: Array in FLATS:
		bumps *= smoothstep(f[1] * 0.75, f[1] * 1.5, p.distance_to(f[0]))
	var near_road := smoothstep(0.0, 14.0, p.y)
	bumps *= smoothstep(2.0, 13.0, track_distance(p)) * near_road
	# It rises at the edges, except where the track comes in.
	var inside := minf(minf(p.x - BOUNDS.position.x, BOUNDS.end.x - p.x), BOUNDS.end.y - p.y)
	var edge := 1.0 - smoothstep(0.0, 16.0, inside)
	var front := (1.0 - smoothstep(0.0, 14.0, p.y)) * smoothstep(5.0, 11.0, absf(p.x))
	var y := bumps + RIDGE * maxf(edge, front)
	var d := p.distance_to(POND)
	if d < POND_R + 1.0:
		y -= RoadRegion.POND_DEPTH * (1.0 - smoothstep(POND_R - 3.5, POND_R + 0.6, d))
	return y


# --- Building ---------------------------------------------------------------------------------------

func _breathe(background: bool) -> void:
	if background and is_inside_tree():
		await get_tree().process_frame


func build(background: bool) -> void:
	_rng.seed = 3003
	look = ForestLook.new()
	look.name = "Look"
	add_child(look)
	look.set_process(false)  # the road's forest sets the mood
	await _land(background)
	_edges()
	await _plants(background)
	await _great_oak(background)
	_glowing_pond()
	_fence()
	await _breathe(background)
	_den()
	_rave()
	await _breathe(background)
	_goblin_camp()
	_sticks()
	_signs()
	await _breathe(background)
	var merged := 0
	for g: Dictionary in MeshMerge.collect(self, 60.0):
		MeshMerge.merge(self, g)
		merged += 1
		if merged % 6 == 0:
			await _breathe(background)
	ready_to_use = true


func _land(background: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(1, 0, 0))
	st.set_uv(Vector2(100, 0))  # (far from the cobbles)
	var nx := roundi(BOUNDS.size.x / GRID_STEP)
	var first := -14  # rows in front of it, filling up behind the road's own hills where the road bends away
	var nz := roundi(BOUNDS.size.y / GRID_STEP)
	for j in range(first, nz + 1):
		for i in nx + 1:
			var p := Vector2(lerpf(BOUNDS.position.x, BOUNDS.end.x, i / float(nx)), BOUNDS.end.y * j / float(nz))
			var v: Vector3
			if j < 0:
				v = frame() * Vector3(p.x, RIDGE, p.y)
				if RoadPath.local_of(v).y > -RoadPath.HALF_WIDTH - 1.0:
					v.y = RoadRegion.FLOOR_Y  # under the road's land
			else:
				v = spot(p)
			st.add_vertex(v)
		if (j - first) % 3 == 2:
			await _breathe(background)
	for j in nz - first:
		for i in nx:
			var a := j * (nx + 1) + i
			for k: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	var mesh := st.commit()
	await _breathe(background)
	var land := MeshInstance3D.new()
	land.name = "Land"
	land.mesh = mesh
	land.material_override = _land_material()
	add_child(land)
	var body := StaticBody3D.new()
	body.name = "LandCollision"
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	shape.backface_collision = true
	col.shape = shape
	body.add_child(col)
	add_child(body)
	await _breathe(background)


func _land_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/road_land.gdshader")
	for t: Array in [["moss_tex", "moss"], ["grass_tex", "grass"], ["road_tex", "cobble"], ["path_tex", "forest_path"], ["rock_tex", "boulder"]]:
		m.set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	var lines: PackedVector4Array = []
	for s: Array in segments():
		var a := spot(s[0])
		var b := spot(s[1])
		lines.append(Vector4(a.x, a.z, b.x, b.z))
	m.set_shader_parameter("line_count", lines.size())
	lines.resize(40)
	m.set_shader_parameter("lines", lines)
	# The pond's shore, and the trampled mud of the rave, the camp and the den.
	var mud: PackedVector3Array = []
	for d: Array in [[POND, POND_R], [RAVE, 14.0], [GOBLINS, 9.0], [DEN, 4.0]]:
		var at := spot(d[0])
		mud.append(Vector3(at.x, at.z, d[1]))
	m.set_shader_parameter("pond_count", mud.size())
	mud.resize(8)
	m.set_shader_parameter("ponds", mud)
	return m


func _material(color: Color, grid: bool = true) -> StandardMaterial3D:
	return TownLook.clothes(color) if grid else super(color, grid)


## Invisible walls all round, with a gap for the track.
func _edges() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	var r := BOUNDS
	for w: Array in [[Vector2(r.position.x, r.get_center().y), Vector2(1, r.size.y)], [Vector2(r.end.x, r.get_center().y), Vector2(1, r.size.y)],
			[Vector2(r.get_center().x, r.end.y), Vector2(r.size.x, 1)],
			[Vector2((r.position.x - 6.0) * 0.5, 0), Vector2(-6.0 - r.position.x, 1)], [Vector2((r.end.x + 6.0) * 0.5, 0), Vector2(r.end.x - 6.0, 1)]]:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(w[1].x, 44.0, w[1].y)
		col.shape = shape
		col.transform = frame() * Transform3D(Basis.IDENTITY, Vector3(w[0].x, 15.0, w[0].y))
		body.add_child(col)
	add_child(body)


## Is there room for a tree here?
func _clear_of_places(p: Vector2, room: float) -> bool:
	for c: Array in [[OAK, 34.0], [POND, POND_R + 3.0], [DEN, 11.0], [RAVE, RAVE_R + 4.0], [GOBLINS, GOBLIN_R + 3.0], [STICKS, 15.0], [SKULLS, 3.0]]:
		if p.distance_to(c[0]) < c[1] + room:
			return false
	return track_distance(p) > room


func _plants(background: bool) -> void:
	var trees: Array = []
	var ferns: Array = []
	var bushes: Array = []
	var grass: Array = []
	var step := 8.2
	var x := BOUNDS.position.x + 3.0
	while x < BOUNDS.end.x - 2.0:
		var z := -36.0
		while z < BOUNDS.end.y - 2.0:
			var p := Vector2(x, z) + Vector2(_rng.randf(), _rng.randf()) * step * 0.8
			z += step
			if _rng.randf() < 0.08 or p.y > BOUNDS.end.y - 2.0 or p.x > BOUNDS.end.x - 2.0:
				continue
			var at: Vector3
			if p.y < 0.0:
				at = frame() * Vector3(p.x, RIDGE, p.y)
				if RoadPath.local_of(at).y > -RoadPath.HALF_WIDTH - 4.0:
					continue  # the road's own trees stand there
			else:
				if CLEARING.grow(-3.0).has_point(p) or not _clear_of_places(p, 3.6):
					continue
				at = spot(p)
			trees.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.5)), at - Vector3(0, 0.2, 0)))
		x += step
		await _breathe(background)
	for i in range(0, trees.size(), 300):
		look.plant(trees.slice(i, i + 300))
		await _breathe(background)
	# Ferns, bushes and grass: everywhere a bit, and thick along the paths.
	for i in 5600:
		var p: Vector2
		if i % 2 == 0:
			var s: Array = segments()[_rng.randi() % segments().size()]
			var along: Vector2 = s[1] - s[0]
			p = s[0] + along * _rng.randf() + along.orthogonal().normalized() * (1.0 if _rng.randf() < 0.5 else -1.0) * (2.1 + 9.0 * pow(_rng.randf(), 1.6))
		else:
			p = Vector2(_rng.randf_range(BOUNDS.position.x + 2.0, BOUNDS.end.x - 2.0), _rng.randf_range(2.0, BOUNDS.end.y - 3.0))
		if i % 250 == 0:
			await _breathe(background)
		if p.y < 1.0 or track_distance(p) < 2.0 or p.distance_to(POND) < POND_R + 0.4 or p.distance_to(OAK) < 8.5 or p.distance_to(RAVE) < 15.5 or p.distance_to(GOBLINS) < 11.0 or p.distance_to(DEN) < 5.0:
			continue
		var open := p.distance_to(RAVE) < RAVE_R or p.distance_to(GOBLINS) < GOBLIN_R + 5.0 or p.distance_to(STICKS) < 14.0 or p.distance_to(SKULLS) < 4.0
		var turn := Basis(Vector3.UP, _rng.randf() * TAU)
		var roll := _rng.randf() + _noise.get_noise_2d(p.x * 2.5 + 400.0, p.y * 2.5)
		var at := spot(p, -0.05)
		if roll > 0.62 and not open:
			var size := _rng.randf_range(0.6, lerpf(0.85, 1.5, smoothstep(3.0, 9.0, minf(track_distance(p), p.distance_to(POND) - POND_R))))  # small ones by the path
			ferns.append(Transform3D(turn.scaled(Vector3.ONE * size), at))
		elif roll < 0.1 and track_distance(p) > 4.5 and not open:
			bushes.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.8, 1.7)), at))
		else:
			grass.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.35, 0.8)), at))
	look.undergrowth(ferns, bushes, grass)
	await _breathe(background)
	# Old stumps, fallen trees and rocks along the way.
	for s: Array in [[Vector2(8, 52), 1.0], [Vector2(-9, 134), 1.3], [Vector2(10, 262), 0.9], [Vector2(-30, 224), 1.1], [Vector2(-146, 240), 1.2]]:
		look.stump(spot(s[0]), s[1], _rng.randf() * TAU)
	look.fallen(spot(Vector2(-7, 160), 3.4), spot(Vector2(11, 172), 4.6), 1.0)  # you walk under it
	look.boulder(spot(Vector2(11, 171), 1.4), Vector3(4.6, 6.4, 4.4), 0.7, 1)
	look.boulder(spot(Vector2(-6.4, 160.5), 0.6), Vector3(3.8, 4.6, 3.6), 2.0, 2)
	look.fallen(spot(Vector2(12, 84), 0.5), spot(Vector2(20, 92), 0.6), 0.6)
	for i in 26:
		var p := Vector2(_rng.randf_range(-200, 95), _rng.randf_range(20, 420))
		if _clear_of_places(p, 4.0):
			look.boulder(spot(p, 0.2), Vector3(_rng.randf_range(1.4, 3.8), _rng.randf_range(1.0, 2.8), _rng.randf_range(1.4, 3.8)), _rng.randf() * TAU, i)
	for p: Vector2 in [Vector2(-4, 46), Vector2(4, 128), Vector2(-48, 106), Vector2(-134, 172), Vector2(10, 300), Vector2(26, 372)]:
		look.shaft(spot(p), _rng.randf_range(1.3, 1.9))


# --- The Great Oak's clearing -----------------------------------------------------------------------

func _great_oak(background: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	WorldLook._limb(st, [Vector3(0, -1.5, 0), Vector3(0, 1.2, 0), Vector3(0.3, 4.5, 0), Vector3(0.8, 11, 0.3), Vector3(0.4, 19, 0.6), Vector3(0, 28, 0), Vector3(0, 42, 0)],
		[8.4, 6.6, 5.4, 4.7, 4.5, 3.0, 0.0], 20, true)
	for i in 11:  # roots that crawl over the ground
		var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / 11.0
		var d := Vector3(cos(a), 0, sin(a))
		var bend := d.cross(Vector3.UP) * rng.randf_range(-2.2, 2.2)
		var far := rng.randf_range(11.0, 15.5)
		WorldLook._limb(st, [d * 4.0 + Vector3(0, 2.6, 0), d * 7.2 + Vector3(0, 1.0, 0), d * (far * 0.72) + bend * 0.6 + Vector3(0, 0.25, 0), d * far + bend + Vector3(0, -0.5, 0)],
			[1.7, 1.05, 0.65, 0.0], 8, false)
	var tips: Array[Vector3] = []
	for i in 12:  # branches
		var a := TAU * i * 0.382 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var y := 13.0 + i * 1.25
		var far := rng.randf_range(17.0, 25.0) * (1.0 - i * 0.025)
		var tip := d * far + Vector3(0, y + rng.randf_range(7.0, 12.0), 0)
		WorldLook._limb(st, [Vector3(0.4, y - 1.0, 0.3), d * far * 0.35 + Vector3(0, y + 2.0, 0), d * far * 0.7 + Vector3(0, y + rng.randf_range(4.0, 6.0), 0), tip], [2.2, 1.5, 0.85, 0.0], 8, false)
		tips.append(tip)
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	var at := spot(OAK)
	var trunk := WorldLook.mesh(self, mesh, at, WorldLook.material("bark", 4.0, Color(1.5, 1.45, 1.25)))
	trunk.name = "GreatOak"
	trunk.add_to_group("no_merge")
	var body := StaticBody3D.new()
	body.name = "GreatOakTrunk"
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
	body.position = at
	add_child(body)
	await _breathe(background)
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 460:
		var p: Vector3
		if i < 120:
			p = tips[i % tips.size()] + Vector3(rng.randf_range(-5, 5), rng.randf_range(-2, 3), rng.randf_range(-5, 5))
		else:
			var a := TAU * i * 0.618
			var up := rng.randf()
			p = Vector3(cos(a) * sqrt(1.0 - up * up) * 27.0, 25.0 + up * 23.0, sin(a) * sqrt(1.0 - up * up) * 27.0) * rng.randf_range(0.86, 1.04)
		var half := rng.randf_range(2.2, 3.3)
		var spin := rng.randf() * TAU
		for k in 3:
			WorldLook.card(crown, p, half, Vector3(-PI * 0.5 + rng.randf_range(-0.3, 0.3) if k == 2 else rng.randf_range(-0.3, 0.3), spin + k * PI * 0.5, 0), Vector3(0, 22, 0))
		if i % 120 == 119:
			await _breathe(background)
	WorldLook.mesh(self, crown.commit(), at, WorldLook.leaf_material(Color(1.35, 1.6, 0.95))).name = "GreatOakCrown"
	for p: Vector2 in [Vector2(-9, -12), Vector2(13, -10), Vector2(17, 5), Vector2(-2, 18), Vector2(-14, 8)]:
		look.shaft(spot(OAK + p), rng.randf_range(1.8, 2.8), 20.0)
	for p: Vector2 in [Vector2(-22, -24), Vector2(30, -14), Vector2(8, 31)]:
		look.boulder(spot(OAK + p, 0.2), Vector3(rng.randf_range(1.6, 3.0), rng.randf_range(1.2, 2.0), rng.randf_range(1.6, 3.0)), rng.randf() * TAU, int(p.x))
	_place_marker("Great Oak", spot(Vector2(-62, 270), 0.3))


func _glowing_pond() -> void:
	var water := ShaderMaterial.new()
	water.shader = ForestLook.POND
	water.set_shader_parameter("pond_tex", load(WorldLook.TEX % "pond"))
	water.set_shader_parameter("glow", Vector3(0.05, 0.75, 0.68))
	look.pond(spot(POND, 0.0).lerp(spot(POND), 0.0) * Vector3(1, 0, 1) + Vector3(0, frame().origin.y - RoadRegion.WATER_DOWN, 0), POND_R + 0.4, water)
	for p: Vector2 in [Vector2(-3, -2), Vector2(3, 2)]:
		var light := OmniLight3D.new()
		light.light_color = Color(0.3, 1.0, 0.9)
		light.light_energy = 2.2
		light.omni_range = 16.0
		add_child(light)
		light.position = spot(POND + p, 2.8)
	# Glowing mushrooms round it, and a few by the oak's roots.
	var cap := SphereMesh.new()
	cap.radius = 0.5
	cap.height = 0.5
	cap.is_hemisphere = true
	cap.radial_segments = 10
	cap.rings = 4
	var stem := CylinderMesh.new()
	stem.top_radius = 0.1
	stem.bottom_radius = 0.16
	stem.height = 0.6
	stem.radial_segments = 7
	var caps: Array = []
	var stems: Array = []
	for i in 70:
		var a := _rng.randf() * TAU
		var d := Vector2(cos(a), sin(a))
		var p := POND + d * (POND_R + 0.7 + 2.2 * pow(_rng.randf(), 2.0)) if i < 52 else OAK + d * _rng.randf_range(8.6, 14.0)
		if track_distance(p) < 1.6:
			continue
		var size := _rng.randf_range(0.25, 0.85)
		var b := Basis(Vector3.UP, a).scaled(Vector3.ONE * size)
		caps.append(Transform3D(b, spot(p, 0.5 * size)))
		stems.append(Transform3D(b, spot(p, 0.25 * size)))
	WorldLook.many(self, cap, caps, _glow(Color(0.15, 0.75, 0.7), 0.55), false, 120.0)
	WorldLook.many(self, stem, stems, _glow(Color(0.5, 0.7, 0.68), 0.2), false, 60.0)
	for a: float in [0.4, 1.9, 3.4, 5.2]:
		look.boulder(spot(POND + Vector2(cos(a), sin(a)) * (POND_R + 1.2), 0.1), Vector3.ONE * _rng.randf_range(1.0, 2.0), a, int(a * 3.0))
	_place_marker("Glowing Pond", spot(Vector2(-110, 298), 0.3))


func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color * 0.6
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


## An old fence round the clearing: pieces missing, and open where a path goes through.
func _fence() -> void:
	var r := CLEARING
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	var posts: Array = []
	var rails: Array = []
	var body := StaticBody3D.new()
	body.name = "Fence"
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[k + 1]
		var n := roundi(a.distance_to(b) / 3.0)
		for i in n:
			var p := a.lerp(b, i / float(n))
			var q := a.lerp(b, (i + 1) / float(n))
			var mid := (p + q) * 0.5
			if track_distance(mid) < 3.2 or fposmod(i * 0.37 + k * 0.3, 1.0) < 0.14:
				continue
			posts.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf(), _rng.randf_range(-0.1, 0.1))).scaled(Vector3(0.2, 1.7, 0.2)), spot(p, 0.55)))
			for up: float in [0.5, 1.0]:
				if _rng.randf() < 0.12:
					continue
				var from := spot(p, up + _rng.randf_range(-0.1, 0.1))
				var to := spot(q, up + _rng.randf_range(-0.1, 0.1))
				rails.append(Transform3D(Basis.looking_at(to - from, Vector3.UP).scaled_local(Vector3(0.1, 0.16, from.distance_to(to) + 0.3)), (from + to) * 0.5))
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.2, 1.2, 3.1)
			col.shape = shape
			col.transform = Transform3D(Basis.looking_at((spot(q) - spot(p)).normalized(), Vector3.UP), (spot(p) + spot(q)) * 0.5 + Vector3(0, 0.6, 0))
			body.add_child(col)
	add_child(body)
	var old_wood := WorldLook.material("planks", 1.6, Color(0.75, 0.72, 0.66))
	var box := BoxMesh.new()
	WorldLook.many(self, box, posts, old_wood, true, 160.0)
	WorldLook.many(self, box, rails, old_wood, true, 160.0)


## The wolves' den: rocks with a dark hollow, and bones.
func _den() -> void:
	var out := DEN + Vector2(4.0, 5.0)
	for r: Array in [[Vector2(-3.6, 0.5), Vector3(5.6, 8.0, 6.0), 0.3, 0.9], [Vector2(4.0, 0.2), Vector3(6.0, 8.6, 5.6), 1.6, 0.9], [Vector2(0.3, 4.4), Vector3(9.0, 10.0, 5.6), 2.4, 1.2], [Vector2(0.2, 1.4), Vector3(10.0, 3.6, 7.5), 0.9, 4.0]]:
		look.boulder(spot(out + r[0], r[3]), r[1], r[2], int(r[2] * 10.0))
	for i in 16:
		var a := _rng.randf() * TAU
		var p := DEN + Vector2(cos(a), sin(a)) * _rng.randf_range(0.5, 5.0)
		if i % 4 == 0:
			_skull(spot(p, 0.12), 0.8)
		else:
			_deco(spot(p, 0.05), Vector3(0.07, 0.07, _rng.randf_range(0.4, 0.8)), BONE, self, false).rotation.y = _rng.randf() * TAU
	_place_marker("Wolf den", spot(DEN + Vector2(8, -26), 0.3))


# --- The Druid Rave ---------------------------------------------------------------------------------

func _rave() -> void:
	_rave_glow = _glow(Color(0.6, 0.2, 1.0), 2.0)
	_rave_beams = ShaderMaterial.new()
	_rave_beams.shader = preload("res://assets/shaders/light_beam.gdshader")
	var n := 14
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		if i == 0 or i == 3 or i == 4:
			continue  # the ways in: from the track (+x) and to the oak's clearing (+z)
		var p := RAVE + d * RAVE_R
		var tall := _rng.randf_range(6.0, 8.0)
		look.boulder(spot(p, tall * 0.22), Vector3(2.6, tall, 2.2), -a + PI * 0.5, i)
		# A glowing rune on its inner side.
		var eye := spot(RAVE, tall * 0.3)
		var face := _hit(Transform3D(Basis(Vector3.UP, -a + PI * 0.5).scaled_local(Vector3(2.6, tall, 2.2)), spot(p, tall * 0.22)), i, eye, spot(p, tall * 0.3))
		var rune := Node3D.new()
		add_child(rune)
		rune.look_at_from_position(face, spot(RAVE, tall * 0.3), Vector3.UP)
		for part: Array in [[Vector3(0, 0, 0), Vector3(0.12, 1.2, 0.1), 0.0], [Vector3(0.2, 0.3, 0), Vector3(0.12, 0.6, 0.1), 0.8 if i % 2 == 0 else -0.8], [Vector3(-0.2, -0.2, 0), Vector3(0.12, 0.55, 0.1), -0.8 if i % 3 == 0 else 0.8]]:
			var bar := _deco(part[0], part[1], BONE, rune, false)
			bar.rotation.z = part[2]
			bar.material_override = _rave_glow
	# The DJ's stump with two glowing horns, and log seats.
	look.stump(spot(RAVE), 1.5, 0.4)
	for k: float in [-1.0, 1.0]:
		var horn := SurfaceTool.new()
		horn.begin(Mesh.PRIMITIVE_TRIANGLES)
		WorldLook._limb(horn, [Vector3(0, 0, 0), Vector3(k * 0.7, 1.0, 0), Vector3(k * 0.9, 2.3, 0), Vector3(k * 0.4, 3.3, 0)], [0.3, 0.24, 0.15, 0.0], 8, false)
		horn.generate_normals()
		WorldLook.mesh(self, horn.commit(), spot(RAVE + Vector2(k * 2.6, 0)), _rave_glow)
	for a: float in [2.2, 3.4, 4.6, 5.4]:
		var d := Vector2(cos(a), sin(a))
		var side := d.orthogonal() * 2.2
		look.fallen(spot(RAVE + d * 18.5 - side, 0.35), spot(RAVE + d * 18.5 + side, 0.35), 0.42)
	for i in 4:
		var light := OmniLight3D.new()
		light.omni_range = 20.0
		light.light_energy = 3.0
		add_child(light)
		_rave_lights.append(light)
		_rave_nodes.append(light)
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		var beam := look.shaft(spot(RAVE + Vector2(cos(a), sin(a)) * 10.0), 1.5, 16.0, _rave_beams)
		beam.reparent(self)
		_rave_nodes.append(beam)
	_place_marker("Druid Rave", spot(RAVE + Vector2(RAVE_R + 4.0, 0), 0.3))


## Where a line from `from` to `to` meets a boulder standing at `at`.
func _hit(at: Transform3D, kind: int, from: Vector3, to: Vector3) -> Vector3:
	var back := at.affine_inverse()
	var a := back * from
	var b := back * to
	var faces := (ForestLook.boulders()[kind % 3][0] as Mesh).get_faces()
	var best := to
	for i in range(0, faces.size(), 3):
		var h: Variant = Geometry3D.segment_intersects_triangle(a, b, faces[i], faces[i + 1], faces[i + 2])
		if h != null and (at * (h as Vector3)).distance_to(from) < best.distance_to(from):
			best = at * (h as Vector3)
	return best


static func rave_is_on() -> bool:
	return Clock.stage >= Clock.Stage.EVENING


func _process(delta: float) -> void:
	if not ready_to_use or _rave_glow == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in _flames.size():
		_flames[i].scale = Vector3(1.0, 1.0 + 0.22 * sin(t * (7.0 + i * 1.7) + i), 1.0)
		_flames[i].rotation.y = sin(t * 2.3 + i * 2.0) * 0.6
	var on := rave_is_on()
	for n: Node3D in _rave_nodes:
		n.visible = on
	if not on:
		for d: Variant in druids:
			if is_instance_valid(d):
				d.model.position.y = 0.0
				d.model.rotation.y = 0.0
		_rave_glow.emission = Color(0.35, 0.8, 0.6)
		_rave_glow.emission_energy_multiplier = 0.5
		return
	_beat += delta
	# The men wave their arms, bounce and swing round on the beat.
	for i in druids.size():
		var d: Variant = druids[i]
		if is_instance_valid(d) and d.idle_clip == "chat" and d.state == NPC.State.IDLE and not d.model.is_ragdoll():
			d.model.position.y = 0.14 * absf(sin(_beat * PI))
			d.model.rotation.y = 0.9 * sin(_beat * PI * 0.5 + i)
	var pulse := 0.65 + 0.35 * absf(sin(_beat * PI * 1.0))  # 120 beats a minute, every other one
	var color := Color.from_hsv(fmod(_beat * 0.07, 1.0), 0.75, 1.0)
	_rave_glow.emission = color
	_rave_glow.emission_energy_multiplier = 2.6 * pulse
	_rave_beams.set_shader_parameter("tint", Vector3(color.r, color.g, color.b) * pulse * 1.6)
	for i in _rave_lights.size():
		var a := _beat * 0.6 + TAU * i / 4.0
		_rave_lights[i].position = spot(RAVE + Vector2(cos(a), sin(a)) * 11.0, 4.0)
		_rave_lights[i].light_color = Color.from_hsv(fmod(_beat * 0.07 + i * 0.25, 1.0), 0.8, 1.0)
		_rave_lights[i].light_energy = 3.4 * pulse


# --- The Goblin Camp --------------------------------------------------------------------------------

func _goblin_camp() -> void:
	var hide := WorldLook.material("dirt", 1.6, Color(1.5, 1.15, 0.8))
	# Tents: two sloping hides on a ridge pole.
	for t: Array in [[Vector2(6, -7), 0.6], [Vector2(9, 3), 1.7], [Vector2(2, 9.5), 2.8], [Vector2(-7, 8), 3.9]]:
		var tent := Node3D.new()
		add_child(tent)
		tent.position = spot(GOBLINS + t[0])
		var to_fire := spot(GOBLINS) - tent.position
		tent.rotation.y = atan2(to_fire.x, to_fire.z)
		for side: float in [-1.0, 1.0]:
			var slab := _box(Vector3(side * 0.85, 1.05, 0), Vector3(2.75, 0.08, 3.4), WOOD, tent)
			slab.rotation.z = -side * 0.9
			(slab.get_child(0) as MeshInstance3D).material_override = hide
			for end: float in [-1.7, 1.7]:
				var pole := _deco(Vector3(side * 0.8, 1.2, end), Vector3(0.09, 3.1, 0.09), WOOD, tent)
				pole.rotation.z = side * 0.66
		(_box(Vector3(0, 0.9, -1.6), Vector3(1.7, 1.8, 0.08), WOOD, tent).get_child(0) as MeshInstance3D).material_override = hide
	# The fire, with a pot over it.
	for i in 5:
		var a := TAU * i / 5.0
		_deco(spot(GOBLINS + Vector2(cos(a), sin(a)) * 0.45, 0.15), Vector3(0.18, 0.18, 1.1), WOOD.darkened(0.3), self).rotation.y = -a + PI * 0.5
	for f: Array in [[Vector3(0, 0, 0), 0.34, 1.5, Color(1.0, 0.42, 0.08)], [Vector3(0.22, 0, 0.1), 0.24, 1.0, Color(1.0, 0.55, 0.12)], [Vector3(-0.2, 0, 0.16), 0.24, 1.15, Color(1.0, 0.5, 0.1)], [Vector3(-0.02, 0, -0.24), 0.22, 0.85, Color(1.0, 0.72, 0.25)]]:
		var tongue := SurfaceTool.new()
		tongue.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h: float = f[2]
		WorldLook._limb(tongue, [Vector3.ZERO, Vector3(0.03, h * 0.25, 0), Vector3(-0.06, h * 0.6, 0.03), Vector3(0.09, h, -0.03)], [f[1] * 0.6, f[1], f[1] * 0.55, 0.0], 7, false)
		var m := Fireball.fire_material()
		m.albedo_color = f[3]
		var flame := WorldLook.mesh(self, tongue.commit(), spot(GOBLINS, 0.1) + f[0], m)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.add_to_group("no_merge")
		_flames.append(flame)
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.22)
	fire.light_energy = 3.0
	fire.omni_range = 18.0
	fire.position = spot(GOBLINS, 2.0)
	add_child(fire)
	for c: Array in [[Vector2(-5, -3), 1.0], [Vector2(-5.9, -2.2), 0.8], [Vector2(-5.2, -2.7), 0.6], [Vector2(5.5, 7.5), 0.9]]:
		var crate := _box(spot(GOBLINS + c[0], c[1] * 0.5 + (0.95 if c[1] == 0.6 else 0.0)), Vector3.ONE * float(c[1]), WOOD.lightened(0.2), self, _rng.randf())
		crate.name = "Crate"
	# Sharp stakes round it, open towards the path.
	var stakes := SurfaceTool.new()
	stakes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	body.name = "Stakes"
	for i in 64:
		var a := TAU * i / 64.0
		var d := Vector2(cos(a), sin(a))
		if absf(angle_difference(a, PI + 0.3)) < 0.28 or i % 11 == 4:
			continue  # the way in, and a few gaps
		var foot := spot(GOBLINS + d * GOBLIN_R, -0.3)
		var tall := _rng.randf_range(2.1, 2.9)
		var lean := frame().basis * Vector3(d.x, 0, d.y) * 0.5
		WorldLook._limb(stakes, [foot, foot + lean * 0.75 + Vector3(0, tall * 0.8, 0), foot + lean + Vector3(0, tall, 0)], [0.17, 0.14, 0.0], 6, false)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.5, 2.6, 0.5)
		col.shape = shape
		col.position = foot + Vector3(0, 1.3, 0)
		col.basis = frame().basis * Basis(Vector3.UP, -a + PI * 0.5)
		body.add_child(col)
	stakes.index()
	stakes.generate_normals()
	WorldLook.mesh(self, stakes.commit(), Vector3.ZERO, WorldLook.material("redwood", 1.2, Color(1.2, 1.1, 0.95)))
	add_child(body)
	for k: float in [-1.0, 1.0]:  # skulls on poles by the way in
		var p := GOBLINS + Vector2(cos(PI + 0.3 + k * 0.3), sin(PI + 0.3 + k * 0.3)) * (GOBLIN_R + 0.8)
		_deco(spot(p, 1.3), Vector3(0.12, 2.6, 0.12), WOOD, self)
		var to := spot(Vector2(24, 214)) - spot(p)
		_skull(spot(p, 2.72), 1.3, Basis(Vector3.UP, atan2(to.x, to.z)))
	_place_marker("Goblin camp", spot(Vector2(24, 214), 0.3))


func _skull(at: Vector3, size: float, turn := Basis.IDENTITY) -> void:
	var m := SphereMesh.new()
	m.radius = 0.17
	m.height = 0.33
	m.radial_segments = 10
	m.rings = 6
	var b := (Basis(Vector3.UP, _rng.randf() * TAU) if turn == Basis.IDENTITY else turn).scaled(Vector3.ONE * size)
	var bone := _material(BONE.darkened(0.12), false)
	var dark := _material(Color(0.05, 0.04, 0.04), false)
	var box := BoxMesh.new()
	# The round top, cheeks, teeth and jaw; then the eyes and the nose.
	for part: Array in [[m, Vector3(0, 0.05, -0.03), Vector3(1.0, 1.0, 1.15), bone], [box, Vector3(0, -0.06, 0.09), Vector3(0.23, 0.13, 0.15), bone], [box, Vector3(0, -0.17, 0.09), Vector3(0.17, 0.07, 0.13), bone],
			[box, Vector3(-0.065, 0.015, 0.155), Vector3(0.085, 0.085, 0.04), dark], [box, Vector3(0.065, 0.015, 0.155), Vector3(0.085, 0.085, 0.04), dark], [box, Vector3(0, -0.06, 0.16), Vector3(0.035, 0.05, 0.02), dark], [box, Vector3(0, -0.13, 0.15), Vector3(0.14, 0.012, 0.02), dark]]:
		var mi := WorldLook.mesh(self, part[0], Vector3.ZERO, part[3])
		mi.transform = Transform3D(b * Basis.from_scale(part[2]), at + b * part[1])


## Where the main track ends: a heap of skulls, and skeletons in rags tied to sticks.
func _sticks() -> void:
	for i in 24:
		var a := _rng.randf() * TAU
		var out := 1.5 * sqrt(_rng.randf())
		_skull(spot(SKULLS + Vector2(cos(a), sin(a)) * out, 0.1 + (1.5 - out) * 0.45 * _rng.randf()), _rng.randf_range(0.8, 1.2))
	var rags := [Color(0.35, 0.16, 0.14), Color(0.25, 0.28, 0.2), Color(0.28, 0.24, 0.32), Color(0.4, 0.34, 0.2)]
	var i := 0
	for p: Vector2 in [Vector2(40, 382), Vector2(34, 396), Vector2(50, 396), Vector2(46, 412), Vector2(58, 404), Vector2(58, 414)]:
		var n := Node3D.new()
		add_child(n)
		n.position = spot(p)
		var to_path := spot(Vector2(30, 378)) - n.position
		n.rotation = Vector3(_rng.randf_range(-0.1, 0.1), atan2(to_path.x, to_path.z) + _rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.12, 0.12))
		_deco(Vector3(0, 1.5, -0.12), Vector3(0.13, 3.4, 0.13), WOOD, n)
		_deco(Vector3(0, 2.35, -0.12), Vector3(1.5, 0.1, 0.1), WOOD, n)
		_deco(Vector3(0, 2.0, 0), Vector3(0.07, 0.95, 0.07), BONE, n, false)  # spine, ribs, arms, legs
		for k in 4:
			_deco(Vector3(0, 2.3 - k * 0.14, 0.02), Vector3(0.42 - k * 0.04, 0.05, 0.22), BONE, n, false)
		for side: float in [-1.0, 1.0]:
			_deco(Vector3(side * 0.45, 2.4, 0), Vector3(0.55, 0.06, 0.06), BONE, n, false)
			_deco(Vector3(side * 0.12, 1.15, 0.02), Vector3(0.07, 0.8, 0.07), BONE, n, false).rotation.z = side * 0.08
		_deco(Vector3(0.03, 1.68, 0.02), Vector3(0.46, 0.6, 0.26), rags[i % 4], n, false).rotation.z = 0.1
		_skull(n.to_global(Vector3(0, 2.68, 0.06)), 1.15, n.basis * Basis.from_euler(Vector3(0.3, 0.2, 0.15)))
		i += 1
	_place_marker("Bodies on sticks", spot(Vector2(14, 345), 0.3))


func _signs() -> void:
	for s: Array in [[Vector2(3.2, 101), [["Druid Rave", Vector2(-60, 108)], ["Great Oak", Vector2(3, 150)], ["The road", Vector2(2, 30)]]],
			[Vector2(7.5, 230), [["Great Oak", Vector2(-38, 256)], ["The road", Vector2(1, 204)]]]]:
		var at := spot(s[0])
		var arrows: Array = []
		for a: Array in s[1]:
			var to := spot(a[1]) - at
			arrows.append([a[0], Vector2(to.x, to.z).normalized()])
		var post := SignPost.make(arrows)
		add_child(post)
		post.position = at
		post.name = "ForestSign"


func _place_marker(label: String, at: Vector3) -> void:
	var m := Marker3D.new()
	m.name = label.replace(" ", "")
	m.set_meta("label", label)
	m.position = at
	m.add_to_group("places")
	add_child(m)


# --- Who lives here ---------------------------------------------------------------------------------

var wolves: Array = []
var goblins: Array = []
var druids: Array = []
## How many wolves and goblins you've killed since you came (they're back next time it loads).
var _seen := {"wolves": false, "goblins": false}


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or not ready_to_use:
		return
	_timer = 1.0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var at := to_local_xz(player.global_position)
	for list: Array in [wolves, goblins, druids]:
		for i in range(list.size() - 1, -1, -1):
			if not is_instance_valid(list[i]):
				list.remove_at(i)
	_keep_people(at, DEN, "wolves", wolves, WOLVES_AT_NIGHT if Clock.stage >= Clock.Stage.NIGHT else WOLVES, Wildlife.enabled)
	_keep_people(at, GOBLINS, "goblins", goblins, GOBLIN_COUNT, Wildlife.enabled)
	_keep_druids(at)
	for w: NPC in wolves:
		if randf() < 0.1 and w.state == NPC.State.IDLE:
			var a := randf() * TAU
			w.stroll_to(spot(DEN + Vector2(cos(a), sin(a)) * randf_range(1.5, 8.0), 0.1))


## A pack: all there when you come near, gone when you're far away. The ones you killed stay dead until then.
func _keep_people(at: Vector2, home: Vector2, kind: String, list: Array, count: int, allowed: bool) -> void:
	var away := at.distance_to(home)
	if _seen[kind] and (away > PEOPLE_FAR or not allowed):
		_seen[kind] = false
		for n: NPC in list:
			n.queue_free()
		list.clear()
	elif not _seen[kind] and allowed and away < PEOPLE_NEAR and away > 20.0:
		_seen[kind] = true
		for i in count:
			var n := People.animal("wolf") if kind == "wolves" else People.goblin()
			n.sight = 18.0 if kind == "wolves" else 16.0
			n.add_to_group("forest_" + kind)
			add_child(n)
			var a := TAU * i / count + 0.3
			n.place_at(spot(home + Vector2(cos(a), sin(a)) * (3.2 if kind == "goblins" else 5.0), 0.15), randf() * TAU)
			list.append(n)


const DRUID_LINES := [
	["It's not a party. It's a ritual. With a drop."],
	["We've been dancing since Tuesday.", "What's a Tuesday?"],
	["Drink water. Hug bark."],
	["The trees love this one."],
	["I'm not lost. I live here. I think."],
	["Shh. The moss is listening.", "The moss says hi."],
	["My beard is a nest now. Don't wake Harold."],
	["The stones aren't glowing? Then it's just me."],
]


func _keep_druids(at: Vector2) -> void:
	var want := 0
	if at.distance_to(RAVE) < PEOPLE_NEAR or (not druids.is_empty() and at.distance_to(RAVE) < PEOPLE_FAR):
		want = DRUIDS if rave_is_on() else DRUIDS_BY_DAY
	while druids.size() > want:
		(druids.pop_back() as NPC).queue_free()
	while druids.size() < want:
		var i := druids.size()
		var robe := Color.from_hsv(0.22 + 0.05 * (i % 4), 0.45, 0.28 + 0.05 * (i % 3))
		var d := People.named("druid_%d" % i, "Druid", {"body": 0 if i % 3 != 2 else 1, "hair": i % 6, "hair_color": (i + 2) % 5, "beard": 2 if i % 3 != 2 else 0, "beard_color": (i + 2) % 5, "face": i % 3}, robe, robe.darkened(0.25))
		d.one_liners.assign(DRUID_LINES[i])
		d.add_to_group("druids")
		add_child(d)
		_robe(d, robe, i)
		var a := TAU * i / DRUIDS + 0.55
		var p := RAVE + Vector2(cos(a), sin(a)) * (8.0 + 2.0 * (i % 2))
		if i == 0:
			p = RAVE + Vector2(-2.2, -2.0)  # the one with the stump
		var in_ := spot(RAVE) - spot(p)
		d.place_at(spot(p, 0.1), atan2(-in_.x, -in_.z))
		druids.append(d)
	for d: NPC in druids:
		var dances := d.model.anim.has_animation("flirt")  # (only the women's body has a dance)
		d.idle_clip = "idle" if not rave_is_on() else ("flirt" if dances else "chat")


## A druid's robe: long sleeves, a long skirt on the hips, and antlers on every other one.
func _robe(n: NPC, color: Color, i: int) -> void:
	n.model.set_region_color(CharacterModel.Region.FOREARM, color)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = color
	var skirt := CylinderMesh.new()
	var waist := 0.17 if i % 3 != 2 else 0.135
	skirt.top_radius = waist
	skirt.bottom_radius = 0.42
	skirt.height = 0.92
	skirt.radial_segments = 12
	_pin(n, "mixamorig_Hips", skirt, Vector3(0, 0.58, 0), cloth)
	var belt := CylinderMesh.new()
	belt.top_radius = waist + 0.005
	belt.bottom_radius = waist + 0.022
	belt.height = 0.07
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.5, 0.36, 0.18)
	_pin(n, "mixamorig_Hips", belt, Vector3(0, 1.0, 0), leather)
	if i % 2 == 1:
		return
	var antlers := SurfaceTool.new()
	antlers.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: float in [-1.0, 1.0]:
		WorldLook._limb(antlers, [Vector3(k * 0.07, 0, 0), Vector3(k * 0.2, 0.12, 0), Vector3(k * 0.26, 0.3, 0.02), Vector3(k * 0.2, 0.46, 0)], [0.022, 0.02, 0.016, 0.0], 5, false)
		WorldLook._limb(antlers, [Vector3(k * 0.2, 0.12, 0), Vector3(k * 0.3, 0.2, -0.04), Vector3(k * 0.38, 0.32, -0.05)], [0.016, 0.013, 0.0], 5, false)
		WorldLook._limb(antlers, [Vector3(k * 0.25, 0.27, 0.01), Vector3(k * 0.33, 0.35, 0.03), Vector3(k * 0.36, 0.46, 0.03)], [0.014, 0.01, 0.0], 5, false)
	antlers.generate_normals()
	var bone := StandardMaterial3D.new()
	bone.albedo_color = BONE.darkened(0.25)
	_pin(n, "mixamorig_Head", antlers.commit(), Vector3(0, 1.74, 0), bone)


## Fixes a mesh to a bone: `at` is where it sits when the body stands still (feet at 0).
func _pin(n: NPC, bone: String, mesh: Mesh, at: Vector3, mat: Material) -> void:
	var sk := n.model.skeleton
	var hold := BoneAttachment3D.new()
	hold.bone_name = bone
	sk.add_child(hold)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	hold.add_child(mi)
	var to_model := n.model.global_transform.affine_inverse() * sk.global_transform
	mi.transform = (to_model * sk.get_bone_global_rest(sk.find_bone(bone))).affine_inverse() * Transform3D(Basis.IDENTITY, at)
	mi.layers = n.model.body_mesh().layers
