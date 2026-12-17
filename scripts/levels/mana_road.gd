class_name ManaRoad
extends GreyBoxLevel
## The road from Mountain Drive down to the Mana Well (GDD §36.2): a dirt road over a green ridge, about
## 850 m. Built like RoadRegion, in one piece: rows across the road, and the height of a point depends only
## on how far along (t) and how far to the right (u) it is. RegionStreamer loads it when you're near.

## Where it leaves Mountain Drive (metres along that road), on the right.
const FROM_S := 3930.0
const HALF := 40.0  # how far its land reaches on either side
const WALL := 34.0
const ROAD_HALF := 3.4
const ROW := 5.0
const COLUMNS := [-40.0, -36.0, -32.0, -28.0, -24.0, -20.0, -16.0, -12.0, -9.0, -7.0, -5.0, -3.6, 0.0, 3.6, 5.0, 7.0, 9.0, 12.0, 16.0, 20.0, 24.0, 28.0, 32.0, 36.0, 40.0]
## Over Mountain Drive's own land it goes down this steep (RoadRegion.height).
const SLOPE := 0.065
## Its bends on the way (x, z); it starts and ends where the two others say.
const BENDS := [Vector2(330, -3302), Vector2(520, -3282), Vector2(700, -3172)]
## Where it goes over into the well's land (map point).
const LAST := Vector2(-37, 179)

static var _curve: Curve3D
static var _noise: FastNoiseLite

var ready_to_use := false
var _look: ForestLook
var _rng := RandomNumberGenerator.new()


# --- Its line and its land ----------------------------------------------------------------------------

static func curve() -> Curve3D:
	if _curve == null:
		var c := Curve3D.new()
		c.bake_interval = 2.0
		var a := RoadPath.point(FROM_S, RoadPath.HALF_WIDTH)
		a.y = RoadPath.centre(FROM_S).y - drop(RoadPath.HALF_WIDTH)
		var hub := ManaWell.get_land().frame
		var z := hub * Vector3(LAST.x, 0, LAST.y)
		var pts: Array[Vector3] = [a]
		for i in BENDS.size():
			var b: Vector2 = BENDS[i]
			pts.append(Vector3(b.x, 0, b.y))
		pts.append(z)
		var long := 0.0
		for i in pts.size() - 1:
			long += Vector2(pts[i].x - pts[i + 1].x, pts[i].z - pts[i + 1].z).length()
		var gone := 0.0
		for i in range(1, pts.size() - 1):
			gone += Vector2(pts[i].x - pts[i - 1].x, pts[i].z - pts[i - 1].z).length()
			pts[i].y = lerpf(a.y, z.y, gone / long)
		for i in pts.size():
			var way := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			if i == 0:
				way = RoadPath.right(FROM_S) - Vector3(0, SLOPE, 0)
			elif i == pts.size() - 1:
				way = hub.basis.x
			c.add_point(pts[i], -way * pts[i].distance_to(pts[maxi(i - 1, 0)]) * 0.34, way * pts[i].distance_to(pts[mini(i + 1, pts.size() - 1)]) * 0.34)
		_curve = c
	return _curve


## How far it has gone down, u metres from Mountain Drive's middle.
static func drop(u: float) -> float:
	return maxf(0.0, u - 7.0) * SLOPE


static func length() -> float:
	return curve().get_baked_length()


static func centre(t: float) -> Vector3:
	return curve().sample_baked(clampf(t, 0.0, length()), true)


static func forward(t: float) -> Vector3:
	var d := centre(t + 1.0) - centre(t - 1.0)
	return Vector3(d.x, 0, d.z).normalized()


static func right(t: float) -> Vector3:
	var f := forward(t)
	return Vector3(-f.z, 0, f.x)


## A point on its land, with the height of the ground.
static func spot(t: float, u: float, up: float = 0.0) -> Vector3:
	var p := _flat(t, u)
	p.y = height(t, u) + up
	return p


static func _flat(t: float, u: float) -> Vector3:
	var over := minf(t, 0.0) + maxf(t - length(), 0.0)  # straight on past its ends
	return centre(t) + right(t) * u + forward(t) * over


static func local_of(world: Vector3) -> Vector2:
	var t := curve().get_closest_offset(world)
	return Vector2(t, (world - centre(t)).dot(right(t)))


static func distance_to(world: Vector3) -> float:
	var p := curve().get_closest_point(world)
	return Vector2(p.x - world.x, p.z - world.z).length()


static func contains(world: Vector3, margin: float = 0.0) -> bool:
	if distance_to(world) > HALF + margin or ManaWell.get_land().contains(world):
		return false
	var l := RoadPath.local_of(world)
	return absf(l.y) > RoadPath.HALF_WIDTH


static func height(t: float, u: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 3637
		_noise.frequency = 0.02
	var a := absf(u)
	var road := centre(t).y
	var y := road + 3.2 * _noise.get_noise_2d(t, u) * smoothstep(5.0, 20.0, a) - maxf(0.0, a - 20.0) * 0.6
	if a < 4.6:
		y = road
	# At the start it's just as high as Mountain Drive's land, and goes on under it.
	if t < 34.0:
		var l := RoadPath.local_of(_flat(t, u))
		var past := l.y - RoadPath.HALF_WIDTH
		var edge := RoadRegion.height(l.x, RoadPath.HALF_WIDTH)
		y = lerpf(edge, y, smoothstep(0.0, 30.0, past))
		if past < -0.1:
			y = edge - 0.5
	# And at the end, as the edge of the well's land.
	var k := smoothstep(length() - 60.0, length() - 4.0, t)
	if k > 0.0:
		y = lerpf(y, ManaWell.get_land().spot(LAST + Vector2(0, u)).y, k)
	return y


# --- Building -----------------------------------------------------------------------------------------

func _breathe(background: bool) -> void:
	if background and is_inside_tree():
		await get_tree().process_frame


func build(background: bool) -> void:
	_rng.seed = 3637
	_look = ForestLook.new()
	_look.name = "Look"
	add_child(_look)
	_look.set_process(false)
	var land := ManaWell.get_land()
	RoadRegion.height(FROM_S, RoadPath.HALF_WIDTH)  # (so the other thread finds it ready)
	if background and not land.ready:
		var job := WorkerThreadPool.add_task(land.prepare)
		while not WorkerThreadPool.is_task_completed(job) and is_inside_tree():
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(job)
		if not is_inside_tree():
			return  # you left meanwhile
	land.prepare()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := length()
	var rows := ceili((long + 8.0) / ROW)
	var prev: Array = []
	for i in rows + 1:
		var t := minf(-8.0 + i * ROW, long)
		var row: Array = []
		for u: float in COLUMNS:
			row.append([spot(t, u), Vector2(u, t)])
		for side in 2:  # and down to the plain, so there's no edge to look under
			var u := HALF if side else -HALF
			var top: Vector3 = row[-1 if side else 0][0]
			var fall := maxf(top.y - RoadRegion.FLOOR_Y + 0.5, 0.5)
			var foot := _flat(t, u + signf(u) * minf(fall * 0.9, 34.0))
			foot.y = top.y - fall
			if side:
				row.append([foot, Vector2(u + fall, t)])
			else:
				row.push_front([foot, Vector2(u - fall, t)])
		if not prev.is_empty():
			for j in row.size() - 1:
				for v: Array in [prev[j], row[j], prev[j + 1], prev[j + 1], row[j], row[j + 1]]:
					st.set_uv(v[1])
					st.set_color(Color(0, 1, 0))
					st.add_vertex(v[0])
		prev = row
		if i % 10 == 0:
			await _breathe(background)
	st.index()
	st.generate_normals()
	await _breathe(background)
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Land"
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/road_land.gdshader")
	for t: Array in [["moss_tex", "moss"], ["grass_tex", "grass"], ["road_tex", "forest_path"], ["path_tex", "forest_path"], ["rock_tex", "boulder"]]:
		mat.set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	mat.set_shader_parameter("road_half", ROAD_HALF)
	mi.material_override = mat
	add_child(mi)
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
	_walls()
	_plants()
	var mark := Marker3D.new()
	mark.name = "ManaRoadMiddle"
	mark.set_meta("label", "Road to the Mana Well")
	mark.position = spot(long * 0.5, 0.0, 0.4)
	mark.add_to_group("places")
	add_child(mark)
	ready_to_use = true


## Invisible walls along both sides.
func _walls() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	var long := length()
	var n := ceili(long / 20.0)
	for side: float in [-1.0, 1.0]:
		for i in n:
			var a := _flat(long * i / n, WALL * side)
			var b := _flat(long * (i + 1) / n, WALL * side)
			var shape := BoxShape3D.new()
			shape.size = Vector3(1.0, 60.0, Vector2(a.x - b.x, a.z - b.z).length() + 1.5)
			var col := CollisionShape3D.new()
			col.shape = shape
			col.position = (a + b) * 0.5 + Vector3(0, 8.0, 0)
			col.rotation.y = atan2(b.x - a.x, b.z - a.z)
			body.add_child(col)
	add_child(body)


func _plants() -> void:
	var trees: Array = []
	var grass: Array = []
	var bushes: Array = []
	var ferns: Array = []
	var long := length()
	for i in 1500:
		var t := _rng.randf_range(6.0, long - 2.0)
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var turn := Basis(Vector3.UP, _rng.randf() * TAU)
		if i % 9 == 0:
			var u := side * _rng.randf_range(9.0, 39.0)
			trees.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.7, 1.35)), spot(t, u, -0.2)))
			continue
		var u := side * (ROAD_HALF + 1.2 + 22.0 * pow(_rng.randf(), 1.6))
		if _rng.randf() < 0.07 and absf(u) > 8.0:
			bushes.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.8, 1.5)), spot(t, u, -0.05)))
		elif _rng.randf() < 0.1:
			ferns.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.6, 1.1)), spot(t, u, -0.05)))
		else:
			grass.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.35, 0.8)), spot(t, u, -0.05)))
	WorldLook.plant(self, trees, WorldLook.material("bark", 2.2), [WorldLook.leaf_material(Color(0.8, 1.05, 0.85)), WorldLook.leaf_material(Color(0.65, 1.0, 0.8))])
	_look.undergrowth(ferns, bushes, grass)
	for i in 34:
		var u := (1.0 if i % 2 else -1.0) * _rng.randf_range(8.0, 30.0)
		var size := Vector3(_rng.randf_range(1.2, 3.6), _rng.randf_range(0.9, 2.6), _rng.randf_range(1.2, 3.6))
		_look.boulder(spot(_rng.randf_range(10.0, long - 10.0), u, 0.15), size, _rng.randf() * TAU, i)
