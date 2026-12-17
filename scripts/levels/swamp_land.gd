class_name SwampLand
extends RefCounted
## The shape of the Mud Swamps (GDD §33.2), from their map (docs/mud_swamps_map.png): where you can stand,
## where you can wade and where you sink. Points are in metres from the north-west corner (x east, y south).
## Works like GoblinLand, but there are no paths: one sheet of water lies over the whole zone, and the land
## sticks out of it (firm ground), lies just under it (mud) or drops away (deep water).

const ORIGIN := Vector3(-510.0, 0.0, 387.0)  # its north side is the Goblin Forest's south side
const BOUNDS := Rect2(0.0, 0.0, 460.0, 420.0)
const STEP := 2.0
const EDGE := 40.0
const GRID := Rect2(-EDGE, -EDGE, 460.0 + EDGE * 2.0, 420.0 + EDGE * 2.0)
const NX := 271
const NY := 251
const GATE := Vector2(230, 0)
const GAP := 6.0

const WATER := -0.75  # (the same as the goblins' river)
const DEEP := 2.8
## Deeper under water than this and you sink.
const SINK := 1.1

## [x, y, rx, ry]
const LAKES := [[150, 98, 44, 24], [304, 122, 38, 27], [104, 240, 46, 34], [338, 238, 44, 36], [235, 374, 46, 33], [420, 336, 26, 34], [52, 350, 30, 26]]
const STREAMS := [
	[Vector2(276, -6), Vector2(284, 30), Vector2(292, 66), Vector2(302, 104)], [Vector2(281, 22), Vector2(250, 58), Vector2(212, 78), Vector2(172, 92)],
	[Vector2(138, 112), Vector2(112, 146), Vector2(106, 180), Vector2(104, 216)], [Vector2(314, 140), Vector2(336, 168), Vector2(338, 208)],
	[Vector2(128, 262), Vector2(150, 286), Vector2(172, 320), Vector2(204, 352)], [Vector2(330, 266), Vector2(312, 296), Vector2(292, 326), Vector2(268, 354)],
	[Vector2(142, 236), Vector2(186, 228), Vector2(238, 244), Vector2(300, 238)], [Vector2(366, 250), Vector2(398, 284), Vector2(414, 312)],
	[Vector2(84, 266), Vector2(62, 300), Vector2(54, 330)]]
const STREAM_HALF := 6.0
## Where you can wade through (the herons stand there): [x, y, radius]
const FORDS := [[216, 77, 11], [288, 50, 10], [108, 172, 10], [336, 180, 10], [186, 229, 11], [296, 320, 10], [400, 286, 9], [62, 298, 9]]
const FIRM := [[230, 8, 19], [206, 30, 15], [182, 52, 13], [238, 100, 15], [206, 122, 24], [60, 62, 26], [100, 48, 13], [32, 110, 14], [74, 152, 30], [40, 190, 14], [340, 40, 20], [394, 72, 30], [430, 116, 14], [384, 150, 27],
	[426, 190, 14], [262, 168, 15], [226, 186, 13], [172, 176, 15], [160, 206, 10], [292, 196, 12], [214, 268, 16], [252, 280, 14], [184, 282, 11], [234, 316, 20], [276, 296, 10], [34, 262, 17], [100, 306, 15], [112, 356, 19], [160, 384, 14],
	[92, 396, 14], [366, 304, 15], [344, 346, 19], [388, 384, 24], [310, 392, 13], [424, 244, 15], [20, 300, 9], [446, 30, 12], [18, 28, 12], [264, 60, 8], [142, 60, 10], [330, 88, 8]]

const TREE := Vector2(206, 122)
const RIBS := Vector2(74, 152)
const ROCK := Vector2(384, 150)
const HOLLOW := Vector2(234, 316)
const HUT := Vector2(235, 377)
const HUT_R := 13.0
const ROOTS := [Vector2(234, 330), Vector2(229, 344), Vector2(238, 353), Vector2(233, 366)]
const DAM := Vector2(150, 286)
const DAM_WAY := Vector2(0.8, -0.6)
const DAM_HALF := 9.5
const TURTLE := Vector2(247, 245)
## Where the turtle lies on its other days: out in the crocodiles' lake.
const TURTLE_AWAY := Vector2(345, 232)
const FROGS := Vector2(60, 62)
const WALLOW := Vector2(394, 72)
const LEECHES := Vector2(140, 340)
const NEST := Vector2(388, 384)
const SNAKES := Vector2(428, 214)
const CROCS := Vector2(338, 240)
## No trees here: [middle, radius]
const CLEAR := [[RIBS, 25.0], [ROCK, 21.0], [TREE, 21.0], [Vector2(224, 112), 14.0], [NEST, 9.0], [WALLOW, 16.0], [FROGS, 14.0], [HUT, 17.0], [HOLLOW, 21.0], [Vector2(230, 8), 15.0], [DAM, 11.0], [TURTLE, 14.0], [LEECHES, 13.0]]

static var ready := false
static var ground := PackedFloat32Array()
static var firm := PackedFloat32Array()  # 0 to 1
static var deep := PackedFloat32Array()  # metres to deep water (negative in it), without the places you can cross
static var dark := PackedFloat32Array()  # bare dark mud, 0 to 1
static var noise: FastNoiseLite
static var _lock := Mutex.new()


# --- Where things are -------------------------------------------------------------------------------

static func to_map(world: Vector3) -> Vector2:
	return Vector2(world.x - ORIGIN.x, world.z - ORIGIN.z)


static func spot(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(ORIGIN.x + p.x, ORIGIN.y + height(p) + up, ORIGIN.z + p.y)


## On the ground, or floating where the water is deep (for things that swim).
static func afloat(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(ORIGIN.x + p.x, ORIGIN.y + maxf(height(p), WATER - SWIM) + up, ORIGIN.z + p.y)


## `up` above the zone's own level (the water lies at WATER).
static func level(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(ORIGIN.x + p.x, ORIGIN.y + up, ORIGIN.z + p.y)


const SWIM := 0.45  # how far down swimmers' feet are


static func contains(world: Vector3, margin: float = 0.0) -> bool:
	return BOUNDS.grow(margin).has_point(to_map(world))


static func distance_to(world: Vector3) -> float:
	var p := to_map(world)
	return p.distance_to(p.clamp(BOUNDS.position, BOUNDS.end))


## How far into the swamps a point is, 0 to 1 (for the mist).
static func depth(world: Vector3) -> float:
	var p := to_map(world)
	if not BOUNDS.has_point(p):
		return 0.0
	return smoothstep(0.0, 30.0, minf(minf(p.x, BOUNDS.end.x - p.x), minf(p.y, BOUNDS.end.y - p.y)))


## How purple and dark it is: 0 in the north, 1 in the south.
static func purple(p: Vector2) -> float:
	return smoothstep(195.0, 290.0, p.y)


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


## How deep the water is (negative: that far above it).
static func water_depth(p: Vector2) -> float:
	return WATER - height(p)


static func _at(field: PackedFloat32Array, p: Vector2) -> float:
	if not ready:
		prepare()
	var g := ((p - GRID.position) / STEP).clamp(Vector2.ZERO, Vector2(NX - 1.001, NY - 1.001))
	var k := int(g.y) * NX + int(g.x)
	var f := g - g.floor()
	return lerpf(lerpf(field[k], field[k + 1], f.x), lerpf(field[k + NX], field[k + NX + 1], f.x), f.y)


static func is_free(p: Vector2, room: float) -> bool:
	if water_depth(p) > 0.35:
		return false
	for c: Array in CLEAR:
		if p.distance_to(c[0]) < float(c[1]) + room * 0.5:
			return false
	for f: Array in FORDS:
		if p.distance_to(Vector2(f[0], f[1])) < float(f[2]) * 0.7 + room:
			return false
	return line_distance(ROOTS, p) > room + 2.0


static func line_distance(line: Array, p: Vector2) -> float:
	var best := 1e9
	for s in line.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[s], line[s + 1])))
	return best


## Under the next zone's own land (the Goblin Forest, the Orc Camps).
static func _elsewhere(p: Vector2) -> bool:
	var w := Vector2(ORIGIN.x + p.x, ORIGIN.z + p.y)
	if Rect2(GoblinLand.ORIGIN.x, GoblinLand.ORIGIN.z, GoblinLand.BOUNDS.size.x, GoblinLand.BOUNDS.size.y).grow(-0.5).has_point(w):
		return true
	return w.x < (ORIGIN.x + OrcLand.ORIGIN.x + OrcLand.BOUNDS.end.x) * 0.5 and w.y < OrcLand.ORIGIN.z + OrcLand.BOUNDS.end.y


# --- Working it out ---------------------------------------------------------------------------------

static func prepare() -> void:
	_lock.lock()
	if not ready:
		_work_out()
	_lock.unlock()


static func _work_out() -> void:
	GoblinLand.prepare()
	noise = FastNoiseLite.new()
	noise.seed = 3323
	noise.frequency = 0.03
	noise.fractal_octaves = 3
	var ford := PackedFloat32Array()
	for f: PackedFloat32Array in [ground, firm, deep, dark, ford]:
		f.resize(NX * NY)
		f.fill(0.0)
	deep.fill(30.0)
	for l: Array in LAKES:
		var mid := Vector2(l[0], l[1])
		var r := Vector2(l[2], l[3])
		_stamp(mid - r * 1.5, mid + r * 1.5, func(k: int, p: Vector2) -> void:
			deep[k] = minf(deep[k], (((p - mid) / r).length() - 1.0) * minf(r.x, r.y) + 2.5 * noise.get_noise_2d(p.x * 1.4, p.y * 1.4)))
	for line: Array in STREAMS:
		for s in line.size() - 1:
			var a: Vector2 = line[s]
			var b: Vector2 = line[s + 1]
			_stamp(a.min(b) - Vector2.ONE * 18.0, a.max(b) + Vector2.ONE * 18.0, func(k: int, p: Vector2) -> void:
				deep[k] = minf(deep[k], p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - STREAM_HALF + 1.6 * noise.get_noise_2d(p.x * 2.0, p.y * 2.0)))
	for f: Array in FIRM:
		_stamp_spot(firm, Vector2(f[0], f[1]), f[2], 3.0, 2.5)
	for f: Array in FORDS:
		_stamp_spot(ford, Vector2(f[0], f[1]), f[2], 3.0, 1.0)
	for m: Array in [[WALLOW, 11.0], [LEECHES, 14.0], [HOLLOW, 13.0], [FROGS, 8.0]]:
		_stamp_spot(dark, m[0], m[1], 4.0, 1.0)
	for j in NY:
		for i in NX:
			var k := j * NX + i
			var p := GRID.position + Vector2(i, j) * STEP
			ground[k] = -7.0 if _elsewhere(p) else _raw(p, firm[k], deep[k], ford[k], dark[k])
	ready = true


static func _stamp(from: Vector2, to: Vector2, what: Callable) -> void:
	var lo := ((from - GRID.position) / STEP).floor().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
	var hi := ((to - GRID.position) / STEP).ceil().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
	for j in range(int(lo.y), int(hi.y) + 1):
		for i in range(int(lo.x), int(hi.x) + 1):
			what.call(j * NX + i, GRID.position + Vector2(i, j) * STEP)


## A soft round patch: 1 inside, 0 outside.
static func _stamp_spot(field: PackedFloat32Array, at: Vector2, r: float, soft_in: float, soft_out: float) -> void:
	_stamp(at - Vector2.ONE * (r + 5.0), at + Vector2.ONE * (r + 5.0), func(k: int, p: Vector2) -> void:
		field[k] = maxf(field[k], 1.0 - smoothstep(r - soft_in, r + soft_out, p.distance_to(at) + 2.0 * noise.get_noise_2d(p.x * 2.5, p.y * 2.5))))


static func _raw(p: Vector2, is_firm: float, to_deep: float, is_ford: float, is_dark: float) -> float:
	# Mud, half of it just under the water.
	var y := WATER + 0.06 + 0.75 * noise.get_noise_2d(p.x, p.y) + 0.1 * noise.get_noise_2d(p.x * 6.0, p.y * 6.0)
	y = lerpf(y, WATER - DEEP, 1.0 - smoothstep(-3.5, 1.2, to_deep))
	y = lerpf(y, WATER - 0.32, is_ford)
	y = lerpf(y, WATER + 0.95 + 1.1 * noise.get_noise_2d(p.x * 0.8 + 300.0, p.y * 0.8), is_firm)
	y = lerpf(y, WATER - 0.22, is_dark)
	# The dam, the roots to the hut and the hut's island.
	var dam := Vector2((p - DAM).dot(DAM_WAY), (p - DAM).dot(DAM_WAY.orthogonal()))
	y = lerpf(y, maxf(y, WATER + 0.55), (1.0 - smoothstep(1.6, 4.2, absf(dam.y))) * (1.0 - smoothstep(DAM_HALF, DAM_HALF + 4.0, absf(dam.x))))
	y = lerpf(y, maxf(y, WATER - 0.28), 1.0 - smoothstep(1.7, 4.0, line_distance(ROOTS, p)))
	y = lerpf(y, WATER + 1.0, 1.0 - smoothstep(HUT_R - 4.5, HUT_R, p.distance_to(HUT)))
	# Banks with thick trees all round; open at the way in and where the river comes in.
	var inside := minf(minf(p.x, BOUNDS.end.x - p.x), minf(p.y, BOUNDS.end.y - p.y))
	var rise := (1.0 - smoothstep(-3.0, 13.0, inside)) * 3.5 + (1.0 - smoothstep(-32.0, 0.0, inside)) * 6.0
	var gate := smoothstep(5.0, 16.0, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(230, -40), Vector2(230, 24))))
	var river := smoothstep(7.0, 16.0, p.distance_to(Geometry2D.get_closest_point_to_segment(p, STREAMS[0][0], STREAMS[0][1])))
	y += rise * minf(gate, river)
	# The north side starts as high as the Goblin Forest ends.
	if p.y < 24.0:
		var edge := GoblinLand.height(Vector2(p.x + ORIGIN.x - GoblinLand.ORIGIN.x, GoblinLand.BOUNDS.end.y))
		y = lerpf(edge, y, smoothstep(0.0, 24.0, p.y))
	return y
