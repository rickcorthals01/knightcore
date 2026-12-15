class_name RoadPath
extends RefCounted
## The road from Smalltowne's north-west exit to the City: one smooth curve in world space
## (Smalltowne sits at the origin; north is -Z). The road regions each build their own stretch
## of it, and the land on both sides is worked out from the distance along it (s) and the
## sideways offset from the centre line (u, + is the right-hand side driving to the City).
## See docs/GDD.md §15.0 and reference/world_map_rough.jpg.

## Control points: x, z, height. Past the town edge they're stretched by STRETCH around the
## second point, which sets how long the drive is (medium scale: about 2–3 minutes per road).
const POINTS := [
	Vector3(-73.5, -73.5, 0.0),  # where Smalltowne's north-west road ends
	Vector3(-82.0, -82.0, 0.0),  # still on the town road's line (compass 315)
	Vector3(-110.0, -300.0, 0.5),
	Vector3(-60.0, -520.0, 2.0),
	Vector3(-150.0, -760.0, 1.5),
	Vector3(-300.0, -980.0, 3.0),
	Vector3(-330.0, -1250.0, 1.5),
	Vector3(-260.0, -1500.0, 4.0),
	Vector3(-380.0, -1760.0, 5.0),
	Vector3(-500.0, -1980.0, 7.0),
	Vector3(-560.0, -2200.0, 8.0),  # Mountain Start: the gas station and the Beach Drive turn-off
	Vector3(-520.0, -2420.0, 11.0),
	Vector3(-380.0, -2600.0, 20.0),  # Mountain Drive starts climbing
	Vector3(-150.0, -2700.0, 30.0),
	Vector3(60.0, -2850.0, 40.0),
	Vector3(120.0, -3100.0, 50.0),
	Vector3(300.0, -3280.0, 60.0),
	Vector3(550.0, -3330.0, 70.0),
	Vector3(760.0, -3500.0, 80.0),
	Vector3(850.0, -3750.0, 85.0),  # the City's west road (Phase 15)
]
const STRETCH := 1.2

const ROAD_HALF := 4.0  # the asphalt is 8 m wide
const HALF_WIDTH := 60.0  # how far the land reaches either side of the centre line

## Where each region's stretch starts, as a point the road passes (the closest s is used).
const FOREST_END_AT := Vector3(-530.0, 0.0, -2090.0)
const MOUNTAIN_START_END_AT := Vector3(-450.0, 0.0, -2510.0)
## Where things sit along the road.
const CREEPY_PATH_AT := Vector3(-105.0, 0.0, -330.0)
const GAS_STATION_AT := Vector3(-560.0, 0.0, -2200.0)
const MONKS_AT := Vector3(410.0, 0.0, -3305.0)

static var _curve: Curve3D


## The road's centre line (built once).
static func curve() -> Curve3D:
	if _curve == null:
		_curve = Curve3D.new()
		_curve.bake_interval = 2.0
		# POINTS are (x, z, height); the curve wants (x, height, z), stretched past the town edge.
		var world_pts: Array[Vector3] = []
		for i in POINTS.size():
			var p: Vector3 = POINTS[i]
			var flat := stretched(Vector3(p.x, 0, p.y)) if i >= 2 else Vector3(p.x, 0, p.y)
			world_pts.append(Vector3(flat.x, p.z, flat.z))
		# Smooth handles along the direction through each point, each no longer than a third of
		# the stretch it reaches into (longer ones make the road loop back on itself).
		var last := world_pts.size() - 1
		for i in world_pts.size():
			var prev := world_pts[maxi(i - 1, 0)]
			var next := world_pts[mini(i + 1, last)]
			var dir := (next - prev).normalized()
			var h_in := -dir * world_pts[i].distance_to(prev) * 0.33 if i > 0 else Vector3.ZERO
			var h_out := dir * world_pts[i].distance_to(next) * 0.33 if i < last else Vector3.ZERO
			_curve.add_point(world_pts[i], h_in, h_out)
	return _curve


## Turns a design point (x, 0, z) into the same spot once stretched.
static func stretched(p: Vector3) -> Vector3:
	var a := Vector2(POINTS[1].x, POINTS[1].y)
	var flat := (Vector2(p.x, p.z) - a) * STRETCH + a
	return Vector3(flat.x, p.y, flat.y)


static func length() -> float:
	return curve().get_baked_length()


## The distance along the road nearest to a world point.
static func s_at(world: Vector3) -> float:
	return curve().get_closest_offset(world)


## The centre of the road at distance s (world space, at road height).
static func centre(s: float) -> Vector3:
	return curve().sample_baked(clampf(s, 0.0, length()), true)


## The flat direction of travel at s.
static func forward(s: float) -> Vector3:
	var a := centre(s - 1.0)
	var b := centre(s + 1.0)
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


## The flat right-hand direction at s (driving towards the City).
static func right(s: float) -> Vector3:
	var f := forward(s)
	return Vector3(-f.z, 0, f.x)


## A point on the land: s along the road, u to the right of the centre line, at road height.
static func point(s: float, u: float) -> Vector3:
	return centre(s) + right(s) * u


## Distance along the road and sideways offset for a world point (u is + to the right).
static func local_of(world: Vector3) -> Vector2:
	var s := s_at(world)
	var c := centre(s)
	return Vector2(s, (world - c).dot(right(s)))


## Where the regions split, as distances along the road.
static func forest_end() -> float:
	return s_at(stretched(FOREST_END_AT))


static func mountain_start_end() -> float:
	return s_at(stretched(MOUNTAIN_START_END_AT))
