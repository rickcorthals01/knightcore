class_name HubZone
extends GreyBoxLevel
## What both quest hubs share (GDD §36): the land, plants, signs, board and animals. The node stands in
## the land's frame, so children are placed with map points: land.local(Vector2(x, y)).
## HuntersLodge fills in the rest.

## How long a beaten group stays away, and how far you must be from its spot before it's back.
const BACK_AFTER := 120.0
const BACK_WHEN_AWAY := 45.0

var hub := ""
var land: HubLand
var ready_to_use := false
var forest: ForestLook
var look: GoblinLook
var crowd: Crowd
var groups: Array = []
## Metres between trees.
var pace := 8.3
var _rng := RandomNumberGenerator.new()
var _deer_timer := 0.0


func _breathe(background: bool) -> void:
	if background and is_inside_tree():
		await get_tree().process_frame


func _material(color: Color, grid: bool = true) -> StandardMaterial3D:
	return TownLook.clothes(color) if grid else super(color, grid)


func build(background: bool) -> void:
	global_transform = land.frame
	_rng.seed = land.seed_
	look = GoblinLook.new()
	look.name = "Look"
	add_child(look)
	forest = ForestLook.new()
	forest.name = "Forest"
	add_child(forest)
	forest.set_process(false)  # the road's forest sets the mood
	RoadRegion.height(RoadPath.s_at(land.frame.origin), RoadPath.HALF_WIDTH)  # (so the other thread finds it ready)
	if background and not land.ready:
		var job := WorkerThreadPool.add_task(land.prepare)
		while not WorkerThreadPool.is_task_completed(job) and is_inside_tree():
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(job)
		if not is_inside_tree():
			return  # you left meanwhile
	land.prepare()
	await _land(background)
	if not land.on_road:
		_skirt()
	_edges()
	_streams()
	await _breathe(background)
	await _plants(background)
	for what: Callable in _all_places():
		what.call()
		await _breathe(background)
	_people()
	ready_to_use = true


## What stands here, in pieces (each hub its own).
func _all_places() -> Array:
	return []


## Where its roads go through its edges: [point on the edge, half the gap].
func _gaps() -> Array:
	return []


func _land(background: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/hub_land.gdshader")
	for t: Array in [["moss_tex", "moss"], ["grass_tex", "grass"], ["path_tex", "forest_path"], ["rock_tex", "boulder"], ["mud_tex", "mud"]]:
		mat.set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	var im := Image.create(HubLand.NX, HubLand.NY, false, Image.FORMAT_RGBAH)
	for j in HubLand.NY:
		for i in HubLand.NX:
			var k := j * HubLand.NX + i
			im.set_pixel(i, j, Color(land.track[k], land.stream[k], land.mud[k], land.meadow[k]))
		if j % 40 == 39:
			await _breathe(background)
	mat.set_shader_parameter("field", ImageTexture.create_from_image(im))
	mat.set_shader_parameter("field_at", HubLand.GRID.position)
	mat.set_shader_parameter("field_size", HubLand.GRID.size)
	mat.set_shader_parameter("field_cells", Vector2(HubLand.NX, HubLand.NY))
	await LandMesh.build(self, Vector3(HubLand.GRID.position.x, 0, HubLand.GRID.position.y), HubLand.STEP, HubLand.NX, HubLand.NY, land.ground, mat, _breathe.bind(background))


## Invisible walls on the north, east and south (the road's own wall is on the west), open at the gaps.
func _edges() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	var b := HubLand.BOUNDS
	var lines := [[Vector2(-20, 0), Vector2(b.end.x, 0)], [Vector2(-20, b.end.y), b.end], [Vector2(b.end.x, 0), b.end]]
	if not land.on_road:
		lines.append([b.position, Vector2(0, b.end.y)])
	for w: Array in lines:
		var from: Vector2 = w[0]
		var to: Vector2 = w[1]
		var way := (to - from).normalized()
		var cuts: Array = []
		for g: Array in _gaps():
			if Geometry2D.get_closest_point_to_segment(g[0], from, to).distance_to(g[0]) < 1.0:
				var mid: float = ((g[0] as Vector2) - from).dot(way)
				cuts.append([mid - float(g[1]), mid + float(g[1])])
		cuts.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		cuts.append([from.distance_to(to), INF])
		var start := 0.0
		for c: Array in cuts:
			var long: float = float(c[0]) - start
			var mid: Vector2 = from + way * (start + long * 0.5)
			var shape := BoxShape3D.new()
			shape.size = Vector3(absf(way.x) * long + 1.0, 70.0, absf(way.y) * long + 1.0)
			var col := CollisionShape3D.new()
			col.shape = shape
			col.position = Vector3(mid.x, 25.0, mid.y)
			body.add_child(col)
			start = c[1]
	add_child(body)


## From the land's outer edge down to the plain, so there's nothing to look under.
func _skirt() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := HubLand.GRID
	var low := RoadRegion.FLOOR_Y - land.frame.origin.y - 0.3
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var out := (a - b).orthogonal().normalized()
		var n := int(a.distance_to(b) / 10.0)
		var ring: Array = []
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var top := land.local(p)
			var fall := maxf(top.y - low, 0.1)
			var away := p + out * fall + (b - a).normalized() * fall * (float(i) / n * 2.0 - 1.0 if i in [0, n] else 0.0)
			ring.append([top, Vector3(away.x, low, away.y)])
		for i in n:
			if side == 3 and _gaps().any(func(g: Array) -> bool: return g[0].x < 1.0 and absf(a.lerp(b, (i + 0.5) / n).y - g[0].y) < 42.0):
				continue  # (a road's own land lies against it here)
			for v: Vector3 in [ring[i][0], ring[i + 1][0], ring[i][1], ring[i + 1][0], ring[i + 1][1], ring[i][1]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := WorldLook.mesh(self, st.commit(), Vector3.ZERO, _skirt_material())
	mi.name = "Skirt"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _skirt_material() -> Material:
	var m := (WorldLook.material("boulder", 6.0, Color(0.9, 1.0, 0.85), true) as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## How high a stream's water is here.
func _water_y(_p: Vector2) -> float:
	return land.water


func _stream_material() -> Material:
	var mat := ShaderMaterial.new()
	mat.shader = ForestLook.POND
	mat.set_shader_parameter("pond_tex", load(WorldLook.TEX % "pond"))
	return mat


func _streams() -> void:
	for s: Array in land.streams:
		var line: Array = s[0]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sides: Array = []
		for i in line.size():
			var along: Vector2 = ((line[mini(i + 1, line.size() - 1)] as Vector2) - line[maxi(i - 1, 0)]).normalized()
			sides.append(along.orthogonal() * 4.2)
		for i in line.size() - 1:
			for side: float in [-1.0, 1.0]:
				var p: Array = [line[i], line[i + 1], line[i + 1] + sides[i + 1] * side, line[i] + sides[i] * side]
				for v: Array in [[0, 0], [1, 0], [2, 1], [0, 0], [2, 1], [3, 1]]:
					st.set_uv(Vector2(0, v[1]))
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(p[v[0]].x, _water_y(line[i + (1 if v[0] in [1, 2] else 0)]), p[v[0]].y))
			var wet := Water.new()
			wet.name = "StreamWater"
			var shape := BoxShape3D.new()
			var way: Vector2 = line[i + 1] - line[i]
			shape.size = Vector3(4.6, 1.0, way.length() + 1.0)
			var col := CollisionShape3D.new()
			col.shape = shape
			wet.add_child(col)
			var mid: Vector2 = (line[i] + line[i + 1]) * 0.5
			wet.position = Vector3(mid.x, land.water - 0.6, mid.y)
			wet.rotation.y = atan2(way.x, way.y)
			add_child(wet)
		var mi := WorldLook.mesh(self, st.commit(), Vector3.ZERO, _stream_material())
		mi.name = "Stream"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Plants -------------------------------------------------------------------------------------------

func _at(p: Vector2, size: float, sink: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), land.local(p, -sink))


func _plants(background: bool) -> void:
	var trees: Array = []
	var r := HubLand.GRID
	var room := pace
	var x := r.position.x + 4.0
	while x < r.end.x - 4.0:
		var y := r.position.y + 4.0
		while y < r.end.y - 4.0:
			var p := Vector2(x, y) + Vector2(_rng.randf(), _rng.randf()) * room * 0.8
			y += room
			var inside := HubLand.BOUNDS.grow(-14.0).has_point(p)
			if (inside and _rng.randf() < 0.12) or land.on_strip(p, 2.5) or land.is_blocked(p, 5.0):
				continue
			if not land.is_free(p, 3.8) and (HubLand.BOUNDS.has_point(p) or land.value(land.track, p) < 4.5):
				continue
			trees.append(_at(p, _rng.randf_range(0.8, 1.45), 0.2 if inside else 1.4))
		x += room
		await _breathe(background)
	for i in range(0, trees.size(), 250):
		_plant_trees(trees.slice(i, i + 250))
		await _breathe(background)
	# Ferns, bushes and grass: everywhere a bit, and thick along the road and the streams.
	var ferns: Array = []
	var bushes: Array = []
	var grass: Array = []
	var lines: Array = []
	for t: Array in land.streams + land.tracks:
		lines.append(t[0])
	for i in 7000:
		if i % 300 == 0:
			await _breathe(background)
		var p := Vector2(_rng.randf_range(2, 378), _rng.randf_range(2, 298))
		if i % 3 == 0:
			var line: Array = lines[_rng.randi() % lines.size()]
			var n := _rng.randi() % (line.size() - 1)
			var along: Vector2 = line[n + 1] - line[n]
			p = line[n] + along * _rng.randf() + along.orthogonal().normalized() * (1.0 if _rng.randf() < 0.5 else -1.0) * (3.6 + 8.0 * pow(_rng.randf(), 1.6))
		if not HubLand.BOUNDS.grow(-1.0).has_point(p) or land.value(land.track, p) < 0.5 or land.value(land.stream, p) < 3.4 or land.on_strip(p, 1.0) or land.is_blocked(p, 0.5) or _rng.randf() < land.value(land.mud, p) * 1.6:
			continue
		var open := land.clears.any(func(c: Array) -> bool: return p.distance_to(c[0]) < float(c[1]) - 2.0)
		var roll := _rng.randf() + land.noise.get_noise_2d(p.x * 2.5 + 400.0, p.y * 2.5)
		if roll > 0.62 and not open:
			ferns.append(_at(p, _rng.randf_range(0.6, lerpf(0.85, 1.5, smoothstep(1.5, 8.0, land.value(land.track, p)))), 0.05))
		elif roll < 0.1 and land.value(land.track, p) > 3.0 and not open:
			bushes.append(_at(p, _rng.randf_range(0.8, 1.7), 0.05))
		else:
			grass.append(_at(p, _rng.randf_range(0.35, 0.8), 0.05))
	forest.undergrowth(ferns, bushes, grass)
	await _breathe(background)
	for i in 55:
		var p := Vector2(_rng.randf_range(24, 370), _rng.randf_range(10, 290))
		if land.is_free(p, 3.5):
			forest.boulder(land.local(p, 0.2), Vector3(_rng.randf_range(1.4, 3.8), _rng.randf_range(1.0, 2.8), _rng.randf_range(1.4, 3.8)), _rng.randf() * TAU, i)
	for s: Array in land.streams:  # stones along the water
		var line: Array = s[0]
		for i in 26:
			var n := _rng.randi() % (line.size() - 1)
			var way: Vector2 = line[n + 1] - line[n]
			var p: Vector2 = line[n] + way * _rng.randf() + way.orthogonal().normalized() * (1.0 if i % 2 else -1.0) * _rng.randf_range(2.8, 4.2)
			if land.value(land.track, p) > 3.0:
				forest.boulder(land.local(p, 0.05), Vector3(_rng.randf_range(0.6, 1.5), _rng.randf_range(0.5, 1.1), _rng.randf_range(0.6, 1.5)), _rng.randf() * TAU, i)


func _plant_trees(trees: Array) -> void:
	forest.plant(trees)


# --- Signs, board, markers ------------------------------------------------------------------------------

## A signpost: [[text, map point it points to], ...].
func _post(p: Vector2, where: Array) -> void:
	var arrows: Array = []
	for a: Array in where:
		arrows.append([a[0], ((a[1] as Vector2) - p).normalized()])
	var post := SignPost.make(arrows)
	post.name = "HubSign"
	add_child(post)
	post.position = land.local(p)


## The quest board; it looks to `to`.
func _board(p: Vector2, to: Vector2) -> void:
	var b := QuestBoard.make(hub)
	add_child(b)
	b.position = land.local(p)
	b.rotation.y = atan2(to.x - p.x, to.y - p.y)


## Debug-menu teleport spots: [[label, map point], ...].
func _markers(list: Array) -> void:
	for m: Array in list:
		var mark := Marker3D.new()
		mark.name = (m[0] as String).replace(" ", "").replace("'", "")
		mark.set_meta("label", m[0])
		mark.position = land.local(m[1], 0.4)
		mark.add_to_group("places")
		add_child(mark)


# --- Who lives here --------------------------------------------------------------------------------------

func _make(_id: String, _i: int) -> NPC:
	return null


func _people() -> void:
	crowd = Crowd.new()
	crowd.name = "Crowd"
	crowd.groups = groups
	crowd.spot = land.spot
	crowd.to_map = land.to_map
	crowd.make = _make
	crowd.back_after = BACK_AFTER
	crowd.back_when_away = BACK_WHEN_AWAY
	add_child(crowd)


## A person who stays where they are, looking at `to`.
func _person(id: String, called: String, p: Vector2, to: Vector2, choice: Dictionary, shirt: Color, legs: Color, lines: Array) -> NPC:
	var n := NPC.new()
	n.npc_id = id
	n.name = called.replace(" ", "")
	n.display_name = called
	n.resolve = NPC.Resolve.ASSERTIVE
	n.body_color = shirt
	n.legs_color = legs
	n.look = Looks.from_choice(choice)
	n.one_liners.assign(lines)
	add_child(n)
	n.place_at(land.spot(p, 0.1), land.frame.basis.get_euler().y + atan2(p.x - to.x, p.y - to.y))
	return n


## Deer run when you come near, also when you hit them.
func _physics_process(delta: float) -> void:
	_deer_timer -= delta
	if _deer_timer > 0.0 or crowd == null:
		return
	_deer_timer = 0.25
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	for g: Array in groups:
		if g[0] == "deer":
			_run_away(g, player)


func _run_away(g: Array, player: Node3D) -> void:
	for n: Variant in crowd.people.get(g[0], []):
		if not is_instance_valid(n) or (n as NPC).state in [NPC.State.DEAD, NPC.State.DOWN, NPC.State.STUMBLE]:
			continue
		var deer := n as NPC
		var hit := deer.target != null
		deer.target = null
		if deer.state == NPC.State.FIGHT:
			deer.state = NPC.State.IDLE
		var p := land.to_map(deer.global_position)
		var away := p - land.to_map(player.global_position)
		var running := deer._hurry and deer.state == NPC.State.WALK_HOME and deer.velocity.length() > 3.0
		if away.length() > (60.0 if hit else 15.0) or (running and not hit):
			continue
		# Away from you if it can, but it stays round its own meadow and on the map.
		var best := p
		var most := -INF
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var goal: Vector2 = p + away.normalized().rotated(turn) * 24.0
			var good := -absf(turn) - maxf(goal.distance_to(g[1]) - 44.0, 0.0) * 0.3
			if not HubLand.BOUNDS.grow(-14.0).has_point(goal):
				good -= 10.0
			if good > most:
				most = good
				best = goal
		deer.walk_to(land.spot(best))
