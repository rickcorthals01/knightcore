class_name BoarTracks
extends RefCounted
## The special boar's footprints (GDD §36.3): where they go, and how they're laid on the ground.

## On the lodge's land, from the Broken Wood, behind the lodge and over the bridge to the road (map points).
const LODGE_WAY := [Vector2(306, 72), Vector2(276, 92), Vector2(244, 103), Vector2(212, 107), Vector2(178, 107), Vector2(148, 116), Vector2(126, 134), Vector2(104, 158), Vector2(82, 180), Vector2(66, 196), Vector2(52, 203), Vector2(30, 212), Vector2(10, 218)]
## From the well, past the giant flowers to the Stone Meadow.
const WELL_WAY := [Vector2(186, 166), Vector2(204, 174), Vector2(224, 184), Vector2(238, 198), Vector2(232, 216), Vector2(212, 227), Vector2(186, 234), Vector2(160, 240), Vector2(138, 243)]
## Along the roads there's a patch of prints every so many metres, on the right-hand side.
const EVERY := 130.0
const PATCH := 16.0
const ROAD_U := 3.3
const STEP := 0.85

## Nothing grows on a trail: you walk it with your eyes on the ground.
static func is_on(way: Array, p: Vector2, room: float) -> bool:
	for i in way.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1]).distance_to(p) < 1.6 + room * 0.3:
			return true
	return false


static var _road: Array[Vector3] = []
static var _mesh: ArrayMesh


## The patches along the Black Forest road, Mountain Drive and the road down to the well:
## [[which road, metres along it], ...].
static func patches() -> Array:
	var out: Array = []
	var s := HuntersLodge.ROAD_S + 70.0
	while s < ManaRoad.FROM_S - 60.0:
		out.append(["road", s])
		s += EVERY
	out.append(["road", ManaRoad.FROM_S - 22.0])
	var t := 70.0
	while t < ManaRoad.length() - 40.0:
		out.append(["mana", t])
		t += EVERY
	return out


static func patch_at(p: Array, along: float = 0.0, side: float = 0.0) -> Vector3:
	if p[0] == "mana":
		return ManaRoad.spot(float(p[1]) + along, ManaRoad.ROAD_HALF + 0.8 + side)
	var u := ROAD_U + side
	var at := RoadPath.point(float(p[1]) + along, u)
	at.y = RoadRegion.height(float(p[1]) + along, u)
	return at


## The middle of every patch.
static func road_spots() -> Array[Vector3]:
	if _road.is_empty():
		for p: Array in patches():
			_road.append(patch_at(p, PATCH * 0.5))
	return _road


## The prints of one patch, under `parent`.
static func lay_patch(parent: Node3D, p: Array) -> Node3D:
	var xfs: Array[Transform3D] = []
	var n := int(PATCH / STEP)
	for i in n:
		var side := 0.42 if i % 2 else -0.42
		var d := i * STEP
		var at := patch_at(p, d, side)
		xfs.append(_print(at, patch_at(p, d + 0.5, side), patch_at(p, d, side + 0.5)).scaled_local(Vector3.ONE * 1.5))  # (big: you drive past)
	var prints := _lay(parent, xfs, false)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.075, 0.04)  # wet mud, dark on the pale stones
	m.roughness = 1.0
	prints.material_override = m
	return prints


## A line of prints over a hub's land (map points), from the first to the last.
static func lay_line(parent: Node3D, land: HubLand, way: Array, wet: bool) -> Node3D:
	var xfs: Array[Transform3D] = []
	var n := 0
	for leg in way.size() - 1:
		var a: Vector2 = way[leg]
		var b: Vector2 = way[leg + 1]
		var along := (b - a).normalized()
		var right := Vector2(-along.y, along.x)
		for i in int(a.distance_to(b) / (STEP * 1.25)):
			n += 1
			if n % 14 > 10:
				continue  # it isn't one long line: now and then you have to look
			var p := a + along * i * STEP * 1.25 + right * (0.3 if n % 2 else -0.3) + right * 0.5 * sin(n * 0.35)
			if land.value(land.stream, p) < 2.6:
				continue
			xfs.append(_print(land.spot(p), land.spot(p + along * 0.5), land.spot(p + right * 0.5)))
	return _lay(parent, xfs, wet)


## A print at a point, lying on the ground: the two others are a bit ahead and a bit to the right.
static func _print(at: Vector3, ahead: Vector3, beside: Vector3) -> Transform3D:
	var f := (ahead - at).normalized()
	var r := (beside - at).normalized()
	var up := r.cross(f).normalized()
	return Transform3D(Basis(f.cross(up).normalized(), up, -f), at + up * 0.07)


static func _lay(parent: Node3D, xfs: Array[Transform3D], wet: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _hoof()
	mm.instance_count = xfs.size()
	var back := parent.global_transform.affine_inverse()
	for i in xfs.size():
		mm.set_instance_transform(i, back * xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "BoarTracks"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("no_merge")
	if wet:
		mi.material_override = OrcKit.glow(ManaWell.CYAN, 1.6)
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.6, 0.43)  # dried mud: pale, so you see it in the dark forest
		m.emission_enabled = true
		m.emission = Color(0.16, 0.125, 0.085)
		m.roughness = 1.0
		mi.material_override = m
	parent.add_child(mi)
	return mi


## One hoof print: two long toes and two dots behind them, as big as a dinner plate.
static func _hoof() -> ArrayMesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for o: Array in [[Vector2(-0.1, -0.04), Vector2(0.085, 0.24), 0.16], [Vector2(0.1, -0.04), Vector2(0.085, 0.24), -0.16], [Vector2(-0.16, 0.27), Vector2(0.055, 0.065), 0.0], [Vector2(0.16, 0.27), Vector2(0.055, 0.065), 0.0]]:
		for i in 10:
			for v: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 10.0), Vector2.from_angle(TAU * (i + 1) / 10.0)]:
				var p := (v * (o[1] as Vector2)).rotated(float(o[2])) + (o[0] as Vector2)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x, 0, p.y))
	_mesh = st.commit()
	return _mesh
