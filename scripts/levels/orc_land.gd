class_name OrcLand
extends RefCounted
## The lie of the land in the Orc Camps (GDD §33.1, docs/orc_camp_map.png): where the roads, the
## ditch, the trenches and the craters are, and how high the ground is. OrcCamp builds on it.
##
## Places are in metres from the zone's north-west corner, like on the map: x east, y south.
## Everything is worked out once on a grid (prepare(), a moment's work, safe in a thread); the land's
## mesh uses the same grid, so spot() lies exactly on it.

const ORIGIN := Vector3(-1000.0, 0.0, 343.0)  # its road meets the Goblin Forest's (GDD §33)
const BOUNDS := Rect2(0.0, 0.0, 460.0, 380.0)
const STEP := 2.0
const EDGE := 40.0  # the land goes on this far past the border, up into the hills
const GRID := Rect2(-EDGE, -EDGE, 460.0 + EDGE * 2.0, 380.0 + EDGE * 2.0)
const NX := 271  # grid points: GRID.size / STEP + 1
const NY := 231

const MAIN := [Vector2(502, 22), Vector2(470, 34), Vector2(440, 46), Vector2(408, 66), Vector2(372, 92), Vector2(338, 120), Vector2(308, 144), Vector2(276, 164), Vector2(244, 182), Vector2(206, 204), Vector2(166, 228), Vector2(132, 252), Vector2(104, 276), Vector2(78, 300)]
const NORTH := [Vector2(372, 92), Vector2(350, 62), Vector2(318, 44), Vector2(288, 40), Vector2(250, 42), Vector2(212, 50), Vector2(170, 62), Vector2(130, 82), Vector2(96, 106), Vector2(72, 142), Vector2(66, 184), Vector2(76, 226), Vector2(104, 276)]
const SOUTH := [Vector2(338, 120), Vector2(372, 148), Vector2(396, 186), Vector2(402, 230), Vector2(392, 276), Vector2(360, 308), Vector2(318, 322), Vector2(272, 324), Vector2(224, 326), Vector2(178, 338), Vector2(148, 318), Vector2(104, 276)]
const ALTAR_TRAIL := [Vector2(96, 106), Vector2(70, 84), Vector2(52, 62), Vector2(42, 48)]
const BREACH_TRAIL := [Vector2(250, 42), Vector2(238, 84), Vector2(222, 118), Vector2(214, 146), Vector2(212, 162)]
const PRISON_TRAIL := [Vector2(272, 324), Vector2(300, 300), Vector2(322, 278)]
const DRAIN_TRAIL := [Vector2(224, 326), Vector2(222, 296), Vector2(208, 270), Vector2(200, 254), Vector2(200, 240)]
## [points, half the width]
const TRACKS := [[MAIN, 3.4], [NORTH, 2.0], [SOUTH, 2.0], [ALTAR_TRAIL, 0.8], [BREACH_TRAIL, 0.8], [PRISON_TRAIL, 0.8], [DRAIN_TRAIL, 0.8]]
const DITCH := [Vector2(308, -40), Vector2(304, -8), Vector2(298, 26), Vector2(284, 62), Vector2(282, 100), Vector2(294, 136), Vector2(304, 172), Vector2(296, 210), Vector2(274, 246), Vector2(254, 284), Vector2(248, 324), Vector2(240, 390), Vector2(236, 420)]
const DITCH_DEEP := 4.5
const DITCH_WATER := -3.5

const FORT := Vector2(200, 200)
const WALLS := [
	[Vector2(260, 163), Vector2(248, 146), Vector2(228, 140)],
	[Vector2(203, 149), Vector2(184, 138), Vector2(160, 152), Vector2(146, 172), Vector2(134, 196), Vector2(139, 222)],
	[Vector2(154, 242), Vector2(170, 246), Vector2(184, 260), Vector2(194, 257)],
	[Vector2(208, 253), Vector2(232, 258), Vector2(246, 236), Vector2(262, 222), Vector2(267, 190)],
]
## Trenches: from, to, how many bends.
const TRENCHES := [[Vector2(384, 26), Vector2(396, 62), 4], [Vector2(412, 80), Vector2(436, 128), 5], [Vector2(316, 66), Vector2(328, 104), 4], [Vector2(354, 140), Vector2(346, 184), 5]]
const TRENCH_DEEP := 1.7

const CATAPULTS := Vector2(216, 32)
const SKULLS := Vector2(66, 311)
const PARTY := Vector2(386, 306)
const VILLAGE := Vector2(112, 94)
const ALTAR := Vector2(40, 42)
const BEASTS := [Vector2(46, 158), Vector2(42, 186)]
const PRISON := Vector2(326, 258)
const MUD_RING := Vector2(184, 316)
const MUD_R := 11.0
const BATTLE := Vector2(362, 100)
## Raised ground: [middle, flat within, level with the land past, height].
const HILLS := [[CATAPULTS, 17.0, 48.0, 6.0], [SKULLS, 17.0, 52.0, 9.0], [FORT, 72.0, 90.0, 1.5]]
## Level ground: [middle, radius].
const FLATS := [[FORT, 74.0], [CATAPULTS, 18.0], [SKULLS, 18.0], [PARTY, 23.0], [VILLAGE, 27.0], [ALTAR, 12.0], [Vector2(46, 158), 13.0], [Vector2(42, 186), 13.0], [PRISON, 19.0], [MUD_RING, 21.0], [BATTLE, 34.0]]

## Craters: [middle, radius, water in it?]. The ones in no man's land; prepare() adds the rest.
const BATTLE_CRATERS := [[Vector2(358, 78), 5.0, true], [Vector2(346, 47), 4.4, false], [Vector2(387, 106), 7.0, true], [Vector2(376, 127), 4.4, false], [Vector2(396, 142), 5.4, true], [Vector2(354, 103), 3.8, false], [Vector2(401, 46), 4.2, false], [Vector2(378, 172), 5.0, false], [Vector2(418, 150), 6.0, true], [Vector2(330, 190), 5.4, true], [Vector2(424, 102), 4.0, false], [Vector2(322, 20), 5.0, true], [Vector2(362, 26), 4.4, false]]

static var craters: Array = []
## Wide shallow pools of pale water: [middle, radius].
static var pools: Array = []
static var ready := false
static var track := PackedFloat32Array()  # metres to the nearest path's edge (negative on it)
static var ditch := PackedFloat32Array()  # metres to the ditch's middle
static var trench := PackedFloat32Array()
static var mud := PackedFloat32Array()
static var green := PackedFloat32Array()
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


## How far into the zone a point is, 0 to 1 (for the fog and the sky).
static func depth(world: Vector3) -> float:
	return 1.0 - smoothstep(0.0, 90.0, distance_to(world))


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


static func ditch_distance(p: Vector2) -> float:
	return _at(ditch, p)


static func trench_distance(p: Vector2) -> float:
	return _at(trench, p)


static func greenness(p: Vector2) -> float:
	return _at(green, p)


## Is there room for a tree or a rock of this size?
static func is_free(p: Vector2, room: float) -> bool:
	if track_distance(p) < room or ditch_distance(p) < room + 8.5 or trench_distance(p) < room + 3.5:
		return false
	for f: Array in FLATS:
		if f[0] != BATTLE and p.distance_to(f[0]) < f[1] + room * 0.5:
			return false
	for c: Array in craters:
		if p.distance_to(c[0]) < c[1] * 1.2 + room:
			return false
	for c: Array in pools:
		if p.distance_to(c[0]) < c[1] + room * 0.6:
			return false
	return true


## The bends of a trench.
static func zigzag(t: Array) -> Array:
	var out: Array = []
	var side := ((t[1] as Vector2) - (t[0] as Vector2)).normalized().orthogonal()
	for i in t[2] + 1:
		out.append((t[0] as Vector2).lerp(t[1], i / float(t[2])) + side * (3.0 if i % 2 else -3.0))
	return out


# --- Working it out ---------------------------------------------------------------------------------

static func prepare() -> void:
	if ready:
		return
	noise = FastNoiseLite.new()
	noise.seed = 331
	noise.frequency = 0.013
	noise.fractal_octaves = 3
	for f: PackedFloat32Array in [track, ditch, trench]:
		f.resize(NX * NY)
		f.fill(FAR)
	for f: PackedFloat32Array in [mud, green, ground]:
		f.resize(NX * NY)
		f.fill(0.0)
	for t: Array in TRACKS:
		_stamp_line(track, t[0], t[1], 0.0)
	_stamp_line(ditch, DITCH, 0.0, 0.0)
	for t: Array in TRENCHES:
		_stamp_line(trench, zigzag(t), 0.0, 11.0)
	ready = true  # (from here the fields can be asked)
	_place_craters()
	var flat := PackedFloat32Array()  # 1 where the hills may be as high as they like
	flat.resize(NX * NY)
	flat.fill(1.0)
	for f: Array in FLATS:
		var r: float = f[1]
		_stamp_spot(f[0], r * 1.7, func(k: int, d: float) -> void: flat[k] *= smoothstep(r * 0.9, r * 1.65, d))
	for c: Array in craters:  # (not on a steep slope: you have to be able to climb out)
		var r: float = c[1]
		_stamp_spot(c[0], r * 3.0, func(k: int, d: float) -> void: flat[k] *= smoothstep(r * 1.2, r * 3.0, d))
	for j in NY:
		for i in NX:
			var p := GRID.position + Vector2(i, j) * STEP
			var k := j * NX + i
			ground[k] = _raw(p, track[k], ditch[k], trench[k], flat[k])
			if p.x > BOUNDS.end.x + 0.5 and p.y < GoblinLand.BOUNDS.end.y + GoblinLand.ORIGIN.z - ORIGIN.z - 0.5:
				ground[k] = -6.0  # the Goblin Forest's own land lies there
			elif p.x > (BOUNDS.end.x + SwampLand.ORIGIN.x - ORIGIN.x) * 0.5:
				ground[k] = -7.0  # and there the Mud Swamps'
	for h: Array in HILLS:
		var r0: float = h[1]
		var r1: float = h[2]
		var tall: float = h[3]
		_stamp_spot(h[0], r1, func(k: int, d: float) -> void: ground[k] += tall * (1.0 - smoothstep(r0, r1, d)))
	for c: Array in craters:
		var r: float = c[1]
		_stamp_spot(c[0], r * 1.9, func(k: int, d: float) -> void:
			var t := d / r
			ground[k] += -r * 0.36 * (1.0 - smoothstep(0.15, 1.0, t)) + 0.5 * smoothstep(0.75, 1.05, t) * (1.0 - smoothstep(1.05, 1.8, t))
			mud[k] = maxf(mud[k], 0.85 * (1.0 - smoothstep(0.6, 1.5, t))))
	for c: Array in pools:
		var r: float = c[1]
		_stamp_spot(c[0], r * 1.5, func(k: int, d: float) -> void:
			ground[k] = lerpf(ground[k], -0.5 * (1.0 - smoothstep(0.4, 1.0, d / r)), 1.0 - smoothstep(0.9, 1.45, d / r))
			mud[k] = maxf(mud[k], 0.7 * (1.0 - smoothstep(0.8, 1.3, d / r))))
	# The wrestling ring is a bowl of mud; the battlefield, the beasts and the fort are trampled.
	_stamp_spot(MUD_RING, MUD_R + 4.0, func(k: int, d: float) -> void:
		ground[k] -= 0.7 * (1.0 - smoothstep(MUD_R - 3.0, MUD_R + 0.5, d))
		mud[k] = 1.0)
	for m: Array in [[FORT, 74.0, 0.52], [BATTLE, 48.0, 0.46], [BEASTS[0], 13.0, 0.75], [BEASTS[1], 13.0, 0.75], [PRISON, 16.0, 0.5]]:
		var r: float = m[1]
		var much: float = m[2]
		_stamp_spot(m[0], r, func(k: int, d: float) -> void: mud[k] = maxf(mud[k], much * (1.0 - smoothstep(r * 0.75, r, d))))
	for g: Array in [[PARTY, 40.0, 1.0], [VILLAGE, 34.0, -1.0], [ALTAR, 22.0, -0.9], [BATTLE, 46.0, -0.45], [Vector2(398, 120), 14.0, -0.9], [Vector2(331, 52), 12.0, -0.8], [Vector2(462, 14), 34.0, 0.7]]:
		var r: float = g[1]
		var much: float = g[2]
		_stamp_spot(g[0], r, func(k: int, d: float) -> void:
			var v := much * (1.0 - smoothstep(r * 0.55, r, d))
			if absf(v) > absf(green[k]):
				green[k] = v)


## Calls `what` with (grid point, distance) for the grid points within `reach` of a place.
static func _stamp_spot(at: Vector2, reach: float, what: Callable) -> void:
	var lo := ((at - Vector2.ONE * reach - GRID.position) / STEP).floor().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
	var hi := ((at + Vector2.ONE * reach - GRID.position) / STEP).ceil().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
	for j in range(int(lo.y), int(hi.y) + 1):
		for i in range(int(lo.x), int(hi.x) + 1):
			var d := (GRID.position + Vector2(i, j) * STEP).distance_to(at)
			if d <= reach:
				what.call(j * NX + i, d)


## Writes how far each grid point is from a line; `fade` metres at both ends it counts as further
## away, so a trench runs out.
static func _stamp_line(field: PackedFloat32Array, line: Array, half: float, fade: float) -> void:
	var first: Vector2 = line[0]
	var last: Vector2 = line[-1]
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
				var on := a + along * clampf((p - a).dot(along) / long, 0.0, 1.0)
				var d := p.distance_to(on) - half
				if fade > 0.0:
					d += 4.0 * (1.0 - smoothstep(0.0, fade, minf(on.distance_to(first), on.distance_to(last))))
				var k := j * NX + i
				if d < field[k]:
					field[k] = d


static func _raw(p: Vector2, to_track: float, to_ditch: float, to_trench: float, free: float) -> float:
	# Long rolling hills with sharp little bumps on them.
	var n := noise.get_noise_2d(p.x, p.y)
	var room := smoothstep(1.0, 20.0, to_track) * smoothstep(10.0, 26.0, to_ditch) * smoothstep(5.0, 20.0, to_trench)
	var y := (9.5 * smoothstep(-0.12, 0.55, n) + 1.1 * noise.get_noise_2d(p.x * 4.0 + 900.0, p.y * 4.0)) * room * free
	y += 0.14 * noise.get_noise_2d(p.x * 9.0, p.y * 9.0 + 500.0)
	# It climbs at the edges, up to the hills behind them.
	var inside := minf(minf(p.x, BOUNDS.end.x - p.x), minf(p.y, BOUNDS.end.y - p.y))
	var rise := (1.0 - smoothstep(-6.0, 13.0, inside)) * 8.0 + (1.0 - smoothstep(-32.0, 2.0, inside)) * (11.0 + 9.0 * noise.get_noise_2d(p.x * 1.6 + 70.0, p.y * 1.6))
	# Where the road and the ditch go out the hills stay open, and close further on.
	var gap := minf(smoothstep(2.0, 20.0, to_track), smoothstep(8.0, 24.0, to_ditch))
	y += rise * maxf(gap, 1.0 - smoothstep(-38.0, -22.0, inside))
	y -= DITCH_DEEP * (1.0 - smoothstep(3.6, 9.6, to_ditch + 0.8 * noise.get_noise_2d(p.x * 3.0, p.y * 3.0)))
	y -= TRENCH_DEEP * (1.0 - smoothstep(1.2, 3.2, to_trench)) * smoothstep(2.5, 6.0, to_track)
	return y


static func _place_craters() -> void:
	craters.assign(BATTLE_CRATERS)
	pools.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for i in 900:
		var p := Vector2(rng.randf_range(22, 438), rng.randf_range(22, 358))
		if pools.size() < 15:
			var wide := rng.randf_range(5.0, 9.0)
			if noise.get_noise_2d(p.x, p.y) < 0.02 and is_free(p, wide + 2.5) and p.distance_to(BATTLE) > 70.0 and pools.all(func(c: Array) -> bool: return p.distance_to(c[0]) > 45.0):
				pools.append([p, wide])
		elif craters.size() < 46:
			var r := rng.randf_range(2.8, 5.6)
			if is_free(p, r * 1.2 + 1.5) and p.distance_to(BATTLE) > 60.0 and craters.all(func(c: Array) -> bool: return p.distance_to(c[0]) > 22.0):
				craters.append([p, r, rng.randf() < 0.5])
