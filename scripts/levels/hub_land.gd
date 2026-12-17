class_name HubLand
extends RefCounted
## The shape of a quest hub (GDD §36: the Hunters Lodge and the Mana Well), from its map. Points are in
## metres from the map's north-west corner (x east, y south). A hub lies turned in the world the way its
## road does: `frame` turns the map into the world. Works like GoblinLand, but every hub has its own.

const STEP := 2.0
const EDGE := 40.0
const BOUNDS := Rect2(0.0, 0.0, 380.0, 300.0)
const GRID := Rect2(-EDGE, -EDGE, 380.0 + EDGE * 2.0, 300.0 + EDGE * 2.0)
const NX := 231
const NY := 191
const FAR := 40.0

var frame := Transform3D.IDENTITY
## [points, half the width]
var tracks: Array = []
## Streams: [points, how deep]
var streams: Array = []
## How far under the land a stream's water is.
var water := -0.35
## Ground without trees, and level: [middle, radius].
var clears: Array = []
## Trodden ground: [middle, radius, how much (0 to 1)].
var muds: Array = []
## Open grass: [middle, radius].
var meadows: Array = []
var hills := 5.0
var seed_ := 1
## Other changes to the land: (point, height) -> height.
var shape: Callable
## Other places nothing grows: (point, room) -> bool.
var blocked: Callable
## Does its west side lie against the road to the City (the lodge)? If not, it has an edge there too.
var on_road := true

var ready := false
var track := PackedFloat32Array()  # metres to the nearest track's edge (negative on it)
var stream := PackedFloat32Array()  # metres to the nearest stream's middle
var mud := PackedFloat32Array()
var meadow := PackedFloat32Array()
var ground := PackedFloat32Array()
var noise := FastNoiseLite.new()
var _back: Transform3D
var _lock := Mutex.new()


func _init(where: Transform3D) -> void:
	frame = where
	_back = where.affine_inverse()


# --- Where things are -------------------------------------------------------------------------------

func to_map(world: Vector3) -> Vector2:
	var l := _back * world
	return Vector2(l.x, l.z)


## A spot on the ground in the hub's own space (its node stands in `frame`), `up` above it.
func local(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(p.x, height(p) + up, p.y)


## The same in the world.
func spot(p: Vector2, up: float = 0.0) -> Vector3:
	return frame * local(p, up)


## In this hub: on its map, and not on the road's own land.
func contains(world: Vector3, margin: float = 0.0) -> bool:
	var p := to_map(world)
	if not on_road:
		return p.x > -EDGE + 3.5 - margin and p.x < BOUNDS.end.x + margin and p.y > -margin and p.y < BOUNDS.end.y + margin
	if p.x < -20.0 - margin or p.x > BOUNDS.end.x + margin or p.y < -margin or p.y > BOUNDS.end.y + margin:
		return false
	return p.x > 30.0 or RoadPath.local_of(world).y > RoadPath.HALF_WIDTH - margin


func distance_to(world: Vector3) -> float:
	var p := to_map(world)
	return p.distance_to(p.clamp(BOUNDS.position, BOUNDS.end))


## How high the ground is: exactly the land's mesh.
func height(p: Vector2) -> float:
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


## A field's value at a point.
func value(field: PackedFloat32Array, p: Vector2) -> float:
	var g := ((p - GRID.position) / STEP).clamp(Vector2.ZERO, Vector2(NX - 1.001, NY - 1.001))
	var k := int(g.y) * NX + int(g.x)
	var f := g - g.floor()
	return lerpf(lerpf(field[k], field[k + 1], f.x), lerpf(field[k + NX], field[k + NX + 1], f.x), f.y)


## Is there room for a tree or a rock of this size?
func is_free(p: Vector2, room: float) -> bool:
	if value(track, p) < room or value(stream, p) < room + 3.0:
		return false
	for c: Array in clears:
		if p.distance_to(c[0]) < float(c[1]) + room * 0.5:
			return false
	return not is_blocked(p, room)


func is_blocked(p: Vector2, room: float) -> bool:
	return blocked.is_valid() and blocked.call(p, room)


## On the road's own land (which lies against the west side).
func on_strip(p: Vector2, margin: float = 0.0) -> bool:
	return on_road and p.x < 24.0 and RoadPath.local_of(frame * Vector3(p.x, 0, p.y)).y < RoadPath.HALF_WIDTH + margin


# --- Working it out ---------------------------------------------------------------------------------

## Takes a moment: the zone lets another thread do it when it loads in the background.
func prepare() -> void:
	if ready:
		return
	_lock.lock()
	if not ready:
		_work_out()
		ready = true
	_lock.unlock()


func _work_out() -> void:
	noise.seed = seed_
	noise.frequency = 0.016
	noise.fractal_octaves = 3
	track.resize(NX * NY)
	track.fill(FAR)
	stream.resize(NX * NY)
	stream.fill(FAR)
	mud.resize(NX * NY)
	meadow.resize(NX * NY)
	ground.resize(NX * NY)
	for t: Array in tracks:
		track = _stamp_line(track, t[0], t[1])
	for s: Array in streams:
		stream = _stamp_line(stream, s[0], 0.0)
	var flat := PackedFloat32Array()  # 1 where the hills may be as high as they like
	flat.resize(NX * NY)
	flat.fill(1.0)
	for c: Array in clears:
		var r: float = c[1]
		for h: Array in _round(c[0], r * 1.6):
			flat[h[0]] *= smoothstep(r * 0.9, r * 1.55, h[1])
	for m: Array in muds:
		var r: float = m[1]
		for h: Array in _round(m[0], r):
			mud[h[0]] = maxf(mud[h[0]], float(m[2]) * (1.0 - smoothstep(r * 0.6, r, h[1])))
	for m: Array in meadows:
		var r: float = m[1]
		for h: Array in _round(m[0], r * 1.3):
			meadow[h[0]] = maxf(meadow[h[0]], 1.0 - smoothstep(r * 0.75, r * 1.25, h[1]))
	for j in NY:
		for i in NX:
			var k := j * NX + i
			ground[k] = _raw(GRID.position + Vector2(i, j) * STEP, track[k], stream[k], flat[k])


## The grid points within `reach` of a place: [[grid point, distance], ...].
func _round(mid: Vector2, reach: float) -> Array:
	var out: Array = []
	var lo := ((mid - Vector2.ONE * reach - GRID.position) / STEP).floor().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
	var hi := ((mid + Vector2.ONE * reach - GRID.position) / STEP).ceil().clamp(Vector2.ZERO, Vector2(NX - 1, NY - 1))
	for j in range(int(lo.y), int(hi.y) + 1):
		for i in range(int(lo.x), int(hi.x) + 1):
			var d := (GRID.position + Vector2(i, j) * STEP).distance_to(mid)
			if d <= reach:
				out.append([j * NX + i, d])
	return out


## Writes how far each grid point is from a line.
func _stamp_line(field: PackedFloat32Array, line: Array, half: float) -> PackedFloat32Array:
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
	return field


func _raw(p: Vector2, to_track: float, to_stream: float, free: float) -> float:
	var y := hills * smoothstep(-0.2, 0.5, noise.get_noise_2d(p.x, p.y)) + 1.0 * noise.get_noise_2d(p.x * 4.0 + 900.0, p.y * 4.0)
	y *= smoothstep(1.0, 15.0, to_track) * smoothstep(3.0, 14.0, to_stream) * free
	y += 0.08 * noise.get_noise_2d(p.x * 8.0, p.y * 8.0 + 500.0) * smoothstep(0.0, 3.0, to_track)
	# It climbs at the edges, except where a road or a stream goes through.
	var inside := minf(minf(p.x + (60.0 if on_road else 0.0), BOUNDS.end.x - p.x), minf(p.y, BOUNDS.end.y - p.y))
	var rise := (1.0 - smoothstep(-4.0, 13.0, inside)) * 7.0 + (1.0 - smoothstep(-32.0, 2.0, inside)) * (7.0 + 6.0 * noise.get_noise_2d(p.x * 1.6 + 70.0, p.y * 1.6))
	y += rise * smoothstep(1.5, 12.0, to_track) * maxf(smoothstep(3.0, 12.0, to_stream), smoothstep(22.0, 34.0, -inside))
	if shape.is_valid():
		y = shape.call(p, y)
	# On the west it meets the road's land: just as high at the line between them, and under it past that.
	if on_road and p.x < 40.0:
		var l := RoadPath.local_of(frame * Vector3(p.x, 0, p.y))
		var past := l.y - RoadPath.HALF_WIDTH
		if past < 24.0:
			var edge := RoadRegion.height(l.x, RoadPath.HALF_WIDTH) - frame.origin.y
			y = lerpf(edge, y, smoothstep(0.0, 24.0, past))
			if past < -0.1:
				y = edge - 0.5 if past > -3.0 else -6.0
	if not streams.is_empty():
		y -= float(streams[0][1]) * (1.0 - smoothstep(0.8, 3.8, to_stream + 0.5 * noise.get_noise_2d(p.x * 3.0, p.y * 3.0)))
	return y
