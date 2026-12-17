class_name TownPlaces
extends RefCounted
## The newer parts of Smalltowne (GDD §34): the statue fountain, the small homes, the market stalls,
## Back Lane with its gardens, the town gate, the field with the scarecrow and the goblin warning post.
## Map: docs/smalltowne_ideas.png.

const WOOD := Color(0.5, 0.33, 0.21)
## Back Lane: from the square round the back of the Tavern to the forest path (x, z).
const LANE := [Vector2(12.4, 12.4), Vector2(20, 19), Vector2(30, 21.5), Vector2(39, 27), Vector2(43.5, 37), Vector2(38, 50.5), Vector2(25, 57), Vector2(11, 58), Vector2(0, 56)]
const LANE_WIDTH := 3.4
## [name, where, size, height, what its door faces]. Nobody goes in yet: the doors stay shut.
const HOMES := [
	["HomeVex", Vector2(-27, -14.5), Vector2(7.5, 6.5), 7.0, Vector2(-13, -7)],
	["HomeSisters", Vector2(-27, 14.5), Vector2(7.5, 6.5), 7.0, Vector2(-13, 7)],
	["HomeDaisy", Vector2(30, -13.5), Vector2(7.5, 6.5), 3.6, Vector2(15, -9)],
	["HomeMerchant", Vector2(20, 27.5), Vector2(7.5, 6.5), 7.0, Vector2(13, 17)],
	["HomePark", Vector2(8.6, 29.5), Vector2(7, 6.5), 3.6, Vector2(0, 22)],
	["HomeGranny", Vector2(48.5, 24), Vector2(8, 6.5), 3.4, Vector2(39, 27.5)],
	["HomeGerald", Vector2(53.5, 39), Vector2(8, 7), 3.4, Vector2(43, 38)],
	["HomeFarmer", Vector2(47.5, 56.5), Vector2(8, 6.5), 3.6, Vector2(38, 50)],
	["HomeCurtains", Vector2(26, 67), Vector2(8, 6.5), 3.4, Vector2(25, 57)],
]


static func _wood() -> StandardMaterial3D:
	return WorldLook.material("planks", 1.3, WOOD)


static func _stone(light: float = 1.0) -> StandardMaterial3D:
	return WorldLook.material("rock", 2.2, Color(0.95 * light, 0.93 * light, 0.9 * light))


static func _ball(p: Node3D, at: Vector3, r: Vector3, mat: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 14
	s.rings = 7
	var m := WorldLook.mesh(p, s, at, mat)
	m.scale = r
	return m


static func _torus(p: Node3D, at: Vector3, inner: float, outer: float, mat: Material) -> void:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 40
	m.ring_segments = 8
	WorldLook.mesh(p, m, at, mat)


static func _solid_round(p: Node3D, at: Vector3, r: float, tall: float) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = tall
	col.shape = shape
	body.add_child(col)
	p.add_child(body)


# --- The square ---

## The statue and the fountain in one, about 14 m high: the wizard you see from everywhere.
static func fountain(t: Node3D) -> void:
	var f := Node3D.new()
	f.name = "WizardStatue"
	f.position.y = 0.3
	t.add_child(f)
	var stone := _stone(1.7)
	var dark := _stone(1.25)
	# The basin.
	ShopKit._round(f, Vector3(0, 0.3, 0), 5.3, 5.5, 0.6, dark, 40)
	_torus(f, Vector3(0, 0.62, 0), 4.75, 5.55, stone)
	_solid_round(f, Vector3(0, 0.4, 0), 5.5, 0.8)
	_water(f, Vector3(0, 0.68, 0), 4.9, 4.9, 0.02, false)
	# The bowl halfway up, with water running over its edge.
	ShopKit._round(f, Vector3(0, 1.5, 0), 0.95, 1.5, 1.9, dark, 12)
	ShopKit._round(f, Vector3(0, 2.65, 0), 2.45, 0.9, 0.6, stone, 24)
	_torus(f, Vector3(0, 2.95, 0), 2.1, 2.55, stone)
	_water(f, Vector3(0, 3.0, 0), 2.2, 2.2, 0.02, false)
	_water(f, Vector3(0, 1.8, 0), 2.5, 2.85, 2.3, true)
	_solid_round(f, Vector3(0, 2.2, 0), 1.6, 4.0)
	# What he stands on.
	ShopKit._round(f, Vector3(0, 3.7, 0), 1.05, 1.25, 1.5, dark, 8)
	ShopKit._round(f, Vector3(0, 4.5, 0), 1.35, 1.15, 0.22, stone, 8)
	var w := Node3D.new()
	w.position.y = 4.6
	w.scale = Vector3.ONE * 1.85
	f.add_child(w)
	_wizard(w, WorldLook.material("plaster", 1.4, Color(1.0, 0.94, 0.82)), WorldLook.material("plaster", 1.4, Color(0.74, 0.66, 0.56)))


static func _water(p: Node3D, at: Vector3, r_top: float, r_low: float, tall: float, falling: bool) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_low
	c.height = tall
	c.radial_segments = 40
	c.rings = 6 if falling else 1
	c.cap_top = not falling
	c.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/fountain_water.gdshader")
	m.set_shader_parameter("falling", falling)
	m.render_priority = 1 if falling else 0
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position = at
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


## The wizard himself, looking south (+Z) at whoever comes down the forest path; 4.8 m to his hat.
static func _wizard(w: Node3D, stone: Material, dark: Material) -> void:
	ShopKit._round(w, Vector3(0, 0.12, 0), 0.82, 0.9, 0.24, dark, 16)  # the hem
	ShopKit._round(w, Vector3(0, 1.0, 0), 0.5, 0.8, 1.6, stone, 14)
	ShopKit._round(w, Vector3(0, 2.15, 0), 0.5, 0.46, 0.8, stone, 14)
	ShopKit._round(w, Vector3(0, 1.78, 0), 0.54, 0.54, 0.14, dark, 14)  # belt
	for i in 5:  # folds in the robe
		var a := -1.0 + i * 0.5
		ShopKit._round(w, Vector3(sin(a) * 0.63, 0.9, cos(a) * 0.63), 0.05, 0.11, 1.5, dark, 6, Vector3(-0.17 * cos(a), 0, 0.17 * sin(a)))
	_ball(w, Vector3(0, 2.55, 0), Vector3(0.68, 0.36, 0.48), stone)  # shoulders
	ShopKit._round(w, Vector3(0, 1.35, -0.42), 0.5, 0.95, 2.5, dark, 10).scale.z = 0.35  # cloak
	_ball(w, Vector3(0, 3.05, 0.05), Vector3(0.31, 0.36, 0.32), stone)  # head
	_ball(w, Vector3(0, 3.02, 0.4), Vector3(0.08, 0.12, 0.12), stone)  # nose
	for x: float in [-0.13, 0.13]:
		_ball(w, Vector3(x, 3.19, 0.33), Vector3(0.12, 0.04, 0.07), dark)  # eyebrows
		_ball(w, Vector3(x * 0.9, 2.9, 0.36), Vector3(0.16, 0.06, 0.08), dark)  # moustache
	ShopKit._round(w, Vector3(0, 2.4, 0.44), 0.28, 0.03, 1.05, dark, 10, Vector3(-0.14, 0, 0)).scale.z = 0.55  # beard
	# A big hat with a bent tip.
	ShopKit._round(w, Vector3(0, 3.32, 0.02), 0.78, 0.86, 0.08, stone, 20, Vector3(0.1, 0, 0.05))
	ShopKit._round(w, Vector3(0, 3.42, 0), 0.42, 0.44, 0.16, dark, 16, Vector3(0.1, 0, 0))
	ShopKit._round(w, Vector3(0, 3.8, -0.04), 0.22, 0.42, 0.75, stone, 14, Vector3(-0.08, 0, 0))
	ShopKit._round(w, Vector3(0.08, 4.34, -0.1), 0.09, 0.23, 0.5, stone, 12, Vector3(-0.15, 0, -0.35))
	ShopKit._round(w, Vector3(0.3, 4.56, -0.13), 0.01, 0.1, 0.38, stone, 10, Vector3(0, 0, -1.15))
	# One arm holds the staff high, the other is out to the town.
	ShopKit._round(w, Vector3(-0.78, 2.72, 0.16), 0.24, 0.17, 0.75, stone, 10, Vector3(0.3, 0, 1.15))
	_ball(w, Vector3(-1.14, 2.92, 0.26), Vector3(0.15, 0.15, 0.15), stone)
	ShopKit._round(w, Vector3(-1.16, 2.55, 0.28), 0.06, 0.075, 5.1, dark, 8)
	for i in 3:
		var a := TAU * i / 3.0
		ShopKit._round(w, Vector3(-1.16 + sin(a) * 0.2, 5.15, 0.28 + cos(a) * 0.2), 0.03, 0.06, 0.6, dark, 6, Vector3(cos(a) * 0.35, 0, -sin(a) * 0.35))
	_ball(w, Vector3(-1.16, 5.3, 0.28), Vector3(0.25, 0.25, 0.25), ShopKit.glow(Color(0.5, 0.85, 1.0)))
	ShopKit._lamp(w, Vector3(-1.16, 5.3, 0.6), 16.0, 1.6, Color(0.5, 0.8, 1.0))
	ShopKit._round(w, Vector3(0.72, 2.32, 0.28), 0.17, 0.28, 0.8, stone, 10, Vector3(0.75, 0, 0.75))
	_ball(w, Vector3(1.0, 2.1, 0.62), Vector3(0.16, 0.07, 0.2), stone)


## A market stall: a counter full of food under a striped cloth. Its front looks along rot_y.
static func stall(t: Node3D, at: Vector3, rot_y: float, cloth: Color, food: int) -> void:
	var s := Node3D.new()
	s.name = "Stall%d" % food
	s.position = at
	s.rotation.y = rot_y
	t.add_child(s)
	var wood := _wood()
	ShopKit._block(s, Vector3(0, 0.5, 0.45), Vector3(3.6, 0.9, 0.12), wood)
	ShopKit._block(s, Vector3(0, 0.95, 0.1), Vector3(3.8, 0.1, 1.0), WorldLook.material("planks", 1.3, WOOD * 1.3))
	ShopKit._solid(s, Vector3(0, 0.5, 0.1), Vector3(3.8, 1.0, 1.0))
	for x: float in [-1.85, 1.85]:
		ShopKit._block(s, Vector3(x, 1.25, 0.65), Vector3(0.12, 2.5, 0.12), wood)
		ShopKit._block(s, Vector3(x, 1.5, -1.0), Vector3(0.12, 3.0, 0.12), wood, true)
	var white := WorldLook.material("plaster", 2.0, Color(1.0, 0.95, 0.84))
	var dyed := WorldLook.material("plaster", 2.0, cloth)
	for i in 7:
		var x := (i - 3) * 0.6
		var stripe := dyed if i % 2 == 0 else white
		ShopKit._block(s, Vector3(x, 2.72, -0.1), Vector3(0.6, 0.05, 2.3), stripe).rotation.x = 0.28
		ShopKit._block(s, Vector3(x, 2.26, 1.0), Vector3(0.6, 0.3 if i % 2 == 0 else 0.22, 0.04), stripe)
	# Three crates on the counter.
	var kinds: Array = [
		[[Color(0.78, 0.16, 0.12), 0.1], [Color(0.45, 0.68, 0.22), 0.1], [Color(0.95, 0.7, 0.2), 0.09]],  # apples, pears, lemons
		[[Color(0.86, 0.48, 0.14), 0.17], [Color(0.42, 0.62, 0.28), 0.15], [Color(0.6, 0.2, 0.36), 0.11]],  # pumpkins, cabbages, beets
		[[Color(0.75, 0.48, 0.22), 0.15], [Color(0.95, 0.78, 0.3), 0.16], [Color(0.62, 0.36, 0.18), 0.13]],  # bread, cheese, buns
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = food
	for i in 3:
		var mid := Vector3((i - 1) * 1.2, 1.0, 0.15)
		ShopKit._block(s, mid + Vector3(0, 0.06, 0), Vector3(1.0, 0.12, 0.75), wood)
		var r: float = kinds[food][i][1]
		var many: Array = []
		var x := -0.42 + r
		while x < 0.46 - r * 0.5:
			var z := -0.3 + r
			while z < 0.36 - r * 0.5:
				many.append(Transform3D(Basis().scaled(Vector3(r, r * 0.85, r) * rng.randf_range(0.9, 1.1)), mid + Vector3(x, 0.12 + r * 0.6, z)))
				z += r * 1.9
			x += r * 1.9
		_balls(s, many, kinds[food][i][0])
	# A spare crate and a barrel beside it.
	ShopKit._block(s, Vector3(-2.5, 0.3, 0.2), Vector3(0.7, 0.6, 0.7), wood, true).rotation.y = 0.3
	ShopKit._round(s, Vector3(2.5, 0.45, -0.2), 0.32, 0.32, 0.9, WorldLook.material("planks", 0.8, WOOD * 1.15), 12)
	_solid_round(s, Vector3(2.5, 0.45, -0.2), 0.34, 0.9)


static func _balls(p: Node3D, at: Array, color: Color) -> void:
	var b := SphereMesh.new()
	b.radius = 1.0
	b.height = 2.0
	b.radial_segments = 10
	b.rings = 5
	WorldLook.many(p, b, at, ShopKit.clean(color), false, 60.0)


## The notice board by the Tavern. Only looks for now; the neighbours' side quests come later.
static func notice_board(t: Node3D, at: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.name = "NoticeBoard"
	n.position = at
	n.rotation.y = rot_y
	t.add_child(n)
	var wood := _wood()
	for x: float in [-0.95, 0.95]:
		ShopKit._block(n, Vector3(x, 1.15, 0), Vector3(0.14, 2.3, 0.14), wood)
	ShopKit._block(n, Vector3(0, 1.45, 0), Vector3(1.9, 1.2, 0.08), WorldLook.material("planks", 1.0, WOOD * 1.5))
	for s: float in [-1.0, 1.0]:
		ShopKit._block(n, Vector3(0, 2.38, s * 0.2), Vector3(2.4, 0.07, 0.5), wood).rotation.x = s * 0.5
	ShopKit._solid(n, Vector3(0, 1.15, 0), Vector3(2.1, 2.3, 0.25))
	var i := 0
	for p: Array in [[-0.6, 1.7, 0.34, 0.42], [-0.12, 1.55, 0.36, 0.5], [0.45, 1.72, 0.42, 0.32], [-0.55, 1.2, 0.4, 0.3], [0.4, 1.25, 0.32, 0.44]]:
		i += 1
		ShopKit._block(n, Vector3(p[0], p[1], 0.05), Vector3(p[2], p[3], 0.012), ShopKit.clean(Color(0.95, 0.9, 0.76).darkened(0.06 * (i % 3)))).rotation.z = (i % 3 - 1) * 0.08
		for k in 3:
			ShopKit._block(n, Vector3(p[0], p[1] + p[3] * (0.2 - k * 0.2), 0.06), Vector3(p[2] * 0.7, 0.018, 0.005), ShopKit.clean(Color(0.35, 0.28, 0.22)))
		_ball(n, Vector3(p[0], p[1] + p[3] * 0.42, 0.065), Vector3.ONE * 0.022, ShopKit.clean(Color(0.75, 0.15, 0.12)))


# --- Homes ---

static func homes(t: Smalltowne) -> void:
	for h: Array in HOMES:
		var to: Vector2 = h[4] - h[1]
		var b := t._building(h[0], Vector3(h[1].x, 0, h[1].y), h[2], h[3], Smalltowne.STONE, Smalltowne.ROOF, atan2(to.x, to.y), 0.0, 0.0)
		t._keep_clear(b, h[2], 3.5)
		_shut_door(b, h[2].y * 0.5)
		_chimney(b, h[2], h[3])
		if h[0] == "HomeCurtains":
			_curtains(b, h[2])


static func _shut_door(b: Node3D, z: float) -> void:
	var wood := _wood()
	ShopKit._block(b, Vector3(0, 1.25, z + 0.04), Vector3(1.15, 2.2, 0.1), WorldLook.material("planks", 1.0, WOOD * 0.8))
	for x: float in [-0.68, 0.68]:
		ShopKit._block(b, Vector3(x, 1.3, z + 0.06), Vector3(0.2, 2.4, 0.2), wood)
	ShopKit._block(b, Vector3(0, 2.5, z + 0.07), Vector3(1.75, 0.22, 0.24), wood)
	_ball(b, Vector3(0.4, 1.2, z + 0.12), Vector3.ONE * 0.06, ShopKit.clean(Color(0.8, 0.62, 0.25)))
	ShopKit._block(b, Vector3(0, 0.06, z + 0.5), Vector3(1.6, 0.14, 0.9), _stone(0.9), true)
	var lantern := StreetLamp.new()
	lantern.style = StreetLamp.Style.WALL
	lantern.position = Vector3(1.15, 2.3, z + 0.3)
	b.add_child(lantern)
	# Flower boxes left and right of it.
	var flowers: Color = [Color(1.0, 0.72, 0.8), Color(1.0, 0.85, 0.55), Color.WHITE][hash(String(b.name)) % 3]
	for x: float in [-2.2, 2.2]:
		ShopKit._block(b, Vector3(x, 1.12, z + 0.22), Vector3(1.2, 0.24, 0.3), wood)
		var spots: Array = []
		for i in 5:
			spots.append(Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * 0.34), Vector3(x - 0.45 + i * 0.22, 1.2, z + 0.22)))
		WorldLook.many(b, WorldLook.tuft_mesh(), spots, WorldLook.leaf_material(flowers, 0.0, "flowers"), false, 70.0)


static func _chimney(b: Node3D, size: Vector2, height: float) -> void:
	var x := size.x * 0.27 * (1.0 if hash(String(b.name)) % 2 == 0 else -1.0)
	var top: float = height + TownLook.HOUSES[String(b.name)][0]
	ShopKit._block(b, Vector3(x, (height + top) * 0.5, -0.8), Vector3(0.8, top - height + 0.6, 0.8), _stone(0.8))
	ShopKit._block(b, Vector3(x, top + 0.3, -0.8), Vector3(1.0, 0.18, 1.0), _stone())


## The house where the curtains are always shut. Someone looks out when you walk past.
static func _curtains(b: Node3D, size: Vector2) -> void:
	var red := WorldLook.material("plaster", 1.0, Color(0.42, 0.12, 0.16))
	for side: float in [-1.0, 1.0]:
		for i in 2:
			ShopKit._block(b, Vector3(side * (size.x * 0.5 + 0.105), 2.1, -size.y * 0.5 + size.y * (i + 0.5) / 2.0), Vector3(0.02, 1.25, 0.84), red)
	var x := size.x * 0.5 - 1.35
	ShopKit._block(b, Vector3(-x, 2.1, size.y * 0.5 + 0.105), Vector3(0.84, 1.25, 0.02), red)
	var p := Peeker.new()
	p.name = "Peeker"
	p.position = Vector3(x, 2.1, size.y * 0.5 + 0.1)
	b.add_child(p)


class Peeker extends Node3D:
	const NEAR := 5.0
	const FAR := 15.0
	var open := 0.0
	var _curtain: MeshInstance3D
	var _wait := 1.0
	var _looking := 0.0

	func _ready() -> void:
		ShopKit._block(self, Vector3.ZERO, Vector3(0.82, 1.2, 0.02), ShopKit.clean(Color(0.03, 0.02, 0.03)))
		for x: float in [0.16, 0.3]:
			TownPlaces._ball(self, Vector3(x, 0.05, 0.005), Vector3(0.045, 0.055, 0.02), ShopKit.glow(Color(0.95, 0.93, 0.8)))
			TownPlaces._ball(self, Vector3(x, 0.05, 0.022), Vector3(0.018, 0.022, 0.01), ShopKit.glow(Color(0.02, 0.02, 0.02)))
		_curtain = ShopKit._block(self, Vector3(0, 0, 0.04), Vector3(0.86, 1.25, 0.02), WorldLook.material("plaster", 1.0, Color(0.42, 0.12, 0.16)))

	func _process(delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var far := cam.global_position.distance_to(global_position)
		if far > 40.0:
			return
		_wait -= delta
		_looking -= delta
		if far < NEAR:
			_looking = 0.0  # shut, quick
		elif far < FAR and _wait <= 0.0 and to_local(cam.global_position).z > 1.0:
			_looking = 2.2
			_wait = randf_range(7.0, 14.0)
		open = move_toward(open, 1.0 if _looking > 0.0 else 0.0, delta * (2.0 if _looking > 0.0 else 5.0))
		_curtain.position.x = -0.24 * open
		_curtain.scale.x = 1.0 - 0.55 * open


# --- Back Lane ---

static func back_lane(t: Smalltowne) -> void:
	for i in LANE.size() - 1:
		t._drawn.append([LANE[i], LANE[i + 1], LANE_WIDTH, false])
		t._keep_segs.append([LANE[i], LANE[i + 1], LANE_WIDTH * 0.5 + 2.5])
	t._streets.append([LANE, LANE_WIDTH, Smalltowne.ASPHALT])
	_gardens(t, Vector3(23.5, 0, 43.5))
	for at: Vector2 in [Vector2(34, 20.6), Vector2(46.6, 33), Vector2(35.5, 55.2), Vector2(13, 55.2)]:
		var lamp := StreetLamp.new()
		lamp.style = StreetLamp.Style.LANTERN
		lamp.position = Vector3(at.x, 0, at.y)
		lamp.rotation.y = at.x
		t.add_child(lamp)
	for i in 4:
		var c := Chicken.new()
		c.name = "LaneChicken%d" % i
		c.home = Vector3(33.5, 0.1, 46.0)
		c.roam = 3.0
		c.position = c.home + Vector3(cos(i * 1.7), 0, sin(i * 1.7)) * 1.8
		t.add_child(c)
	_coop(t, Vector3(32.5, 0, 41.5))


## Four beds of vegetables, for the Farmer.
static func _gardens(t: Smalltowne, mid: Vector3) -> void:
	t._drawn.append([Vector2(mid.x - 0.6, mid.z), Vector2(mid.x + 0.6, mid.z), 14.5, true])
	t._keep_circles.append([Vector2(mid.x, mid.z), 12.0])
	var dirt := WorldLook.material("dirt", 2.0, Color(0.75, 0.65, 0.55))
	var wood := _wood()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 4:
		var at := mid + Vector3(3.4 * (1 if i % 2 else -1), 0, 3.2 * (1 if i > 1 else -1))
		ShopKit._block(t, at + Vector3(0, 0.1, 0), Vector3(5.6, 0.2, 5.2), dirt)
		for s: float in [-1.0, 1.0]:
			ShopKit._block(t, at + Vector3(0, 0.14, s * 2.6), Vector3(5.8, 0.28, 0.12), wood)
			ShopKit._block(t, at + Vector3(s * 2.8, 0.14, 0), Vector3(0.12, 0.28, 5.2), wood)
		var leaves: Array = []
		var heads: Array = []
		var big: float = [0.6, 0.42, 0.85, 0.5][i]
		for row in 4:
			ShopKit._block(t, at + Vector3(0, 0.23, -1.8 + row * 1.2), Vector3(5.2, 0.12, 0.55), dirt)
			for k in 8:
				var p := at + Vector3(-2.35 + k * 0.67 + rng.randf_range(-0.08, 0.08), 0.28, -1.8 + row * 1.2)
				leaves.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * big * rng.randf_range(0.8, 1.15)), p))
				heads.append(Transform3D(Basis().scaled(Vector3(1.0, 0.8, 1.0) * rng.randf_range(0.16, 0.22)), p + Vector3(0.05, 0.1, 0.08)))
		var green: Color = [Color(0.8, 1.1, 0.5), Color(0.6, 0.95, 0.5), Color(1.0, 1.15, 0.5), Color(0.75, 1.0, 0.7)][i]
		WorldLook.many(t, WorldLook.tuft_mesh(), leaves, WorldLook.leaf_material(green, 0.0, "tuft"), false, 70.0)
		if i == 1:
			_balls(t, heads, Color(0.5, 0.7, 0.32))
		elif i == 3:
			_balls(t, heads, Color(0.88, 0.48, 0.13))


static func _coop(t: Smalltowne, at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "ChickenCoop"
	n.position = at
	t.add_child(n)
	var wood := _wood()
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.5, 0.5]:
			ShopKit._block(n, Vector3(x, 0.3, z), Vector3(0.1, 0.6, 0.1), wood)
	ShopKit._block(n, Vector3(0, 1.0, 0), Vector3(1.7, 0.9, 1.3), WorldLook.material("planks", 1.0, WOOD * 1.4))
	ShopKit._block(n, Vector3(0, 0.95, 0.66), Vector3(0.4, 0.5, 0.03), ShopKit.clean(Color(0.06, 0.04, 0.03)))
	for s: float in [-1.0, 1.0]:
		ShopKit._block(n, Vector3(0, 1.65, s * 0.4), Vector3(2.0, 0.08, 1.05), WorldLook.material("planks", 1.0, Color(0.6, 0.28, 0.2))).rotation.x = s * 0.6
	ShopKit._block(n, Vector3(0, 0.35, 1.1), Vector3(0.35, 0.05, 1.1), wood).rotation.x = 0.62
	ShopKit._solid(n, Vector3(0, 0.9, 0), Vector3(1.7, 1.8, 1.3))


# --- The ways in ---

## The wooden gate over the forest path, with the town's name on it.
static func gate(t: Node3D, z: float) -> void:
	var g := Node3D.new()
	g.name = "TownGate"
	g.position.z = z
	t.add_child(g)
	var wood := WorldLook.material("planks", 1.3, WOOD * 0.9)
	for s: float in [-1.0, 1.0]:
		ShopKit._block(g, Vector3(s * 3.1, 0.6, 0), Vector3(1.1, 1.2, 1.1), _stone(0.85), true)
		ShopKit._block(g, Vector3(s * 3.1, 3.0, 0), Vector3(0.5, 4.8, 0.5), wood, true)
		ShopKit._block(g, Vector3(s * 2.45, 4.5, 0), Vector3(0.22, 1.9, 0.22), wood).rotation.z = -s * 0.8
		# A low stone wall either side.
		ShopKit._block(g, Vector3(s * 5.6, 0.45, 0), Vector3(4.0, 0.9, 0.55), _stone(0.8), true)
		ShopKit._block(g, Vector3(s * 5.6, 0.95, 0), Vector3(4.2, 0.14, 0.75), _stone())
		var l := StreetLamp.new()
		l.style = StreetLamp.Style.WALL
		l.position = Vector3(s * 3.1, 2.9, 0.5)
		g.add_child(l)
	ShopKit._block(g, Vector3(0, 5.3, 0), Vector3(8.0, 0.45, 0.5), wood)
	ShopKit._block(g, Vector3(0, 4.35, 0.05), Vector3(4.2, 0.95, 0.16), WorldLook.material("planks", 1.5, WOOD * 1.5))
	for s: float in [-1.0, 1.0]:
		ShopKit._block(g, Vector3(0, 5.85, s * 0.48), Vector3(8.6, 0.12, 1.2), WorldLook.material("planks", 0.8, Color(0.62, 0.32, 0.24))).rotation.x = s * 0.6
		var sign_label := ShopKit.letters(g, "Smalltowne", Vector3(0, 4.35, 0.05 + s * 0.1), 130, Color(1.0, 0.9, 0.66), 0.0 if s > 0.0 else PI)
		sign_label.outline_modulate = Color(0.2, 0.11, 0.06)


## The wheat field by the dirt path, and the scarecrow that's never quite where it was.
static func field(t: Smalltowne, mid: Vector3) -> void:
	var half := Vector2(11, 6.5)
	t._drawn.append([Vector2(mid.x - 4.5, mid.z), Vector2(mid.x + 4.5, mid.z), 13.0, true])
	t._keep_circles.append([Vector2(mid.x - 5, mid.z), 10.0])
	t._keep_circles.append([Vector2(mid.x + 5, mid.z), 10.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var wheat: Array = [[], []]
	var x := -half.x + 0.8
	while x < half.x - 0.5:
		var z := -half.y + 0.8
		while z < half.y - 0.5:
			wheat[int(x > 0.0)].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, rng.randf_range(0.95, 1.35), 1.0)), mid + Vector3(x + rng.randf_range(-0.15, 0.15), 0, z + rng.randf_range(-0.2, 0.2))))
			z += 0.62
		x += 0.8
	for part: Array in wheat:
		WorldLook.many(t, WorldLook.tuft_mesh(), part, WorldLook.leaf_material(Color(1.75, 1.2, 0.62), 0.0, "tuft"), false, 120.0)
	# A fence round three sides; the side by the path is open.
	_fence(t, mid, Vector2(-half.x, -half.y), Vector2(half.x, -half.y))
	_fence(t, mid, Vector2(-half.x, -half.y), Vector2(-half.x, half.y))
	_fence(t, mid, Vector2(half.x, -half.y), Vector2(half.x, half.y))
	var s := Scarecrow.new()
	s.name = "Scarecrow"
	s.mid = mid
	t.add_child(s)


static func _fence(t: Node3D, mid: Vector3, a: Vector2, b: Vector2) -> void:
	var wood := _wood()
	var n := Node3D.new()
	n.position = mid + Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5)
	n.rotation.y = -atan2(b.y - a.y, b.x - a.x)
	t.add_child(n)
	var long := a.distance_to(b)
	var gaps := int(long / 2.6)
	for y: float in [0.55, 1.0]:
		ShopKit._block(n, Vector3(0, y, 0), Vector3(long, 0.1, 0.07), wood)
	ShopKit._solid(n, Vector3(0, 0.55, 0), Vector3(long, 1.1, 0.15))
	for i in gaps + 1:
		ShopKit._block(n, Vector3(-long * 0.5 + i * long / gaps, 0.6, 0), Vector3(0.16, 1.25, 0.16), wood)


class Scarecrow extends Node3D:
	## Where it stands, one per day: three in the field, then by the path, then across it.
	const SPOTS := [Vector3(0, 0, 0), Vector3(-7, 0, -3), Vector3(6.5, 0, 3), Vector3(3, 0, 8.3), Vector3(-8, 0, 17)]
	var mid := Vector3.ZERO

	func _ready() -> void:
		var wood := TownPlaces._wood()
		var coat := WorldLook.material("plaster", 1.0, Color(0.42, 0.32, 0.5))
		var sack := WorldLook.material("plaster", 0.6, Color(0.85, 0.7, 0.45))
		var straw := ShopKit.clean(Color(0.9, 0.74, 0.32))
		var ink := ShopKit.clean(Color(0.08, 0.05, 0.04))
		ShopKit._block(self, Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12), wood)
		ShopKit._block(self, Vector3(0, 1.55, 0), Vector3(1.9, 0.09, 0.09), wood)
		ShopKit._round(self, Vector3(0, 1.3, 0), 0.2, 0.34, 0.85, coat, 9)
		for x: float in [-1.0, 1.0]:
			ShopKit._round(self, Vector3(x * 0.48, 1.55, 0), 0.1, 0.14, 0.65, coat, 8, Vector3(0, 0, PI * 0.5))
			ShopKit._round(self, Vector3(x * 0.95, 1.5, 0), 0.02, 0.1, 0.3, straw, 6, Vector3(0, 0, x * 1.9))
			TownPlaces._ball(self, Vector3(x * 0.08, 2.02, 0.19), Vector3(0.035, 0.035, 0.02), ink)
		TownPlaces._ball(self, Vector3(0, 1.98, 0), Vector3(0.21, 0.24, 0.21), sack)
		ShopKit._block(self, Vector3(0, 1.88, 0.2), Vector3(0.2, 0.02, 0.02), ink)
		ShopKit._round(self, Vector3(0, 2.15, 0), 0.42, 0.45, 0.04, straw, 14, Vector3(0.1, 0, 0.1))
		ShopKit._round(self, Vector3(0.02, 2.32, 0), 0.1, 0.24, 0.32, straw, 12, Vector3(0, 0, -0.1))
		TownPlaces._solid_round(self, Vector3(0, 1.0, 0), 0.25, 2.0)
		Clock.day_started.connect(func(_day: int) -> void: move())
		move()

	func move() -> void:
		position = mid + SPOTS[(Clock.day - 1) % SPOTS.size()]
		rotation.y = atan2(-position.x, -position.z)  # it looks at the town


## The lookout on the road to the goblins: nobody in it, just a bell and a sign.
static func goblin_post(t: Smalltowne, at: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.name = "GoblinPost"
	n.position = at
	n.rotation.y = rot_y
	t.add_child(n)
	t._keep_circles.append([Vector2(at.x, at.z), 6.0])
	var wood := _wood()
	var light := WorldLook.material("planks", 1.3, WOOD * 1.35)
	for x: float in [-1.3, 1.3]:
		for z: float in [-1.3, 1.3]:
			ShopKit._block(n, Vector3(x, 2.9, z), Vector3(0.24, 5.8, 0.24), wood, true)
		ShopKit._block(n, Vector3(x, 1.7, 0), Vector3(0.1, 3.8, 0.14), wood).rotation.x = 0.75
		ShopKit._block(n, Vector3(x, 4.3, 0), Vector3(0.1, 0.12, 2.6), wood)
	ShopKit._block(n, Vector3(0, 3.35, 0), Vector3(3.2, 0.16, 3.2), light, true)
	ShopKit._block(n, Vector3(0, 4.3, 1.3), Vector3(2.6, 0.12, 0.1), wood)
	for s: float in [-1.0, 1.0]:
		ShopKit._block(n, Vector3(0, 6.15, s * 0.9), Vector3(3.8, 0.1, 2.2), WorldLook.material("planks", 0.8, Color(0.5, 0.34, 0.26))).rotation.x = s * 0.5
	for y in 7:  # the ladder at the back
		ShopKit._block(n, Vector3(0, 0.4 + y * 0.45, -1.5), Vector3(0.6, 0.06, 0.06), wood)
	for x: float in [-0.32, 0.32]:
		ShopKit._block(n, Vector3(x, 1.7, -1.5), Vector3(0.08, 3.4, 0.08), wood)
	var brass := ShopKit.clean(Color(0.78, 0.58, 0.22))
	ShopKit._round(n, Vector3(0, 5.3, 0), 0.14, 0.32, 0.45, brass, 12)
	_ball(n, Vector3(0, 5.04, 0), Vector3.ONE * 0.07, brass)
	ShopKit._block(n, Vector3(0, 5.75, 0), Vector3(0.04, 0.5, 0.04), wood)
	ShopKit._block(n, Vector3(0, 2.3, 1.45), Vector3(2.9, 0.75, 0.1), light)
	var l := ShopKit.letters(n, "Goblins ahead", Vector3(0, 2.3, 1.52), 76, Color(1.0, 0.85, 0.6))
	l.outline_modulate = Color(0.3, 0.05, 0.03)
	var lantern := StreetLamp.new()
	lantern.style = StreetLamp.Style.WALL
	lantern.position = Vector3(1.3, 3.0, 1.65)
	n.add_child(lantern)
