class_name OrcCamp
extends GreyBoxLevel
## The Orc Camps (GDD §33.1, docs/orc_camp_map.png): a muddy war zone south-west of Smalltowne. No
## man's land, the big ditch, the Orc Fort in an old ruined castle with the Big Orc, Skull Hill with the
## War Chief, the friendly Party Orcs, and the places round them. RegionStreamer loads it when you're
## near. OrcLand knows the ground, OrcLook the rocks, trees and fog, OrcPlaces builds the places.

const ENTRY := Vector2(425.6, 55.0)
const ENTRY_YAW := 2.13

## Who lives where: [name, middle, how far spread, who]. They come when you're near.
const GROUPS := [
	["front_orcs", Vector2(355, 106), 9.0, {"orc": 6}],
	["front_goblins", Vector2(380, 90), 9.0, {"goblin": 5}],
	["catapults", Vector2(214, 42), 8.0, {"orc": 4}],
	["beasts", Vector2(46, 158), 5.0, {"beast": 2}],
	["beasts_south", Vector2(42, 186), 4.0, {"beast": 1}],
	["keepers", Vector2(58, 172), 4.0, {"orc": 2}],
	["prison", Vector2(328, 266), 8.0, {"orc": 5}],
	["mud_ring", Vector2(184, 316), 5.0, {"orc": 4}],
	["fort_gate", Vector2(246, 178), 8.0, {"orc": 5}],
	["fort_statue", Vector2(208, 192), 8.0, {"orc": 5}],
	["fort_yard", Vector2(226, 222), 9.0, {"orc": 5}],
	["fort_west", Vector2(164, 226), 10.0, {"orc": 5}],
	["skull_hill", Vector2(74, 303), 9.0, {"orc": 8}],
	["chief", Vector2(66, 311), 1.0, {"chief": 1}],
	["party", Vector2(386, 306), 8.0, {"party": 6}],
]
const NEAR := 95.0
const GONE := 145.0
## How often the catapults throw something at you on the road (seconds).
const THROW_EVERY := Vector2(7.0, 11.0)

## DRAFT lines: rewrite freely.
const PARTY_LINES := [
	["We don't do war. War starts at six in the morning."],
	["The others smash things.", "We smash purp."],
	["Mind the pot. And the orc behind the pot."],
	["Tired? The blue tent's free.", "Not the pink one. Never the pink one."],
	["They kicked us out of the fort for dancing.", "Worth it."],
	["What colour is purp?", "Purp."],
]
const PARTY_COLORS := [Color(0.5, 0.25, 0.7), Color(0.8, 0.35, 0.55), Color(0.25, 0.5, 0.75), Color(0.85, 0.65, 0.2), Color(0.3, 0.65, 0.4), Color(0.75, 0.4, 0.2)]

var ready_to_use := false
var look: OrcLook
## group name -> the people in it (the ones you killed are gone until you've been away).
var people: Dictionary = {}
var catapults: Array[OrcCatapult] = []
var _waiting: Array = []  # [group, kind, number], still to appear
var _timer := 0.0
var _throw_in := 5.0
var _rng := RandomNumberGenerator.new()
var _beat := 0.0


static func entry() -> Vector3:
	return OrcLand.level(ENTRY, 1.0)


func _breathe(background: bool) -> void:
	if background and is_inside_tree():
		await get_tree().process_frame


# --- Building -------------------------------------------------------------------------------------------

func build(background: bool) -> void:
	_rng.seed = 331
	look = OrcLook.new()
	look.name = "Look"
	add_child(look)
	if background and not OrcLand.ready:
		var job := WorkerThreadPool.add_task(OrcLand.prepare)
		while not WorkerThreadPool.is_task_completed(job) and is_inside_tree():
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(job)
		if not is_inside_tree():
			return  # you left meanwhile
	OrcLand.prepare()
	await _land(background)
	_edges()
	_water()
	await _breathe(background)
	await _nature(background)
	for what: Callable in OrcPlaces.all(self):
		what.call()
		await _breathe(background)
	_markers()
	ready_to_use = true


## The land, in pieces so what's behind you isn't drawn.
func _land(background: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/ash_land.gdshader")
	for t: Array in [["ash_tex", "ash"], ["cracked_tex", "cracked"], ["mud_tex", "mud"], ["rock_tex", "cliff"], ["grass_tex", "grass"]]:
		mat.set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	var im := Image.create(OrcLand.NX, OrcLand.NY, false, Image.FORMAT_RGBAH)
	for j in OrcLand.NY:
		for i in OrcLand.NX:
			var k := j * OrcLand.NX + i
			im.set_pixel(i, j, Color(OrcLand.track[k], OrcLand.ditch[k], OrcLand.mud[k], OrcLand.green[k]))
		if j % 40 == 39:
			await _breathe(background)
	mat.set_shader_parameter("field", ImageTexture.create_from_image(im))
	var corner := OrcLand.level(OrcLand.GRID.position)
	mat.set_shader_parameter("field_at", Vector2(corner.x, corner.z))
	mat.set_shader_parameter("field_size", OrcLand.GRID.size)
	mat.set_shader_parameter("field_cells", Vector2(OrcLand.NX, OrcLand.NY))
	var size := 45
	var body := StaticBody3D.new()
	body.name = "LandCollision"
	add_child(body)
	for cj in ceili((OrcLand.NY - 1) / float(size)):
		for ci in ceili((OrcLand.NX - 1) / float(size)):
			var i0 := ci * size
			var j0 := cj * size
			var i1 := mini(i0 + size, OrcLand.NX - 1)
			var j1 := mini(j0 + size, OrcLand.NY - 1)
			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var index := PackedInt32Array()
			var wide := i1 - i0 + 1
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var k := j * OrcLand.NX + i
					verts.append(Vector3(corner.x + i * OrcLand.STEP, OrcLand.ORIGIN.y + OrcLand.ground[k], corner.z + j * OrcLand.STEP))
					var l := OrcLand.ground[k - 1 if i > 0 else k]
					var r := OrcLand.ground[k + 1 if i < OrcLand.NX - 1 else k]
					var u := OrcLand.ground[k - OrcLand.NX if j > 0 else k]
					var d := OrcLand.ground[k + OrcLand.NX if j < OrcLand.NY - 1 else k]
					normals.append(Vector3(l - r, OrcLand.STEP * 2.0, u - d).normalized())
			for j in j1 - j0:
				for i in i1 - i0:
					var a := j * wide + i
					for v: int in [a, a + 1, a + wide, a + 1, a + wide + 1, a + wide]:
						index.append(v)
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_INDEX] = index
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var land := MeshInstance3D.new()
			land.name = "Land"
			land.mesh = mesh
			land.material_override = mat
			add_child(land)
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(mesh.get_faces())
			shape.backface_collision = true
			var col := CollisionShape3D.new()
			col.shape = shape
			body.add_child(col)
			await _breathe(background)


## Invisible walls all round. (The road in is shut with rocks until the Goblin Forest is there.)
func _edges() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	var b := OrcLand.BOUNDS
	# East, with a gap where the road comes in from the Goblin Forest.
	const GATE := 38.0
	const GAP := 6.0
	for w: Array in [[Vector2(b.position.x, b.get_center().y), Vector2(1, b.size.y)], [Vector2(b.end.x, (GATE - GAP) * 0.5), Vector2(1, GATE - GAP)],
			[Vector2(b.end.x, (GATE + GAP + b.end.y) * 0.5), Vector2(1, b.end.y - GATE - GAP)],
			[Vector2(b.get_center().x, b.position.y), Vector2(b.size.x, 1)], [Vector2(b.get_center().x, b.end.y), Vector2(b.size.x, 1)]]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(w[1].x, 70.0, w[1].y)
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = OrcLand.level(w[0], 25.0)
		body.add_child(col)
	add_child(body)


## The mud in the ditch, and water in the craters and pools.
func _water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line: Array = OrcLand.DITCH
	var sides: Array = []
	for i in line.size():
		var along: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		sides.append(along.orthogonal() * 8.2)
	for i in line.size() - 1:
		var up := OrcLand.DITCH_WATER
		for s: float in [-1.0, 1.0]:
			var a := OrcLand.level(line[i], up)
			var b := OrcLand.level(line[i + 1], up)
			var c := OrcLand.level(line[i + 1] + sides[i + 1] * s, up)
			var d := OrcLand.level(line[i] + sides[i] * s, up)
			for v: Array in [[a, 0], [b, 0], [c, 1], [a, 0], [c, 1], [d, 1]]:
				st.set_uv(Vector2(0, v[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
		var wet := Water.new()
		wet.name = "DitchWater"
		var shape := BoxShape3D.new()
		var mid: Vector2 = (line[i] + line[i + 1]) * 0.5
		var way: Vector2 = line[i + 1] - line[i]
		shape.size = Vector3(14.0, 1.6, way.length() + 2.0)
		var col := CollisionShape3D.new()
		col.shape = shape
		wet.add_child(col)
		wet.position = OrcLand.level(mid, up - 0.8)
		wet.rotation.y = atan2(way.x, way.y)
		add_child(wet)
	var mi := WorldLook.mesh(self, st.commit(), Vector3.ZERO, OrcLook.water_material(Color(0.3, 0.26, 0.21), 0.8, 0.02))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pale := OrcLook.water_material(Color(0.4, 0.41, 0.38), 0.3)
	for c: Array in OrcLand.craters:
		if c[2]:
			look.water(OrcLand.spot(c[0], c[1] * 0.14), c[1] * 0.72, pale)
	for c: Array in OrcLand.pools:
		look.water(OrcLand.level(c[0], -0.2), c[1] * 0.95, pale)


# --- Rocks, trees and reeds -------------------------------------------------------------------------------

func _at(p: Vector2, size: float, sink: float = 0.0, tilt: float = 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, _rng.randf() * TAU)
	if tilt > 0.0:
		b = Basis.from_euler(Vector3(_rng.randf_range(-tilt, tilt), 0, _rng.randf_range(-tilt, tilt))) * b
	return Transform3D(b.scaled_local(Vector3.ONE * size), OrcLand.spot(p, -sink))


func _nature(background: bool) -> void:
	var spires: Array = [[], [], [], []]
	var rocks: Array = [[], [], []]
	var trees: Array = [[], [], [], []]
	var stumps: Array = [[], [], []]
	var taken: Array = []  # [place, room]
	# The edge: a wall of tall rocks, with boulders among them and more of them up the hills behind.
	var b := OrcLand.BOUNDS
	var s := 0.0
	while s < (b.size.x + b.size.y) * 2.0:
		var edge := _along_edge(s)
		var p: Vector2 = edge[0]
		var out: Vector2 = edge[1]
		for ring in 3:
			var q := p + out * (ring * 10.0 + _rng.randf_range(-7.0, 2.0)) + out.orthogonal() * _rng.randf_range(-4.0, 4.0)
			if OrcLand.track_distance(q) < 6.0 + ring * 2.0 or OrcLand.ditch_distance(q) < 12.0:
				continue
			if _rng.randf() < 0.62:
				spires[_rng.randi() % 4].append(_at(q, _rng.randf_range(0.75, 1.5) + ring * 0.2, 0.6, 0.12))
			else:
				rocks[_rng.randi() % 3].append(_at(q, _rng.randf_range(2.2, 4.6), 1.0, 0.3))
		s += 6.5
	await _breathe(background)
	# Groups of tall rocks with boulders and a splintered stump at their feet; dead trees and stumps between.
	for i in 900:
		if i % 100 == 0:
			await _breathe(background)
		var p := Vector2(_rng.randf_range(14, 446), _rng.randf_range(14, 366))
		var big := i < 420
		var room := 13.0 if big else 6.0
		if not OrcLand.is_free(p, 5.5 if big else 3.0) or (p.distance_to(OrcLand.BATTLE) < 60.0 and _rng.randf() < 0.8) \
				or taken.any(func(t: Array) -> bool: return p.distance_to(t[0]) < t[1] + room):
			continue
		taken.append([p, 9.0 if big else 5.0])
		if big:
			var turn := _rng.randf() * TAU
			for n in _rng.randi_range(2, 4):
				spires[(i + n) % 4].append(_at(p + Vector2.from_angle(turn + n * 2.2) * _rng.randf_range(1.2, 4.2), _rng.randf_range(0.55, 1.25), 0.4, 0.1))
			for n in _rng.randi_range(3, 6):
				var q := p + Vector2.from_angle(turn + n * 1.3 + 0.5) * _rng.randf_range(4.0, 6.5)
				if OrcLand.track_distance(q) > 2.5:
					rocks[n % 3].append(_at(q, _rng.randf_range(0.6, 1.9), 0.25, 0.3))
			var foot := p + Vector2.from_angle(turn + 4.4) * 6.8
			if _rng.randf() < 0.7 and OrcLand.track_distance(foot) > 2.5:
				stumps[_rng.randi() % 3].append(_at(foot, _rng.randf_range(0.8, 1.4), 0.0, 0.12))
		elif _rng.randf() < 0.72:
			trees[_rng.randi() % 4].append(_at(p, _rng.randf_range(0.8, 1.35), 0.0, 0.06))
		else:
			stumps[_rng.randi() % 3].append(_at(p, _rng.randf_range(0.9, 1.5), 0.0, 0.14))
	# A few great split trees where you walk past them.
	for t: Array in [[Vector2(300, 66), 0, 1.35], [Vector2(330, 156), 1, 1.2], [Vector2(150, 80), 0, 1.3], [Vector2(86, 168), 1, 1.35], [Vector2(112, 300), 0, 1.4], [Vector2(290, 336), 1, 1.2], [Vector2(412, 258), 0, 1.2], [Vector2(428, 74), 0, 1.15], [Vector2(67, 67), 1, 1.1], [Vector2(212, 108), 0, 1.25]]:
		trees[t[1]].append(_at(t[0], t[2]))
	var rock := OrcLook.rock_material()
	for v in 4:
		look.scatter(OrcLook.spires()[v], spires[v], rock, 260.0)
		look.rock_bodies(OrcLook.spires()[v], spires[v])
		await _breathe(background)
	for v in 3:
		look.scatter(OrcLook.rocks()[v], rocks[v], rock, 200.0)
		look.rock_bodies(OrcLook.rocks()[v], rocks[v])
		look.scatter(OrcLook.stumps()[v], stumps[v], OrcLook.wood_material(), 150.0)
		look.round_bodies(stumps[v], 0.75, 2.0)
		await _breathe(background)
	var dark := WorldLook.material("dead_wood", 2.6, Color(0.42, 0.37, 0.31), true)
	for v in 4:
		look.scatter(OrcLook.dead_trees()[v], trees[v], OrcLook.wood_material() if v > 1 else dark, 230.0)
		look.round_bodies(trees[v], 0.8 if v < 2 else 0.4, 5.0)
	# Crows, in the thick trees and where something's lying about.
	for v in 2:
		for t: Transform3D in trees[v]:
			for perch: Vector3 in OrcLook.PERCHES[v]:
				if _rng.randf() < 0.3:
					add_child(Crow.make(t * perch, _rng.randf() * TAU))
	for p: Vector2 in [Vector2(372, 108), Vector2(373, 109.4), Vector2(340, 88), Vector2(122, 104), Vector2(123, 102.6), Vector2(80, 292), Vector2(300, 118), Vector2(301.2, 117)]:
		add_child(Crow.make(OrcLand.spot(p), _rng.randf() * TAU))
	await _reeds(background)


## A spot on the border, and which way is out.
func _along_edge(s: float) -> Array:
	var b := OrcLand.BOUNDS
	if s < b.size.x:
		return [Vector2(s, 0), Vector2.UP]
	s -= b.size.x
	if s < b.size.y:
		return [Vector2(b.end.x, s), Vector2.RIGHT]
	s -= b.size.y
	if s < b.size.x:
		return [Vector2(b.end.x - s, b.end.y), Vector2.DOWN]
	return [Vector2(0, b.end.y - (s - b.size.x)), Vector2.LEFT]


## Reeds in strips on the low ground and round the water, dark tufts elsewhere, real grass at the Party Orcs.
func _reeds(background: bool) -> void:
	var reeds: Array = []
	var tufts: Array = []
	var grass: Array = []
	for i in 15000:
		if i % 900 == 0:
			await _breathe(background)
		var p := Vector2(_rng.randf_range(2, 458), _rng.randf_range(2, 378))
		if i < 1500 and not OrcLand.pools.is_empty():  # round the water
			var c: Array = OrcLand.pools[i % OrcLand.pools.size()]
			p = c[0] + Vector2.from_angle(_rng.randf() * TAU) * float(c[1]) * _rng.randf_range(0.85, 1.5)
		elif i < 2700:
			p = OrcLand.PARTY + Vector2.from_angle(_rng.randf() * TAU) * 38.0 * sqrt(_rng.randf())
		if OrcLand.track_distance(p) < 0.5 or OrcLand.ditch_distance(p) < 8.0 or OrcLand.trench_distance(p) < 2.6:
			continue
		var green := OrcLand.greenness(p)
		if green > 0.45:
			if p.distance_to(OrcLand.PARTY) > 7.0:
				grass.append(_at(p, _rng.randf_range(0.35, 0.7), 0.04))
			continue
		if (p.distance_to(OrcLand.FORT) < 74.0 and _rng.randf() < 0.75) or green < -0.3 or p.distance_to(OrcLand.MUD_RING) < 16.0 or p.distance_to(OrcLand.SKULLS) < 14.0:
			continue
		var strip := OrcLand.noise.get_noise_2d(p.x * 1.1 + 333.0, p.y * 2.6)
		if i < 1500 or (strip > 0.16 and strip < 0.46 and OrcLand.height(p) < 5.0):
			reeds.append(_at(p, _rng.randf_range(0.7, 1.35), 0.06))
		elif _rng.randf() < 0.3:
			tufts.append(_at(p, _rng.randf_range(0.4, 0.95), 0.05))
	look.scatter(WorldLook.tuft_mesh(), reeds, WorldLook.leaf_material(Color(0.62, 0.62, 0.5), 0.0, "reeds"), 85.0, false, 30.0)
	look.scatter(WorldLook.tuft_mesh(), tufts, WorldLook.leaf_material(Color(0.4, 0.4, 0.34), 0.0, "reeds"), 60.0, false, 30.0)
	look.scatter(WorldLook.tuft_mesh(), grass, WorldLook.leaf_material(Color(0.85, 0.95, 0.5), 0.0, "tuft"), 60.0, false, 30.0)


func _markers() -> void:
	for m: Array in [["No man's land", Vector2(366, 96)], ["Catapult hill", Vector2(240, 43)], ["Orc drawbridge", Vector2(316, 138)], ["Orc Fort", Vector2(268, 168)], ["The Big Orc", Vector2(228, 192)], ["Burnt village", Vector2(134, 80)],
			["Black altar", Vector2(52, 62)], ["War beasts", Vector2(68, 172)], ["Prison cages", Vector2(310, 290)], ["Mud wrestling", Vector2(196, 333)], ["Skull Hill", Vector2(96, 284)], ["Party Orcs", Vector2(370, 300)]]:
		var mark := Marker3D.new()
		mark.name = (m[0] as String).replace(" ", "").replace("'", "")
		mark.set_meta("label", m[0])
		mark.position = OrcLand.spot(m[1], 0.4)
		mark.add_to_group("places")
		add_child(mark)


# --- Who lives here ---------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_beat += delta
	var party: Array = people.get("party", [])
	for i in party.size():
		var n: Variant = party[i]
		if is_instance_valid(n) and n.state == NPC.State.IDLE and not n.model.is_ragdoll():
			n.model.position.y = 0.12 * absf(sin(_beat * PI * 0.9 + i * 0.3))
			n.model.rotation.y = 0.8 * sin(_beat * PI * 0.45 + i)


func _physics_process(delta: float) -> void:
	if not ready_to_use:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	if not _waiting.is_empty():
		_appear(_waiting.pop_front())
	_catapults(player, delta)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.8
	var at := OrcLand.to_map(player.global_position)
	for g: Array in GROUPS:
		var id: String = g[0]
		var away := at.distance_to(g[1])
		var allowed: bool = Wildlife.enabled or id == "party"
		if people.has(id):
			people[id] = (people[id] as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n))
			if away > GONE or not allowed:
				for n: NPC in people[id]:
					n.queue_free()
				people.erase(id)
				_waiting = _waiting.filter(func(w: Array) -> bool: return w[0] != id)
			else:
				_wander(g)
		elif away < NEAR and allowed:
			people[id] = []
			var who: Dictionary = g[3]
			for kind: String in who:
				for i: int in who[kind]:
					_waiting.append([id, kind, i])


static func group(id: String) -> Array:
	for g: Array in GROUPS:
		if g[0] == id:
			return g
	return []


## Everyone in a group came and was killed.
func beaten(id: String) -> bool:
	return people.has(id) and _waiting.all(func(w: Array) -> bool: return w[0] != id) \
		and (people[id] as Array).all(func(n: Variant) -> bool: return not is_instance_valid(n) or (n as NPC).state == NPC.State.DEAD)


func _appear(w: Array) -> void:
	var g := group(w[0])
	var kind: String = w[1]
	var i: int = w[2]
	var n: NPC
	match kind:
		"goblin":
			n = People.goblin()
			n.feud = "goblins"
		"beast":
			n = OrcPeople.beast()
		"chief":
			n = OrcPeople.chief()
		"party":
			n = OrcPeople.party(i, PARTY_COLORS[i], PARTY_LINES[i])
		_:
			n = People.orc()
			n.feud = "orcs"
	if kind != "party":
		n.sight = 22.0 if String(w[0]).begins_with("front") else 17.0
	n.slow_eyes = true
	n.crowd = 3  # it's a war zone
	n.add_to_group("orc_camp")
	add_child(n)
	var p: Vector2 = g[1] if kind == "chief" else _free_spot(g, i)
	var face := OrcLand.PARTY - p if kind == "party" else (Vector2(104, 276) - p if kind == "chief" else Vector2.from_angle(randf() * TAU))
	n.place_at(OrcLand.spot(p, 0.15), atan2(-face.x, -face.y))
	if kind in ["orc", "chief", "party"]:
		OrcPeople.dress(n, i, kind)
	(people[w[0]] as Array).append(n)


## Somewhere round the middle of a group with nothing in the way.
func _free_spot(g: Array, i: int) -> Vector2:
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	var p: Vector2 = g[1]
	for attempt in 14:
		var out := float(g[2]) * (0.45 + 0.55 * fposmod(i * 0.37 + attempt * 0.23, 1.0))
		p = g[1] + Vector2.from_angle(i * 2.4 + attempt * 0.9 + randf() * 0.4) * out
		q.transform = Transform3D(Basis.IDENTITY, OrcLand.spot(p, 1.25))
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			break
	return p


func _wander(g: Array) -> void:
	if g[0] == "party" or g[0] == "chief":
		return
	# In no man's land now and then somebody runs at the other side.
	var front := String(g[0]).begins_with("front")
	for n: NPC in people[g[0]]:
		if n.state != NPC.State.IDLE:
			continue
		if front and randf() < 0.04:
			n.stroll_to(OrcLand.spot(OrcLand.BATTLE + Vector2.from_angle(randf() * TAU) * 5.0, 0.1))
			continue
		if OrcLand.to_map(n.global_position).distance_to(g[1]) > float(g[2]) + 10.0 or randf() < 0.05:
			n.stroll_to(OrcLand.spot(g[1] + Vector2.from_angle(randf() * TAU) * float(g[2]) * randf(), 0.1))


## While there's an orc left on the hill, the catapults throw rocks at you on the roads in no man's land.
func _catapults(player: Node3D, delta: float) -> void:
	var p := OrcLand.to_map(player.global_position)
	if not Wildlife.enabled or catapults.is_empty() or beaten("catapults") or p.x < 262.0 or p.x > 440.0 or p.y > 190.0 or OrcLand.track_distance(p) > 7.0:
		_throw_in = maxf(_throw_in, 3.0)
		return
	_throw_in -= delta
	if _throw_in <= 0.0:
		_throw_in = randf_range(THROW_EVERY.x, THROW_EVERY.y)
		var aim := p + Vector2.from_angle(randf() * TAU) * randf_range(0.5, 7.0)
		(catapults.pick_random() as OrcCatapult).throw_at(OrcLand.spot(aim))
