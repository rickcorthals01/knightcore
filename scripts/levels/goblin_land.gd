class_name GoblinLand
extends RefCounted
## The shape of the Goblin Forest (GDD §33), from its map (docs/goblin_forest_map.png): where the paths,
## the river and the places are, and how high the ground is. Points are in metres from its north-west
## corner (x east, y south), like on the map. Works the same way as OrcLand.

const ORIGIN := Vector3(-540.0, 0.0, 47.0)  # its east side is Smalltowne's west side
const BOUNDS := Rect2(0.0, 0.0, 440.0, 340.0)
const STEP := 2.0
const EDGE := 40.0
const GRID := Rect2(-EDGE, -EDGE, 440.0 + EDGE * 2.0, 340.0 + EDGE * 2.0)
const NX := 261
const NY := 211

## The way in from Smalltowne and the way out to the orcs, on the border.
const TOWN_GATE := Vector2(440, 53)
const ORC_GATE := Vector2(0, 334)
const SWAMP_GATE := Vector2(260, 300)
const GAP := 6.0  # half as wide as the gap in the border at the two open gates

const MAIN := [Vector2(462, 31), Vector2(440, 53), Vector2(415, 60), Vector2(380, 82), Vector2(338, 100), Vector2(310, 122), Vector2(290, 138), Vector2(268, 154), Vector2(252, 165), Vector2(205, 180), Vector2(158, 196), Vector2(125, 222), Vector2(98, 248), Vector2(78, 268), Vector2(48, 296), Vector2(22, 318), Vector2(0, 334), Vector2(-20, 345)]
const NORTH := [Vector2(338, 100), Vector2(318, 74), Vector2(286, 54), Vector2(252, 44), Vector2(218, 46), Vector2(194, 54), Vector2(183, 62), Vector2(163, 78), Vector2(145, 93), Vector2(112, 108), Vector2(92, 110)]
const WEST := [Vector2(92, 110), Vector2(64, 130), Vector2(52, 176), Vector2(64, 216), Vector2(78, 262)]
const SOUTH := [Vector2(338, 100), Vector2(360, 130), Vector2(372, 170), Vector2(362, 212), Vector2(330, 242), Vector2(289, 250), Vector2(252, 262), Vector2(218, 274), Vector2(170, 278), Vector2(124, 274), Vector2(80, 266)]
const SWAMP := [Vector2(252, 262), Vector2(262, 296), Vector2(261, 318), Vector2(260, 340), Vector2(260, 360)]
const CAVE_TRAIL := [Vector2(92, 110), Vector2(84, 70), Vector2(96, 40), Vector2(100, 26)]
const HOLE_TRAIL := [Vector2(218, 274), Vector2(214, 250), Vector2(208, 226), Vector2(205, 196)]
const DUMP_TRAIL := [Vector2(362, 212), Vector2(384, 244), Vector2(390, 268)]
## [points, half the width]
const TRACKS := [[MAIN, 3.0], [NORTH, 1.7], [WEST, 1.7], [SOUTH, 1.7], [SWAMP, 1.7], [CAVE_TRAIL, 0.8], [HOLE_TRAIL, 0.8], [DUMP_TRAIL, 0.8]]

const RIVER := [Vector2(108, 12), Vector2(116, 34), Vector2(132, 60), Vector2(162, 78), Vector2(205, 90), Vector2(252, 102), Vector2(284, 124), Vector2(300, 160), Vector2(298, 205), Vector2(288, 248), Vector2(292, 290), Vector2(306, 348), Vector2(312, 380)]
const RIVER_DEEP := 2.1
const WATER := -0.75
const FORD := Vector2(289, 250)
const BRIDGE := Vector2(289, 138.5)
const GIANT := [Vector2(146, 92), Vector2(181, 63)]  # the fallen tree: roots, top

const TOWN := Vector2(205, 180)
const TOWN_R := 46.0
const TOWER := Vector2(80, 95)
const KNIGHTS := Vector2(380, 54)
const WAGON := Vector2(331, 112)
const MUSHROOMS := Vector2(230, 44)
const FALLS := Vector2(108, 12)
const BOARS := Vector2(372, 178)
const WOOD := Vector2(216, 279)
const WAR := Vector2(74, 269)
const DUMP := Vector2(393, 283)
## Clearings without trees: [middle, radius].
const CLEAR := [[KNIGHTS, 23.0], [BOARS, 23.0], [MUSHROOMS, 17.0], [TOWER, 21.0], [WOOD, 25.0], [WAR, 31.0], [DUMP, 18.0], [Vector2(106, 22), 13.0], [Vector2(99, 8), 14.0], [Vector2(119, 8), 11.0], [WAGON, 13.0], [SWAMP_GATE, 8.0], [BRIDGE, 13.0], [FORD, 13.0], [Vector2(163, 78), 13.0], [TOWN, TOWN_R + 7.0]]

static var ready := false  # (the fields can be asked)
static var _done := false
static var _lock := Mutex.new()
static var track := PackedFloat32Array()  # metres to the nearest path's edge (negative on it)
static var river := PackedFloat32Array()  # metres to the river's middle
static var mud := PackedFloat32Array()
static var dry := PackedFloat32Array()  # trampled and burnt, towards the orcs
static var ground := PackedFloat32Array()
static var noise: FastNoiseLite
const FAR := 40.0


# --- Where things are -------------------------------------------------------------------------------

static func to_map(world: Vector3) -> Vector2:
	return Vector2(world.x - ORIGIN.x, world.z - ORIGIN.z)


## A spot on the ground (world), `up` above it.
static func spot(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(ORIGIN.x + p.x, ORIGIN.y + height(p) + up, ORIGIN.z + p.y)


## The same without the ground's bumps: `up` above the zone's own level.
static func level(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(ORIGIN.x + p.x, ORIGIN.y + up, ORIGIN.z + p.y)


static func contains(world: Vector3, margin: float = 0.0) -> bool:
	return BOUNDS.grow(margin).has_point(to_map(world))


static func distance_to(world: Vector3) -> float:
	var p := to_map(world)
	return p.distance_to(p.clamp(BOUNDS.position, BOUNDS.end))


## How deep in the forest a point is, 0 to 1 (for the haze and the fireflies).
static func depth(world: Vector3) -> float:
	var p := to_map(world)
	if not BOUNDS.has_point(p):
		return 0.0
	var inside := minf(minf(p.x, BOUNDS.end.x - p.x), minf(p.y, BOUNDS.end.y - p.y))
	return smoothstep(0.0, 30.0, inside) * (1.0 - 0.45 * _open(p))


## 1 in the middle of the goblins' town, where the sun comes in.
static func _open(p: Vector2) -> float:
	return 1.0 - smoothstep(TOWN_R * 0.6, TOWN_R + 12.0, p.distance_to(TOWN))


## How high the ground is: exactly the land's mesh.
static func height(p: Vector2) -> float:
	if not ready:
		prepare()
	var g := (p - GRID.position) / STEP
	var i := clampi(floori(g.x), 0, NX - 2)
	var j := clampi(floori(g.y), 0, NY - 2)
	var fx := clampf(g.x - i, 0.0, 1.0)
	var fy := clampf(g.y - j, 0.0, 1.0)
	var k := j * NX + i
	var b := ground[k + 1]
	var c := ground[k + NX]
	if fx + fy <= 1.0:
		var a := ground[k]
		return a + (b - a) * fx + (c - a) * fy
	var d := ground[k + NX + 1]
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fy)


static func _at(field: PackedFloat32Array, p: Vector2) -> float:
	if not ready:
		prepare()
	var g := ((p - GRID.position) / STEP).clamp(Vector2.ZERO, Vector2(NX - 1.001, NY - 1.001))
	var k := int(g.y) * NX + int(g.x)
	var f := g - g.floor()
	return lerpf(lerpf(field[k], field[k + 1], f.x), lerpf(field[k + NX], field[k + NX + 1], f.x), f.y)


static func track_distance(p: Vector2) -> float:
	return _at(track, p)


static func river_distance(p: Vector2) -> float:
	return _at(river, p)


## Is there room for a tree or a rock of this size?
static func is_free(p: Vector2, room: float) -> bool:
	if track_distance(p) < room or river_distance(p) < room + 6.5:
		return false
	for c: Array in CLEAR:
		if p.distance_to(c[0]) < float(c[1]) + room * 0.5:
			return false
	return true


## Under the next zone's own land (Smalltowne, the Orc Camps, the Mud Swamps).
static func _elsewhere(p: Vector2) -> bool:
	var w := Vector2(ORIGIN.x + p.x, ORIGIN.z + p.y)
	return RoadRegion.TOWN.grow(-0.5).has_point(w) or Rect2(SwampLand.ORIGIN.x, SwampLand.ORIGIN.z, SwampLand.BOUNDS.size.x, SwampLand.BOUNDS.size.y).grow(-0.5).has_point(w) or Rect2(OrcLand.ORIGIN.x, OrcLand.ORIGIN.z, OrcLand.BOUNDS.size.x, OrcLand.BOUNDS.size.y).grow(-0.5).has_point(w)


# --- Working it out ---------------------------------------------------------------------------------

static func prepare() -> void:
	if _done:
		return
	_lock.lock()  # (the Mud Swamps may ask at the same time, from another thread)
	if not _done:
		_work_out()
		_done = true
	_lock.unlock()


static func _work_out() -> void:
	noise = FastNoiseLite.new()
	noise.seed = 3313
	noise.frequency = 0.016
	noise.fractal_octaves = 3
	for f: PackedFloat32Array in [track, river]:
		f.resize(NX * NY)
		f.fill(FAR)
	for f: PackedFloat32Array in [mud, dry, ground]:
		f.resize(NX * NY)
		f.fill(0.0)
	for t: Array in TRACKS:
		_stamp_line(track, t[0], t[1])
	_stamp_line(river, RIVER, 0.0)
	ready = true  # (from here the fields can be asked)
	var flat := PackedFloat32Array()  # 1 where the hills may be as high as they like
	flat.resize(NX * NY)
	flat.fill(1.0)
	for c: Array in CLEAR:
		var r: float = c[1]
		_stamp_spot(c[0], r * 1.6, func(k: int, d: float) -> void: flat[k] *= smoothstep(r * 0.85, r * 1.55, d))
	for j in NY:
		for i in NX:
			var p := GRID.position + Vector2(i, j) * STEP
			var k := j * NX + i
			ground[k] = -5.0 if _elsewhere(p) else _raw(p, track[k], river[k], flat[k])
	# The watchtower's hill. The path runs round its foot.
	_stamp_spot(TOWER, 24.0, func(k: int, d: float) -> void: ground[k] += 5.0 * (1.0 - smoothstep(8.5, 23.0, d)))
	for m: Array in [[TOWN, TOWN_R + 2.0, 0.75], [WAR, 27.0, 0.6], [BOARS, 18.0, 0.5], [WOOD, 18.0, 0.4], [DUMP, 15.0, 0.8], [KNIGHTS, 14.0, 0.35], [BRIDGE, 12.0, 0.4]]:
		var r: float = m[1]
		var much: float = m[2]
		_stamp_spot(m[0], r, func(k: int, d: float) -> void: mud[k] = maxf(mud[k], much * (1.0 - smoothstep(r * 0.7, r, d))))
	_stamp_spot(Vector2(10, 330), 120.0, func(k: int, d: float) -> void: dry[k] = 1.0 - smoothstep(35.0, 115.0, d))


## Calls `what` with (grid point, distance) for the grid points within `reach` of a place.
static func _stamp_spot(at: Vector2, reach: float, what: Callable) -> void:
	var lo := ((at - Vector2.ONE * reach - GRID.position) / STEP).floor().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
	var hi := ((at + Vector2.ONE * reach - GRID.position) / STEP).ceil().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
	for j in range(int(lo.y), int(hi.y) + 1):
		for i in range(int(lo.x), int(hi.x) + 1):
			var d := (GRID.position + Vector2(i, j) * STEP).distance_to(at)
			if d <= reach:
				what.call(j * NX + i, d)


## Writes how far each grid point is from a line.
static func _stamp_line(field: PackedFloat32Array, line: Array, half: float) -> void:
	for s in line.size() - 1:
		var a: Vector2 = line[s]
		var b: Vector2 = line[s + 1]
		var lo := ((a.min(b) - Vector2.ONE * 30.0 - GRID.position) / STEP).floor().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
		var hi := ((a.max(b) + Vector2.ONE * 30.0 - GRID.position) / STEP).ceil().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
		var along := b - a
		var long := along.length_squared()
		for j in range(int(lo.y), int(hi.y) + 1):
			for i in range(int(lo.x), int(hi.x) + 1):
				var p := GRID.position + Vector2(i, j) * STEP
				var d := p.distance_to(a + along * clampf((p - a).dot(along) / long, 0.0, 1.0)) - half
				var k := j * NX + i
				if d < field[k]:
					field[k] = d


static func _raw(p: Vector2, to_track: float, to_river: float, free: float) -> float:
	var inside := minf(minf(p.x, BOUNDS.end.x - p.x), minf(p.y, BOUNDS.end.y - p.y))
	var room := smoothstep(1.0, 15.0, to_track) * smoothstep(8.0, 20.0, to_river)
	var y := (5.5 * smoothstep(-0.2, 0.5, noise.get_noise_2d(p.x, p.y)) + 1.0 * noise.get_noise_2d(p.x * 4.0 + 900.0, p.y * 4.0)) * room * free
	# Little bumps, but none where it meets the next zone.
	y += 0.1 * noise.get_noise_2d(p.x * 8.0, p.y * 8.0 + 500.0) * smoothstep(0.0, 8.0, inside)
	# It climbs at the edges, except where a road or the river goes through.
	if p.x > BOUNDS.end.x - 24.0 and p.y < 98.0:
		y *= smoothstep(0.0, 16.0, BOUNDS.end.x - p.x)  # down to Smalltowne's own ground
	var rise := (1.0 - smoothstep(-4.0, 13.0, inside)) * 7.0 + (1.0 - smoothstep(-32.0, 2.0, inside)) * (7.0 + 6.0 * noise.get_noise_2d(p.x * 1.6 + 70.0, p.y * 1.6))
	if p.x > BOUNDS.end.x - 24.0 and p.y < 98.0:
		rise *= smoothstep(0.0, 9.0, BOUNDS.end.x - p.x)
	y += rise * smoothstep(1.5, 12.0, to_track) * maxf(smoothstep(7.0, 16.0, to_river), smoothstep(22.0, 34.0, -inside))
	# The river's bed; shallow at the stepping stones.
	var deep := lerpf(1.0, RIVER_DEEP, smoothstep(5.0, 15.0, p.distance_to(FORD)))
	y -= deep * (1.0 - smoothstep(2.6, 7.4, to_river + 0.6 * noise.get_noise_2d(p.x * 3.0, p.y * 3.0)))
	return y
