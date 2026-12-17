class_name MudSwamps
extends GreyBoxLevel
## The Mud Swamps (GDD §33.2), south of the Goblin Forest: no roads, signs or people, only animals, and a
## witch's hut in the very south. You find your way by the landmarks, the ground and the animals.
## RegionStreamer loads it when you're near. SwampLand knows the shape of the land, SwampPlaces builds the
## landmarks, SwampLife makes the rules.

const ENTRY := Vector2(230.0, 12.0)
const ENTRY_YAW := PI

## [id, middle, radius, how many, always there?]
const GROUPS := [
	["boars", SwampLand.WALLOW, 9.0, 5, false],
	["crocs", SwampLand.CROCS, 22.0, 3, false],
	["crocs_east", Vector2(420, 334), 14.0, 1, false],
	["snakes", SwampLand.SNAKES, 12.0, 4, false],
	["leeches", SwampLand.LEECHES, 9.0, 6, false],
]
## Frogs by the water: a choir of 6, and pairs that warn you of what's further on.
const FROG_SPOTS := [Vector2(64, 57), Vector2(55, 58), Vector2(53, 65), Vector2(59, 69), Vector2(66, 67), Vector2(68, 61),
	Vector2(292, 197), Vector2(297, 201), Vector2(421, 187), Vector2(417, 192), Vector2(110, 345), Vector2(117, 347), Vector2(366, 301), Vector2(371, 306)]

var ready_to_use := false
var look: SwampLook
var forest: ForestLook
var crowd: Crowd
var life: SwampLife
var turtle: OldTurtle
var frogs: Array = []
var _rng := RandomNumberGenerator.new()


static func entry() -> Vector3:
	return SwampLand.level(ENTRY, 1.2)


func _breathe(background: bool) -> void:
	if background and is_inside_tree():
		await get_tree().process_frame


# --- Building -------------------------------------------------------------------------------------------

func build(background: bool) -> void:
	_rng.seed = 3323
	look = SwampLook.new()
	look.name = "Look"
	add_child(look)
	forest = ForestLook.new()
	forest.name = "Forest"
	add_child(forest)
	forest.set_process(false)
	if background and not SwampLand.ready:
		var job := WorkerThreadPool.add_task(SwampLand.prepare)
		while not WorkerThreadPool.is_task_completed(job) and is_inside_tree():
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(job)
		if not is_inside_tree():
			return  # you left meanwhile
	SwampLand.prepare()
	await _land(background)
	_edges()
	await _plants(background)
	for what: Callable in SwampPlaces.all(self):
		what.call()
		await _breathe(background)
	_mist()
	_markers()
	_animals()
	ready_to_use = true


func _land(background: bool) -> void:
	var nx := SwampLand.NX
	var ny := SwampLand.NY
	var im := Image.create(nx, ny, false, Image.FORMAT_RGBAH)
	for j in ny:
		var purple := SwampLand.purple(SwampLand.GRID.position + Vector2(0, j * SwampLand.STEP))
		for i in nx:
			var k := j * nx + i
			im.set_pixel(i, j, Color(SwampLand.firm[k], SwampLand.ground[k], SwampLand.dark[k], purple))
		if j % 40 == 39:
			await _breathe(background)
	var field := ImageTexture.create_from_image(im)
	var corner := SwampLand.level(SwampLand.GRID.position)
	var mats: Array = []
	for shader: Shader in [preload("res://assets/shaders/swamp_land.gdshader"), preload("res://assets/shaders/swamp_water.gdshader")]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("field", field)
		mat.set_shader_parameter("field_at", Vector2(corner.x, corner.z))
		mat.set_shader_parameter("field_size", SwampLand.GRID.size)
		mat.set_shader_parameter("field_cells", Vector2(nx, ny))
		mat.set_shader_parameter("water", SwampLand.WATER)
		mats.append(mat)
	for t: Array in [["moss_tex", "moss"], ["grass_tex", "grass"], ["mud_tex", "mud"]]:
		(mats[0] as ShaderMaterial).set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	look.water_material_ = mats[1]
	var pool := SwampLand.level(SwampLand.HOLLOW)
	look.water_material_.set_shader_parameter("pool", Vector2(pool.x, pool.z))
	var sheet := PlaneMesh.new()
	sheet.size = SwampLand.BOUNDS.size
	var water := WorldLook.mesh(self, sheet, SwampLand.level(SwampLand.BOUNDS.get_center(), SwampLand.WATER), mats[1])
	water.name = "Water"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.add_to_group("no_merge")
	await LandMesh.build(self, corner, SwampLand.STEP, nx, ny, SwampLand.ground, mats[0], _breathe.bind(background))
	# The floor that swimming animals walk on.
	var floor_ := StaticBody3D.new()
	floor_.name = "SwimFloor"
	floor_.collision_layer = SwampLife.SWIM_LAYER
	floor_.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(SwampLand.BOUNDS.size.x, 0.2, SwampLand.BOUNDS.size.y)
	var col := CollisionShape3D.new()
	col.shape = shape
	floor_.add_child(col)
	floor_.position = SwampLand.level(SwampLand.BOUNDS.get_center(), SwampLand.WATER - SwampLand.SWIM - 0.1)
	add_child(floor_)


## Invisible walls all round, open at the way in from the Goblin Forest.
func _edges() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	var e := SwampLand.BOUNDS.end
	var west := SwampLand.GATE.x - SwampLand.GAP
	var east := SwampLand.GATE.x + SwampLand.GAP
	for w: Array in [[Vector2(0, 0), Vector2(west, 0)], [Vector2(east, 0), Vector2(e.x, 0)], [Vector2(0, e.y), e], [Vector2(0, 0), Vector2(0, e.y)], [Vector2(e.x, 0), e]]:
		var size: Vector2 = (w[1] as Vector2) - w[0]
		var shape := BoxShape3D.new()
		shape.size = Vector3(maxf(size.x, 1.0), 70.0, maxf(size.y, 1.0))
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = SwampLand.level(((w[0] as Vector2) + w[1]) * 0.5, 25.0)
		body.add_child(col)
	add_child(body)


# --- Trees and plants ------------------------------------------------------------------------------------

func _at(p: Vector2, size: float, sink: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), SwampLand.spot(p, -sink))


## Few and far apart in the north, dark and close together in the south, and a thick wall of them all round.
func _plants(background: bool) -> void:
	var trees: Array = []
	var taken: Dictionary = {}  # cells of 4 m
	var r := SwampLand.GRID.grow(-6.0)
	var solid: Array = []
	for i in 9000:
		if i % 500 == 0:
			await _breathe(background)
		var p := Vector2(_rng.randf_range(r.position.x, r.end.x), _rng.randf_range(r.position.y, r.end.y))
		if i % 2 == 0:  # half of them near the edges
			p = [Vector2(p.x, _rng.randf_range(r.position.y, 15)), Vector2(p.x, _rng.randf_range(405, r.end.y)), Vector2(_rng.randf_range(r.position.x, 15), p.y), Vector2(_rng.randf_range(445, r.end.x), p.y)][_rng.randi() % 4]
		if SwampLand._elsewhere(p) or SwampLand._elsewhere(p + Vector2(0, -2)) or SwampLand._elsewhere(p + Vector2(-2, 0)):
			continue
		var inside := minf(minf(p.x, 460.0 - p.x), minf(p.y, 420.0 - p.y))
		var border := inside < 13.0
		var grove := p.distance_to(SwampLand.HOLLOW) < 52.0 or p.y > 330.0
		if not border and _rng.randf() > (0.75 if grove else 0.13):
			continue
		if inside > 0.0 and not SwampLand.is_free(p, 2.4):
			continue
		if absf(p.x - SwampLand.GATE.x) < 13.0 and p.y < 22.0:
			continue
		var cell := Vector2i((p / 4.0).floor())
		var room := 1 if border or grove else 2
		var full := false
		for a in range(-room, room + 1):
			for b in range(-room, room + 1):
				full = full or taken.has(cell + Vector2i(a, b))
		if full:
			continue
		taken[cell] = true
		var t := _at(p, _rng.randf_range(0.75, 1.25) * (1.2 if border else 1.0), 0.25)
		trees.append(t)
		if inside > -4.0:
			solid.append(t)
	look.plant_swamp(trees)
	await _breathe(background)
	look.round_bodies(solid, 0.75, 4.0)
	await _breathe(background)
	# Reeds in the wet, grass where it's dry, purple ferns and glowing bulbs in the south.
	var reeds: Array = []
	var grass: Array = [[], []]
	var ferns: Array = [[], []]
	var bulbs := 0
	for i in 15000:
		if i % 600 == 0:
			await _breathe(background)
		var p := Vector2(_rng.randf_range(3, 457), _rng.randf_range(3, 417))
		var under := SwampLand.water_depth(p)
		if under > 0.75 or p.distance_to(SwampLand.HUT) < 7.0:
			continue
		var dark := 1 if SwampLand.purple(p) > 0.3 + 0.4 * _rng.randf() else 0
		if SwampLand._at(SwampLand.dark, p) > 0.4:
			continue
		if under > -0.18:
			var ford := SwampLand.FORDS.any(func(f: Array) -> bool: return p.distance_to(Vector2(f[0], f[1])) < f[2])
			if not ford and SwampLand._at(SwampLand.deep, p) < 12.0 and SwampLand.noise.get_noise_2d(p.x * 1.6 + 90.0, p.y * 1.6) > -0.08:
				reeds.append(_at(p, _rng.randf_range(0.9, 1.9), 0.1))
		else:
			var roll := _rng.randf() + 0.5 * SwampLand.noise.get_noise_2d(p.x * 1.8 + 400.0, p.y * 1.8)
			if roll > (0.72 if dark else 0.9):
				ferns[dark].append(_at(p, _rng.randf_range(0.6, 1.25), 0.05))
			else:
				grass[dark].append(_at(p, _rng.randf_range(0.35, 0.8), 0.05))
			if dark and bulbs < 46 and roll < 0.05 and SwampLand.is_free(p, 0.5):
				bulbs += 1
				look.bulbs(SwampLand.spot(p), _rng.randf_range(0.45, 0.9), bulbs)
	look.scatter(WorldLook.tuft_mesh(), reeds, WorldLook.leaf_material(Color(1.15, 1.05, 0.62), 0.0, "reeds"), 95.0, false, 32.0)
	for dark in 2:
		look.scatter(WorldLook.tuft_mesh(), grass[dark], WorldLook.leaf_material(Color(0.75, 0.85, 0.42), 0.0, "tuft") if dark == 0 else SwampLook.leaf(Color(0.55, 0.3, 0.7), "tuft"), 55.0, false, 32.0)
		look.scatter(ForestLook.fern(), ferns[dark], WorldLook.leaf_material(Color(0.95, 1.05, 0.7), 0.0, "fern") if dark == 0 else SwampLook.leaf(Color(0.5, 0.16, 0.6), "fern"), 75.0, false, 32.0)


func _mist() -> void:
	var at: Array = []
	for i in 130:
		var p := Vector2(_rng.randf_range(10, 450), _rng.randf_range(16, 410))
		if SwampLand.water_depth(p) > -0.1:
			at.append([p, _rng.randf_range(18.0, 34.0)])
	look.mist(at)
	for p: Vector2 in [Vector2(134, 94), Vector2(166, 102), Vector2(318, 116), Vector2(292, 130), Vector2(86, 238), Vector2(122, 250), Vector2(356, 246), Vector2(322, 226), Vector2(208, 374), Vector2(264, 382), Vector2(48, 350), Vector2(176, 326), Vector2(418, 330), Vector2(298, 88), Vector2(112, 148)]:
		look.wisps(p)


func _markers() -> void:
	for m: Array in [["Leaning Tree", Vector2(183, 132)], ["The Ribs", Vector2(80, 164)], ["Split Rock", Vector2(384, 170)], ["Purple Hollow", Vector2(234, 303)], ["Witch's hut", Vector2(235, 368)], ["Frog choir", Vector2(68, 74)], ["Boar wallow", Vector2(380, 58)],
			["Beaver dam", Vector2(163, 276)], ["Old Turtle", Vector2(236, 264)], ["Leech mire", Vector2(116, 356)], ["Magpies' nest", Vector2(384, 377)], ["Snakes", Vector2(427, 195)]]:
		var mark := Marker3D.new()
		mark.name = (m[0] as String).replace(" ", "").replace("'", "")
		mark.set_meta("label", m[0])
		mark.position = SwampLand.spot(m[1], 0.4)
		mark.add_to_group("places")
		add_child(mark)


# --- Animals ---------------------------------------------------------------------------------------------

func _animals() -> void:
	turtle = OldTurtle.new()
	add_child(turtle)
	# The harmless ones. (The holder makes them pixelated, like everything alive: PixelLook.)
	var calm := AnimatableBody3D.new()
	calm.name = "CalmAnimals"
	add_child(calm)
	for f: Array in SwampLand.FORDS:
		calm.add_child(SwampBird.bird("heron", SwampLand.spot(Vector2(f[0], f[1])), _rng.randf() * TAU))
	for i in 5:
		var p := SwampLand.NEST + Vector2.from_angle(i * 1.25) * (2.6 + 0.5 * i)
		calm.add_child(SwampBird.bird("magpie", SwampLand.spot(p), i * 2.0))
	for p: Vector2 in FROG_SPOTS:
		var frog := SwampCritter.frog(SwampLand.spot(p, maxf(SwampLand.water_depth(p), 0.0) + 0.03), _rng.randf() * TAU)
		calm.add_child(frog)
		frogs.append(frog)
	for i in 3:
		var side := SwampLand.DAM_WAY.orthogonal() * (i - 1) * 0.8
		var from := SwampLand.DAM + SwampLand.DAM_WAY * (-7.5 + i) + side
		var to := SwampLand.DAM + SwampLand.DAM_WAY * (6.0 + i) + side
		calm.add_child(SwampCritter.beaver(SwampLand.level(from, SwampLand.WATER + 0.62), SwampLand.level(to, SwampLand.WATER + 0.62)))
	crowd = Crowd.new()
	crowd.name = "Crowd"
	crowd.groups = GROUPS
	crowd.spot = SwampLand.afloat
	crowd.to_map = SwampLand.to_map
	crowd.make = _animal
	add_child(crowd)
	life = SwampLife.new()
	life.name = "SwampLife"
	life.zone = self
	add_child(life)


func _animal(id: String, _i: int) -> NPC:
	var kind: String = {"boars": "boar", "crocs": "crocodile", "crocs_east": "crocodile", "snakes": "snake", "leeches": "leech"}[id]
	var n := People.animal(kind)
	n.collision_mask |= SwampLife.SWIM_LAYER
	if kind == "crocodile":
		n.aggressive = false  # SwampLife wakes them
	elif kind != "boar":
		n.sight = 9.0  # only if you step on their spot
	return n
