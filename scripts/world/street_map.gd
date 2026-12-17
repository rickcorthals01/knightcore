class_name StreetMap
extends RefCounted
## A town's streets as a map (GDD §28): made from the real roads and buildings when the town is
## built, so it changes when they do. Finds junctions and the way along the streets (SignPosts), and
## holds what MapView draws. Points are flat (x, z) in the town's own space.

const STEP := 5.0
## Roads this close together are joined.
const JOIN := 8.5
## A road's end joins another road from this far.
const END_JOIN := 12.0

var title := ""
var roads: Array = []      # [name, points, width, colour]
var buildings: Array = []  # [name shown, centre, size, rot_y]
var places: Array = []     # [name on the signs, point]
var water: Array = []      # [points, half width]; one point = a pond
var areas: Array = []      # [name, Rect2, colour]
var walls: Array = []      # lines: [points, width]
## World -> map and back.
var frame := Transform3D.IDENTITY

var _graph := AStar2D.new()
var _ids_of: Array = []


func add_road(road_name: String, points: Array, width: float, color: Color) -> void:
	roads.append([road_name, points, width, color])


func to_map(world: Vector3) -> Vector2:
	var l := frame.affine_inverse() * world
	return Vector2(l.x, l.z)


## Call once all roads are in.
func connect_roads() -> void:
	_graph.clear()
	_ids_of.clear()
	var id := 0
	for r: Array in roads:
		var ids: Array = []
		var pts: Array = r[1]
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var n := maxi(1, ceili(a.distance_to(b) / STEP))
			for j in range(0 if k == 0 else 1, n + 1):
				_graph.add_point(id, a.lerp(b, float(j) / n))
				if not ids.is_empty():
					_graph.connect_points(ids.back(), id)
				ids.append(id)
				id += 1
		_ids_of.append(ids)
	# Join the roads where they meet (looking only at points in the same patch or the ones round it).
	var ends := {}
	var cells := {}
	for i in _ids_of.size():
		ends[_ids_of[i][0]] = true
		ends[_ids_of[i].back()] = true
		for a: int in _ids_of[i]:
			var p := _graph.get_point_position(a)
			var c := Vector2i((p / END_JOIN).floor())
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					for o: Array in cells.get(c + Vector2i(dx, dy), []):
						if o[1] != i and p.distance_to(o[2]) < (END_JOIN if ends.has(a) or ends.has(o[0]) else JOIN):
							_graph.connect_points(a, o[0])
			if not cells.has(c):
				cells[c] = []
			cells[c].append([a, i, p])


## The way along the streets.
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var path := _graph.get_point_path(_graph.get_closest_point(from), _graph.get_closest_point(to))
	path.append(to)
	return path


static func length_of(path: PackedVector2Array) -> float:
	var out := 0.0
	for k in path.size() - 1:
		out += path[k].distance_to(path[k + 1])
	return out


## Where a street starts, ends, turns off or crosses another one: every place worth a signpost.
func junctions(apart: float, skip: Array = []) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var crossings: Array[Vector2] = []
	for i in roads.size():
		if roads[i][0] in skip:
			continue
		var pts: Array = roads[i][1]
		if (pts[0] as Vector2).distance_to(pts.back()) > 1.0:  # (a ring has no ends)
			for e: Vector2 in [pts[0], pts.back()]:
				for j in roads.size():
					if j != i and not roads[j][0] in skip and distance_to_road(e, j) < END_JOIN:
						spots.append(e)
						break
		for j in range(i + 1, roads.size()):
			if roads[j][0] in skip:
				continue
			var other: Array = roads[j][1]
			for a in pts.size() - 1:
				for b in other.size() - 1:
					var x: Variant = Geometry2D.segment_intersects_segment(pts[a], pts[a + 1], other[b], other[b + 1])
					if x != null:
						crossings.append(x)
	var out: Array[Vector2] = []
	for e: Vector2 in spots + crossings:
		if out.all(func(o: Vector2) -> bool: return o.distance_to(e) > apart):
			out.append(e)
	return out


func distance_to_road(p: Vector2, i: int) -> float:
	var best := INF
	var pts: Array = roads[i][1]
	for k in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1]).distance_to(p))
	return best


## How far p is from the nearest road's edge.
func off_road(p: Vector2) -> float:
	var best := INF
	for i in roads.size():
		best = minf(best, distance_to_road(p, i) - float(roads[i][2]) * 0.5)
	return best


## The nearest free spot by `at`: beside the road, not on it, and `free` (a Callable) agrees.
func spot_by(at: Vector2, free: Callable, room: float = 1.3) -> Vector2:
	for r in range(3, 30):
		for a in 24:
			var p := at + Vector2.from_angle(TAU * a / 24.0) * float(r)
			if off_road(p) > room and free.call(p):
				return p
	return Vector2.INF


## What a signpost at p says: [[name, direction (flat)]], the nearest places each way, at most
## `most`, and always `always` (a place's name, or a list of them).
func arrows(p: Vector2, most: int = 6, always: Variant = "") -> Array:
	var found: Array = []
	for pl: Array in places:
		var to: Vector2 = pl[1]
		var path := way(p, to)
		var ahead := to
		var gone := 0.0
		for k in path.size() - 1:
			gone += path[k].distance_to(path[k + 1])
			if gone > 22.0:
				ahead = path[k + 1]
				break
		if p.distance_to(to) < 30.0:
			ahead = to
		found.append([pl[0], (ahead - p).normalized(), length_of(path)])
	found = found.filter(func(f: Array) -> bool: return f[2] > 12.0)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var out: Array = []
	var must: Array = always if always is Array else [always]
	for pass_no in 2:  # first two each way, the second time none: only what must be there
		for f: Array in found:
			if out.any(func(o: Array) -> bool: return o[0] == f[0]):  # (the nearest of two night shops)
				continue
			if pass_no == 1:
				if f[0] in must:
					if out.size() >= most:
						out.pop_at(-mini(must.size(), out.size()))
					out.append(f)
				continue
			var same := out.filter(func(o: Array) -> bool: return o[1].dot(f[1]) > 0.8).size()
			if same < 2 and out.size() < most:
				out.append(f)
	return out
