class_name GoblinForest
extends GreyBoxLevel
## The Goblin Forest (GDD §33), west of Smalltowne's closed-off road: the goblins' town with the Junk
## Tower, the river with its three crossings, and the places along the two loops. RegionStreamer loads it
## when you're near. GoblinLand knows the shape of the land, GoblinPlaces builds the places.

## Where you come in from Smalltowne (map), and which way you look then.
const ENTRY := Vector2(428.0, 56.5)
const ENTRY_YAW := 1.3

## [id, middle, radius, how many, always there?]
const GROUPS := [
	["knights", Vector2(380, 55), 6.0, 3, true],
	["bridge", Vector2(302, 128), 4.0, 2, false],
	["mushrooms", Vector2(234, 46), 9.0, 4, false],
	["pens", Vector2(371, 172), 8.0, 5, false],
	["boars_west", Vector2(355, 182), 3.5, 2, false],
	["boars_east", Vector2(387, 171), 3.0, 2, false],
	["woodcutters", Vector2(218, 276), 11.0, 5, false],
	["town_gate", Vector2(236, 172), 8.0, 5, false],
	["town_market", Vector2(216, 190), 9.0, 5, false],
	["town_pit", Vector2(182, 190), 10.0, 5, false],
	["town_north", Vector2(204, 154), 8.0, 4, false],
	["war", Vector2(72, 270), 14.0, 10, false],
]

## DRAFT lines: rewrite freely. (The camp's own story comes later, GDD §10.)
const KNIGHT_LINES := [
	["We came to clear out the goblins. There are more goblins than expected.", "We expected one."],
	["You can rest here. The bed's free. The snoring isn't optional."],
	["Follow the road and you're in the middle of their town.", "Don't follow the road."],
]

var ready_to_use := false
var look: GoblinLook
var forest: ForestLook
var crowd: Crowd
var _rng := RandomNumberGenerator.new()


static func entry() -> Vector3:
	return GoblinLand.level(ENTRY, 1.0)


func _breathe(background: bool) -> void:
	if background and is_inside_tree():
		await get_tree().process_frame


# --- Building -------------------------------------------------------------------------------------------

func build(background: bool) -> void:
	_rng.seed = 3313
	look = GoblinLook.new()
	look.name = "Look"
	add_child(look)
	forest = ForestLook.new()
	forest.name = "Forest"
	add_child(forest)
	forest.set_process(false)  # the road's forest sets the mood
	if background and not GoblinLand.ready:
		var job := WorkerThreadPool.add_task(GoblinLand.prepare)
		while not WorkerThreadPool.is_task_completed(job) and is_inside_tree():
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(job)
		if not is_inside_tree():
			return  # you left meanwhile
	GoblinLand.prepare()
	await _land(background)
	_edges()
	_river()
	await _breathe(background)
	await _plants(background)
	for what: Callable in GoblinPlaces.all(self):
		what.call()
		await _breathe(background)
	_signs()
	_markers()
	_people()
	ready_to_use = true


## The land, in pieces so what's behind you isn't drawn.
func _land(background: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/goblin_land.gdshader")
	for t: Array in [["moss_tex", "moss"], ["grass_tex", "grass"], ["path_tex", "forest_path"], ["rock_tex", "boulder"], ["ash_tex", "ash"], ["mud_tex", "mud"]]:
		mat.set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	var nx := GoblinLand.NX
	var ny := GoblinLand.NY
	var im := Image.create(nx, ny, false, Image.FORMAT_RGBAH)
	for j in ny:
		for i in nx:
			var k := j * nx + i
			im.set_pixel(i, j, Color(GoblinLand.track[k], GoblinLand.river[k], GoblinLand.mud[k], GoblinLand.dry[k]))
		if j % 40 == 39:
			await _breathe(background)
	mat.set_shader_parameter("field", ImageTexture.create_from_image(im))
	var corner := GoblinLand.level(GoblinLand.GRID.position)
	mat.set_shader_parameter("field_at", Vector2(corner.x, corner.z))
	mat.set_shader_parameter("field_size", GoblinLand.GRID.size)
	mat.set_shader_parameter("field_cells", Vector2(nx, ny))
	var body := StaticBody3D.new()
	body.name = "LandCollision"
	add_child(body)
	const SIZE := 42
	for cj in ceili((ny - 1) / float(SIZE)):
		for ci in ceili((nx - 1) / float(SIZE)):
			var i0 := ci * SIZE
			var j0 := cj * SIZE
			var i1 := mini(i0 + SIZE, nx - 1)
			var j1 := mini(j0 + SIZE, ny - 1)
			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var index := PackedInt32Array()
			var wide := i1 - i0 + 1
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var k := j * nx + i
					var g := GoblinLand.ground
					verts.append(Vector3(corner.x + i * GoblinLand.STEP, corner.y + g[k], corner.z + j * GoblinLand.STEP))
					normals.append(Vector3(g[k - 1 if i > 0 else k] - g[k + 1 if i < nx - 1 else k], GoblinLand.STEP * 2.0, g[k - nx if j > 0 else k] - g[k + nx if j < ny - 1 else k]).normalized())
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


## Invisible walls all round, open where the road comes in from Smalltowne and goes out to the orcs and the swamps.
func _edges() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	var b := GoblinLand.BOUNDS
	var gap := GoblinLand.GAP
	var east := GoblinLand.TOWN_GATE.y
	var west := GoblinLand.ORC_GATE.y
	for w: Array in [[Vector2(0, 0), Vector2(b.end.x, 0)], [Vector2(0, b.end.y), Vector2(260.0 - gap, b.end.y)], [Vector2(260.0 + gap, b.end.y), Vector2(b.end.x, b.end.y)],
			[Vector2(b.end.x, 0), Vector2(b.end.x, east - gap)], [Vector2(b.end.x, east + gap), Vector2(b.end.x, b.end.y)],
			[Vector2(0, 0), Vector2(0, west - gap)]]:
		var size: Vector2 = (w[1] as Vector2) - w[0]
		var shape := BoxShape3D.new()
		shape.size = Vector3(size.x + 1.0, 70.0, size.y + (1.0 if size.x > 0.0 else 0.0))
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = GoblinLand.level(((w[0] as Vector2) + w[1]) * 0.5, 25.0)
		body.add_child(col)
	add_child(body)


func _river() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line: Array = GoblinLand.RIVER
	var up := GoblinLand.WATER
	var sides: Array = []
	for i in line.size():
		var along: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		sides.append(along.orthogonal() * 7.6)
	for i in line.size() - 1:
		for s: float in [-1.0, 1.0]:
			var a := GoblinLand.level(line[i], up)
			var b := GoblinLand.level(line[i + 1], up)
			var c := GoblinLand.level(line[i + 1] + sides[i + 1] * s, up)
			var d := GoblinLand.level(line[i] + sides[i] * s, up)
			for v: Array in [[a, 0], [b, 0], [c, 1], [a, 0], [c, 1], [d, 1]]:
				st.set_uv(Vector2(0, v[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
		var wet := Water.new()
		wet.name = "RiverWater"
		var shape := BoxShape3D.new()
		var way: Vector2 = line[i + 1] - line[i]
		shape.size = Vector3(11.0, 1.6, way.length() + 2.0)
		var col := CollisionShape3D.new()
		col.shape = shape
		wet.add_child(col)
		wet.position = GoblinLand.level((line[i] + line[i + 1]) * 0.5, up - 1.05)
		wet.rotation.y = atan2(way.x, way.y)
		add_child(wet)
	var mat := ShaderMaterial.new()
	mat.shader = ForestLook.POND
	mat.set_shader_parameter("pond_tex", load(WorldLook.TEX % "pond"))
	var mi := WorldLook.mesh(self, st.commit(), Vector3.ZERO, mat)
	mi.name = "River"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Trees and plants ------------------------------------------------------------------------------------

func _at(p: Vector2, size: float, sink: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), GoblinLand.spot(p, -sink))


func _plants(background: bool) -> void:
	var trees: Array = []
	var r := GoblinLand.GRID
	const PACE := 8.3
	var x := r.position.x + 4.0
	while x < r.end.x - 4.0:
		var y := r.position.y + 4.0
		while y < r.end.y - 4.0:
			var p := Vector2(x, y) + Vector2(_rng.randf(), _rng.randf()) * PACE * 0.8
			y += PACE
			var inside := GoblinLand.BOUNDS.grow(-14.0).has_point(p)
			if (inside and _rng.randf() < 0.1) or GoblinLand._elsewhere(p) or GoblinLand._elsewhere(p + Vector2(2, 0)):
				continue
			if not GoblinLand.is_free(p, 3.8) and (GoblinLand.BOUNDS.has_point(p) or GoblinLand.track_distance(p) < 4.5):
				continue
			var dry := GoblinLand._at(GoblinLand.dry, p)
			if _rng.randf() < dry * 0.75 and inside:
				continue  # (dead trees stand there)
			trees.append(_at(p, _rng.randf_range(0.8, 1.45), 0.2 if inside else 1.4))
		x += PACE
		await _breathe(background)
	for i in range(0, trees.size(), 250):
		forest.plant(trees.slice(i, i + 250))
		await _breathe(background)
	# Towards the orcs the trees are dead, with their sharp rocks among them.
	var dead: Array = [[], []]
	var spires: Array = [[], [], [], []]
	for i in 420:
		var p := Vector2(_rng.randf_range(6, 130), _rng.randf_range(215, 334))
		var dry := GoblinLand._at(GoblinLand.dry, p)
		if _rng.randf() > dry or not GoblinLand.is_free(p, 3.0):
			continue
		if trees.any(func(t: Transform3D) -> bool: return t.origin.distance_to(GoblinLand.spot(p)) < 4.5) or (dead[0] + dead[1]).any(func(t: Transform3D) -> bool: return t.origin.distance_to(GoblinLand.spot(p)) < 8.0):
			continue
		if i % 4 == 0 and dry > 0.6:
			spires[i / 4 % 4].append(_at(p, _rng.randf_range(0.5, 0.9), 0.4))
		else:
			dead[i % 2].append(_at(p, _rng.randf_range(0.8, 1.3)))
	for v in 2:
		look.scatter(OrcLook.dead_trees()[2 + v], dead[v], OrcLook.wood_material(), 200.0)
		look.round_bodies(dead[v], 0.4, 5.0)
	for v in 4:
		look.scatter(OrcLook.spires()[v], spires[v], OrcLook.rock_material(), 220.0)
		look.rock_bodies(OrcLook.spires()[v], spires[v])
	await _breathe(background)
	# Ferns, bushes and grass: everywhere a bit, and thick along the paths and the river.
	var ferns: Array = []
	var bushes: Array = []
	var grass: Array = []
	for i in 8200:
		if i % 300 == 0:
			await _breathe(background)
		var p := Vector2(_rng.randf_range(3, 437), _rng.randf_range(3, 337))
		if i % 2 == 0:
			var line: Array = GoblinLand.RIVER if i % 10 == 0 else GoblinLand.TRACKS[_rng.randi() % GoblinLand.TRACKS.size()][0]
			var n := _rng.randi() % (line.size() - 1)
			var along: Vector2 = line[n + 1] - line[n]
			var half := 7.0 if i % 10 == 0 else 2.0
			p = line[n] + along * _rng.randf() + along.orthogonal().normalized() * (1.0 if _rng.randf() < 0.5 else -1.0) * (half + 8.0 * pow(_rng.randf(), 1.6))
		if not GoblinLand.BOUNDS.grow(-1.0).has_point(p) or GoblinLand.track_distance(p) < 0.5 or GoblinLand.river_distance(p) < 6.6:
			continue
		var tread := GoblinLand._at(GoblinLand.mud, p) + GoblinLand._at(GoblinLand.dry, p) * 0.7
		if _rng.randf() < tread * 1.5 or p.distance_to(GoblinLand.TOWN) < GoblinLand.TOWN_R + 1.5:
			continue
		var open := GoblinLand.CLEAR.any(func(c: Array) -> bool: return p.distance_to(c[0]) < float(c[1]) - 2.0)
		var roll := _rng.randf() + GoblinLand.noise.get_noise_2d(p.x * 2.5 + 400.0, p.y * 2.5)
		if roll > 0.62 and not open:
			ferns.append(_at(p, _rng.randf_range(0.6, lerpf(0.85, 1.5, smoothstep(1.5, 8.0, GoblinLand.track_distance(p)))), 0.05))
		elif roll < 0.1 and GoblinLand.track_distance(p) > 3.0 and not open:
			bushes.append(_at(p, _rng.randf_range(0.8, 1.7), 0.05))
		else:
			grass.append(_at(p, _rng.randf_range(0.35, 0.8), 0.05))
	forest.undergrowth(ferns, bushes, grass)
	await _breathe(background)
	# Rocks in the woods and along the water, old stumps, and light through the leaves.
	for i in 60:
		var p := Vector2(_rng.randf_range(10, 430), _rng.randf_range(10, 330))
		if GoblinLand.is_free(p, 3.5):
			forest.boulder(GoblinLand.spot(p, 0.2), Vector3(_rng.randf_range(1.4, 3.8), _rng.randf_range(1.0, 2.8), _rng.randf_range(1.4, 3.8)), _rng.randf() * TAU, i)
	for i in 34:
		var n := _rng.randi_range(0, GoblinLand.RIVER.size() - 3)
		var way: Vector2 = GoblinLand.RIVER[n + 1] - GoblinLand.RIVER[n]
		var p: Vector2 = GoblinLand.RIVER[n] + way * _rng.randf() + way.orthogonal().normalized() * (1.0 if i % 2 else -1.0) * _rng.randf_range(5.6, 7.4)
		if GoblinLand.track_distance(p) > 5.0 and p.distance_to(GoblinLand.BRIDGE) > 13.0 and p.distance_to(GoblinLand.TOWN) > GoblinLand.TOWN_R + 4.0:
			forest.boulder(GoblinLand.spot(p, 0.1), Vector3(_rng.randf_range(0.9, 2.2), _rng.randf_range(0.8, 1.6), _rng.randf_range(0.9, 2.2)), _rng.randf() * TAU, i)
	for s: Array in [[Vector2(300, 60), 1.1], [Vector2(352, 136), 1.0], [Vector2(58, 146), 1.2], [Vector2(150, 285), 1.0], [Vector2(112, 99), 0.9], [Vector2(405, 76), 1.1]]:
		forest.stump(GoblinLand.spot(s[0]), s[1], _rng.randf() * TAU)
	for p: Vector2 in [Vector2(404, 63), Vector2(350, 94), Vector2(304, 62), Vector2(262, 46), Vector2(120, 105), Vector2(56, 160), Vector2(366, 150), Vector2(346, 230), Vector2(190, 277), Vector2(88, 60)]:
		forest.shaft(GoblinLand.spot(p), _rng.randf_range(1.3, 2.0))


# --- Signs, places and people --------------------------------------------------------------------------------

func _signs() -> void:
	for s: Array in [[Vector2(345.5, 91.5), [["Smalltowne", Vector2(380, 82)], ["Goblin Town", Vector2(310, 122)], ["Boar pens", Vector2(360, 130)]]],
			[Vector2(255, 257), [["Goblin Town", Vector2(218, 274)], ["Boar pens", Vector2(289, 250)], ["Mud Swamps", Vector2(262, 296)]]],
			[Vector2(88, 252.5), [["Goblin Town", Vector2(125, 222)], ["Orc Camps", Vector2(48, 296)], ["Watchtower", Vector2(64, 216)]]]]:
		var at := GoblinLand.spot(s[0])
		var arrows: Array = []
		for a: Array in s[1]:
			arrows.append([a[0], ((a[1] as Vector2) - s[0]).normalized()])
		var post := SignPost.make(arrows)
		add_child(post)
		post.position = at
		post.name = "ForestSign"


func _markers() -> void:
	for m: Array in [["Knights' camp", Vector2(378, 66)], ["Robbed wagon", Vector2(340, 108)], ["Toll bridge", Vector2(308, 124)], ["Goblin Town", Vector2(262, 158)], ["Junk Tower", Vector2(224, 178)],
			["Glowing mushrooms", Vector2(250, 44)], ["Fallen giant", Vector2(192, 55)], ["Old watchtower", Vector2(96, 110)], ["Waterfall cave", Vector2(98, 34)], ["Boar pens", Vector2(370, 158)],
			["Stepping stones", Vector2(304, 248)], ["Woodcutters", Vector2(236, 268)], ["War camp", Vector2(106, 241)], ["The dump", Vector2(387, 258)], ["Way to the orcs", Vector2(26, 315)]]:
		var mark := Marker3D.new()
		mark.name = (m[0] as String).replace(" ", "").replace("'", "")
		mark.set_meta("label", m[0])
		mark.position = GoblinLand.spot(m[1], 0.4)
		mark.add_to_group("places")
		add_child(mark)


func _people() -> void:
	crowd = Crowd.new()
	crowd.name = "Crowd"
	crowd.groups = GROUPS
	crowd.spot = GoblinLand.spot
	crowd.to_map = GoblinLand.to_map
	crowd.make = func(id: String, i: int) -> NPC:
		if id == "knights":
			return _knight(i)
		if id.begins_with("boars"):
			return People.animal("boar")
		var n := People.goblin()
		n.feud = "goblins"
		n.sight = 16.0
		n.add_to_group("goblin_forest")
		n.body_color = [Color(0.45, 0.35, 0.2), Color(0.36, 0.22, 0.3), Color(0.3, 0.36, 0.22), Color(0.5, 0.28, 0.16)][i % 4]
		if id == "war":  # these fight orcs for a living
			n.display_name = "Goblin Warrior"
			n.max_health = 55.0
			n.attack_damage = 8.0
			n.size = 0.8
		return n
	crowd.dress = func(n: NPC, id: String, i: int) -> void:
		if id == "war":
			OrcPeople.dress(n, i, "orc")
	add_child(crowd)


func _knight(i: int) -> NPC:
	var n := NPC.new()
	n.npc_id = "camp_knight_%d" % i
	n.display_name = "Knight"
	n.team = "town"
	n.can_die = false
	n.keep_alive = true
	n.resolve = NPC.Resolve.ASSERTIVE
	n.body_color = Color(0.5, 0.52, 0.57)
	n.legs_color = Color(0.32, 0.33, 0.38)
	n.feet_color = Color(0.4, 0.41, 0.45)
	n.look = Looks.from_choice({"body": 1 if i == 1 else 0, "hair": i + 1, "hair_color": i, "beard": 1 if i == 0 else 0, "beard_color": i, "face": i})
	n.one_liners.assign(KNIGHT_LINES[i])
	return n
