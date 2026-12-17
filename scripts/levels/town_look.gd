class_name TownLook
extends Node3D
## Smalltowne's version of the smooth style (GDD §30): warm, light and safe. Cobbled streets, dirt
## paths, plaster houses with timber and crooked roofs, lanterns, flowers, and clear starry nights.
## Smalltowne still decides where everything is; this only says what it looks like.

## What each plain colour of the old grey-box becomes: [texture, metres per tile, tint].
const CLOTHES := {
	Smalltowne.PAVEMENT: ["cobble", 2.2, Color(1.0, 0.93, 0.8)],
	Smalltowne.STONE: ["rock", 1.8, Color(1.0, 0.98, 0.92)],
	Smalltowne.ASPHALT: ["cobble", 3.3, Color(1.0, 0.86, 0.66)],
	Smalltowne.DIRT: ["dirt", 3.6, Color(1, 1, 1)],
	Smalltowne.GRASS: ["grass", 4.5, Color(1, 1, 1)],
}
const TIMBER := Color(0.42, 0.27, 0.17)
const HEDGE := Color(0.22, 0.4, 0.2)

## Roofs: how tall each is, the tint of its shingles, and the tint of its walls.
const HOUSES := {
	"Tavern": [5.8, Color(0.62, 0.38, 0.26), Color(0.95, 0.84, 0.66)],
	"JobCenter": [5.0, Color(0.36, 0.46, 0.56), Color(0.85, 0.88, 0.88)],
	"RosieCottage": [4.2, Color(0.74, 0.36, 0.4), Color(1.0, 0.92, 0.86)],
	"GasShop": [4.2, Color(0.7, 0.32, 0.24), Color(0.95, 0.92, 0.84)],
	"Globbys": [4.6, Color(0.36, 0.46, 0.34), Color(0.72, 0.78, 0.6)],
	"Barn": [5.2, Color(0.5, 0.4, 0.34), Color(0.72, 0.3, 0.22)],
	"HomeVex": [4.4, Color(0.42, 0.34, 0.5), Color(0.8, 0.74, 0.84)],
	"HomeSisters": [4.6, Color(0.36, 0.48, 0.62), Color(0.96, 0.9, 0.78)],
	"HomeDaisy": [4.4, Color(0.5, 0.6, 0.34), Color(1.0, 0.93, 0.72)],
	"HomeMerchant": [4.4, Color(0.74, 0.5, 0.26), Color(0.97, 0.86, 0.7)],
	"HomePark": [4.2, Color(0.56, 0.4, 0.6), Color(0.96, 0.92, 0.88)],
	"HomeGranny": [4.4, Color(0.72, 0.36, 0.28), Color(0.98, 0.88, 0.8)],
	"HomeGerald": [4.0, Color(0.46, 0.54, 0.36), Color(0.88, 0.86, 0.74)],
	"HomeFarmer": [4.4, Color(0.38, 0.48, 0.6), Color(0.96, 0.88, 0.68)],
	"HomeCurtains": [4.6, Color(0.42, 0.34, 0.32), Color(0.78, 0.74, 0.7)],
	"BreederHouse": [4.2, Color(0.6, 0.4, 0.28), Color(0.95, 0.9, 0.74)],
}

## The safe mood fades out between these distances from the fountain.
const SAFE_NEAR := 95.0
const SAFE_FAR := 190.0

var _rng := RandomNumberGenerator.new()


## The smooth material for a grey-box colour: the ones above, wood for browns, plaster for the rest.
static func clothes(color: Color) -> StandardMaterial3D:
	if CLOTHES.has(color):
		var c: Array = CLOTHES[color]
		return WorldLook.material(c[0], c[1], c[2], true)
	var brown := color.h > 0.03 and color.h < 0.13 and color.s > 0.3 and color.v < 0.75
	if brown:
		return WorldLook.material("planks", 1.6, _lift(color, 1.35), true)
	if color.h > 0.2 and color.h < 0.45 and color.s > 0.3:
		return WorldLook.material("hedge", 1.6, _lift(color, 1.9), true)
	return WorldLook.material("plaster", 3.0, _lift(color, 1.12), true)


## The textures are a bit darker than plain white: make up for it.
static func _lift(c: Color, by: float) -> Color:
	return Color(minf(c.r * by, 1.0), minf(c.g * by, 1.0), minf(c.b * by, 1.0))


# --- Houses ---

static func wall_color(house: String, color: Color) -> Color:
	return HOUSES[house][2] if HOUSES.has(house) else color


## Timber, windows and a crooked roof on a finished _building.
static func dress_house(b: Node3D, size: Vector2, height: float, door: float, door_width: float) -> void:
	var h: Array = HOUSES.get(String(b.name), [4.5, Color(0.6, 0.4, 0.3), Color(0.95, 0.88, 0.75)])
	var wood := WorldLook.material("planks", 1.3, TIMBER)
	var barn := b.name == &"Barn"
	var wall := WorldLook.material("planks" if barn else "plaster", 3.0, h[2])
	var top := 0.15 + height
	WorldLook.crooked_roof(b, size, top + 0.3, h[0], WorldLook.uv_material("shingles", h[1]), wall, wood, hash(String(b.name)))
	var hw := size.x * 0.5
	var hd := size.y * 0.5
	var stone := WorldLook.material("rock", 1.8, Color(0.95, 0.9, 0.82))
	# A stone foot, timber at the corners and round the top.
	for side: float in [-1.0, 1.0]:
		WorldLook.mesh(b, WorldLook.slab(Vector3(0.14, 0.7, size.y + 0.2)), Vector3(side * (hw + 0.03), 0.35, 0), stone)
		WorldLook.mesh(b, WorldLook.slab(Vector3(0.12, 0.26, size.y + 0.1)), Vector3(side * (hw + 0.02), top - 0.12, 0), wood)
		for z: float in [-hd, hd]:
			WorldLook.mesh(b, WorldLook.slab(Vector3(0.34, height, 0.34)), Vector3(side * (hw - 0.08), 0.15 + height * 0.5, z * (1.0 - 0.08 / hd)), wood)
		# Posts along the sides, with a window between them.
		var posts := maxi(2, roundi(size.y / 3.6))
		for i in range(1, posts):
			WorldLook.mesh(b, WorldLook.slab(Vector3(0.1, height, 0.22)), Vector3(side * (hw + 0.02), 0.15 + height * 0.5, -hd + size.y * i / posts), wood)
		if not barn:
			for i in posts:
				var z := -hd + size.y * (i + 0.5) / posts
				for floor_y: float in ([1.9, 5.3] if height > 6.0 else [1.9]):
					WorldLook.window(b, Vector3(side * (hw + 0.03), floor_y, z), -side * PI * 0.5, 0.95, wood)
	WorldLook.mesh(b, WorldLook.slab(Vector3(size.x + 0.1, 0.7, 0.14)), Vector3(0, 0.35, -hd - 0.03), stone)
	for z: float in [-1.0, 1.0]:
		WorldLook.mesh(b, WorldLook.slab(Vector3(size.x + 0.1, 0.26, 0.12)), Vector3(0, top - 0.12, z * (hd + 0.02)), wood)
		WorldLook.mesh(b, WorldLook.slab(Vector3(0.24, h[0] * 0.8, 0.1)), Vector3(0, top + h[0] * 0.4, z * (hd + 0.02)), wood)  # up the gable
	# The front: a stone foot either side of the door, and the door's own frame.
	var gap := door_width * 0.5 + 0.12
	for part: Array in ([[-hw, door - gap], [door + gap, hw]] if door_width > 0.0 else [[-hw, hw]]):
		WorldLook.mesh(b, WorldLook.slab(Vector3(part[1] - part[0], 0.7, 0.14)), Vector3((part[0] + part[1]) * 0.5, 0.35, hd + 0.03), stone)
	if door_width > 0.0:
		for side: float in [-1.0, 1.0]:
			WorldLook.mesh(b, WorldLook.slab(Vector3(0.24, 2.75, 0.2)), Vector3(door + side * (door_width * 0.5 + 0.1), 1.5, hd + 0.05), wood)
		WorldLook.mesh(b, WorldLook.slab(Vector3(door_width + 0.7, 0.26, 0.24)), Vector3(door, 2.87, hd + 0.06), wood)
		# A lantern by the door.
		var lantern := StreetLamp.new()
		lantern.style = StreetLamp.Style.WALL
		lantern.position = Vector3(door + door_width * 0.5 + 0.55, 2.35, hd + 0.3)
		b.add_child(lantern)
	if barn:
		return
	for side: float in [-1.0, 1.0]:
		var x := side * (hw - 1.35)
		if absf(x - door) > door_width * 0.5 + 1.0:
			WorldLook.window(b, Vector3(x, 1.9, hd + 0.03), PI, 0.95, wood)
			if height > 6.0:
				WorldLook.window(b, Vector3(x, 5.3, hd + 0.03), PI, 0.95, wood)
		# In the gable, left and right of the middle post.
		WorldLook.window(b, Vector3(side * 0.95, top + 1.05, hd), PI, 0.8, wood)
		WorldLook.window(b, Vector3(side * 0.95, top + 1.05, -hd), 0.0, 0.8, wood)
	if height > 6.0:
		# Two floors: a beam between them, and slanted timber upstairs.
		for z: float in [-1.0, 1.0]:
			WorldLook.mesh(b, WorldLook.slab(Vector3(size.x + 0.1, 0.28, 0.12)), Vector3(0, 3.75, z * (hd + 0.02)), wood)
			for side: float in [-1.0, 1.0]:
				WorldLook.mesh(b, WorldLook.slab(Vector3(0.22, 3.1, 0.1)), Vector3(side * hw * 0.42, 5.4, z * (hd + 0.02)), wood)
				WorldLook.mesh(b, WorldLook.slab(Vector3(0.2, 3.7, 0.08)), Vector3(side * hw * 0.25, 5.4, z * (hd + 0.02)), wood, Vector3(0, 0, side * 0.5))
				WorldLook.mesh(b, WorldLook.slab(Vector3(0.12, 0.28, size.y + 0.1)), Vector3(side * (hw + 0.02), 3.75, 0), wood)
		WorldLook.window(b, Vector3(0, 5.3, hd + 0.03), PI, 1.1, wood)


# --- The ground and what grows on it ---

## One ground for the whole town, with every road and yard drawn on it. roads: [a, b, width, dirt?].
func ground(roads: Array, bounds: Rect2) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = bounds.size
	plane.center_offset = Vector3(bounds.get_center().x, 0.018, bounds.get_center().y)
	mi.mesh = plane
	mi.material_override = WorldLook.ground_material(roads, Color(1.9, 1.65, 0.95), Color(1.15, 0.95, 0.72))
	add_child(mi)


## Grass tufts and flowers: thick along the roads and round the houses, never on them.
## ok(p, room): is there `room` metres free round this spot (x, z)?
func plants(roads: Array, houses: Array, ok: Callable) -> void:
	_rng.seed = 77
	var tufts: Dictionary = {}
	var flowers: Dictionary = {}
	var put := func(into: Dictionary, p: Vector2, size: float) -> void:
		var key := Vector2i(floori(p.x / 24.0), floori(p.y / 24.0))
		if not into.has(key):
			into[key] = []
		into[key].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size * _rng.randf_range(0.7, 1.1), size)), Vector3(p.x, 0.0, p.y)))
	for r: Array in roads:
		var a: Vector2 = r[0]
		var d: Vector2 = r[1] - a
		if d.length() < 8.0:
			continue
		var side := d.normalized().orthogonal()
		for i in int(d.length() * 2.6):
			var out: float = r[2] * 0.5 + 0.55 + absf(_rng.randfn(0.0, 1.6))
			var p := a + d * _rng.randf() + side * out * (1.0 if _rng.randf() < 0.5 else -1.0)
			if ok.call(p, 0.5):
				put.call(flowers if _rng.randf() < 0.1 else tufts, p, _rng.randf_range(0.35, 0.75))
	for h: Node3D in houses:
		var size: Vector2 = h.get_meta("size")
		for i in int((size.x + size.y) * 3.0):
			var across := _rng.randf() < 0.5
			var s := 1.0 if _rng.randf() < 0.5 else -1.0
			var l := Vector3(_rng.randf_range(-0.5, 0.5) * size.x, 0, s * (size.y * 0.5 + _rng.randf_range(0.35, 1.1))) if across else \
				Vector3(s * (size.x * 0.5 + _rng.randf_range(0.35, 1.1)), 0, _rng.randf_range(-0.5, 0.5) * size.y)
			if across and s > 0.0:
				l.z += h.get_meta("porch", 0.0)  # in front of the porch, not through it
			var g := h.global_transform * l
			if ok.call(Vector2(g.x, g.z), 0.2):
				put.call(flowers if _rng.randf() < 0.4 else tufts, Vector2(g.x, g.z), _rng.randf_range(0.4, 0.8))
	var colors := [Color(1.0, 0.85, 0.55), Color(1.0, 1.0, 1.0), Color(1.0, 0.72, 0.8), Color(0.85, 0.8, 1.0)]
	for key: Vector2i in tufts:
		WorldLook.many(self, WorldLook.tuft_mesh(), tufts[key], WorldLook.leaf_material(Color(0.85, 0.95, 0.7), 0.0, "tuft"), false, 70.0)
	for key: Vector2i in flowers:
		WorldLook.many(self, WorldLook.tuft_mesh(), flowers[key], WorldLook.leaf_material(colors[posmod(key.x + key.y * 3, 4)], 0.0, "flowers"), false, 70.0)


## A raised bed full of flowers (x, z size).
func flower_bed(at: Vector3, size: Vector2) -> void:
	WorldLook.mesh(self, WorldLook.slab(Vector3(size.x, 0.3, size.y)), at + Vector3(0, 0.15, 0), WorldLook.material("dirt", 2.0))
	var wood := WorldLook.material("planks", 1.3, TIMBER)
	for s: float in [-1.0, 1.0]:
		WorldLook.mesh(self, WorldLook.slab(Vector3(size.x + 0.2, 0.38, 0.12)), at + Vector3(0, 0.19, s * size.y * 0.5), wood)
		WorldLook.mesh(self, WorldLook.slab(Vector3(0.12, 0.38, size.y)), at + Vector3(s * size.x * 0.5, 0.19, 0), wood)
	for tint: Color in [Color(1.0, 0.72, 0.8), Color(1.0, 0.85, 0.55), Color.WHITE]:
		var spots: Array = []
		for i in 9:
			spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.4, 0.6)), at + Vector3(_rng.randf_range(-0.45, 0.45) * size.x, 0.28, _rng.randf_range(-0.4, 0.4) * size.y)))
		WorldLook.many(self, WorldLook.tuft_mesh(), spots, WorldLook.leaf_material(tint, 0.0, "flowers"), false, 70.0)


func forest(trees: Array, park: Array) -> void:
	var bark := WorldLook.material("bark", 2.6, Color(1.75, 1.5, 1.2))
	WorldLook.plant(self, trees, bark, [WorldLook.leaf_material(Color(1.1, 1.35, 0.85)), WorldLook.leaf_material(Color(1.25, 1.35, 0.75)), WorldLook.leaf_material(Color(0.95, 1.25, 0.9))])
	# The park's trees are in blossom.
	WorldLook.plant(self, park, bark, [WorldLook.leaf_material(Color(2.6, 1.15, 2.5))])


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		DayNight.safe = 1.0 - smoothstep(SAFE_NEAR, SAFE_FAR, Vector2(cam.global_position.x, cam.global_position.z).length())


func _exit_tree() -> void:
	DayNight.safe = 0.0
