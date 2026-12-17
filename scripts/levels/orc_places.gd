class_name OrcPlaces
extends RefCounted
## Everything the orcs (and whoever lived here before them) built in the Orc Camps: the gate, the
## trenches, the crossings, the fort in the ruined castle with the Big Orc, and the places along the
## two loops. OrcCamp calls all() and runs what it gets, one after the other.

const FORT_STONE := 6.2


static func all(c: OrcCamp) -> Array:
	var out: Array = [_way_in.bind(c), _trenches.bind(c), _battlefield.bind(c), _drawbridge.bind(c), _siege_tower.bind(c), _planks.bind(c), _catapult_hill.bind(c)]
	for i in OrcLand.WALLS.size():
		out.append(_wall.bind(c, i))
	out.append_array([_gates.bind(c), _castle.bind(c), _big_orc.bind(c), _hall.bind(c), _forge.bind(c), _yard.bind(c), _huts.bind(c), _village.bind(c), _altar.bind(c), _beasts.bind(c), _prison.bind(c), _mud_ring.bind(c), _skull_hill.bind(c), _party.bind(c)])
	return out


## The turn that points something's local +z along a direction on the map.
static func yaw(d: Vector2) -> float:
	return atan2(d.x, d.y)


static func _rng(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r


## Logs standing side by side from a to b, sharpened, with a rail behind them; solid.
static func _palisade(k: OrcKit, rng: RandomNumberGenerator, a: Vector2, b: Vector2, tall: float) -> void:
	k.at = Transform3D.IDENTITY
	var n := maxi(1, roundi(a.distance_to(b) / 0.46))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var foot := OrcLand.spot(p, -0.5)
		var h := tall * rng.randf_range(0.86, 1.1)
		var r := rng.randf_range(0.2, 0.27)
		var top := foot + Vector3(rng.randf_range(-0.12, 0.12), h + 0.5, rng.randf_range(-0.12, 0.12))
		k.log_(foot, top, r, "dark" if i % 3 == 0 else "wood", r * 0.9, 6)
		k.log_(top, top + Vector3(0, 0.6, 0), r * 0.9, "wood", 0.0, 6)
	for up: float in [tall * 0.35, tall * 0.75]:
		k.log_(OrcLand.spot(a, up), OrcLand.spot(b, up), 0.12, "dark", -1.0, 5)
	_solid_line(k, a, b, 0.7, tall + 3.0)


static func _solid_line(k: OrcKit, a: Vector2, b: Vector2, thick: float, tall: float) -> void:
	var mid := (a + b) * 0.5
	var low := minf(OrcLand.height(a), OrcLand.height(b))
	k.at = Transform3D.IDENTITY
	k.solid(OrcLand.level(mid, low + tall * 0.5 - 0.8), Vector3(thick, tall, a.distance_to(b) + 0.3), yaw(b - a))


## An old castle wall from a to b: full height with battlements where it still stands, broken lower
## elsewhere, with its stones lying in front.
static func _stone_wall(k: OrcKit, rng: RandomNumberGenerator, a: Vector2, b: Vector2, tall: float, ruin: float) -> void:
	k.at = Transform3D.IDENTITY
	var n := maxi(1, roundi(a.distance_to(b) / 1.25))
	var turn := yaw(b - a)
	var way := (b - a) / n
	var h := tall
	for i in n:
		var p := a + way * (i + 0.5)
		var worn := 0.5 + 0.5 * OrcLand.noise.get_noise_2d(p.x * 5.0, p.y * 5.0 + 40.0) * 2.0
		h = lerpf(tall, tall * 0.42, clampf((worn - 1.0 + ruin) * 3.0, 0.0, 1.0)) + rng.randf_range(-0.35, 0.35) * ruin
		var whole := h > tall * 0.93
		k.box(OrcLand.spot(p, h * 0.5 - 0.6), Vector3(1.5 + rng.randf_range(0.0, 0.12), h + 1.2, way.length() + 0.04), "stone", turn)
		if whole and i % 2 == 0:
			k.box(OrcLand.spot(p, h + 0.45), Vector3(0.6, 1.1, way.length()), "stone", turn)
		elif not whole:
			k.box(OrcLand.spot(p, h + 0.15), Vector3(1.1, 0.7, way.length() * rng.randf_range(0.4, 0.9)), "stone", turn + rng.randf_range(-0.2, 0.2))
			if rng.randf() < 0.45:
				var side := way.orthogonal().normalized() * rng.randf_range(1.5, 3.6) * (1.0 if rng.randf() < 0.7 else -1.0)
				var size := rng.randf_range(0.5, 1.1)
				k.box(OrcLand.spot(p + side, size * 0.2), Vector3(size, size * 0.7, size * 0.8), "stone", Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
	_solid_line(k, a, b, 1.6, tall + 1.0)


# --- No man's land ------------------------------------------------------------------------------------

static func _way_in(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "WayIn")
	var rng := _rng(1)
	var way := Vector2(408, 66) - Vector2(440, 46)
	k.put(OrcLand.spot(Vector2(436, 48.5)), yaw(way))
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * 5.6, -0.6, 0), Vector3(s * 5.0, 7.4, 0), 0.42, "dark", 0.32, 8)
		k.log_(Vector3(s * 6.6, -0.6, 1.2), Vector3(s * 5.1, 5.0, 0), 0.2, "wood")
		k.log_(Vector3(s * 5.4, 2.2, 0), Vector3(s * 9.0, 3.6, -0.8), 0.2, "wood", 0.0)
		k.skull(Vector3(s * 5.05, 7.9, 0), 2.0, Vector3(0, PI, 0), true)
		k.solid(Vector3(s * 5.4, 2.0, 0), Vector3(1.1, 5.0, 1.1))
		for i in 3:
			k.skull(Vector3(s * 5.25, 2.6 + i * 1.3, -0.4), 0.8, Vector3(0.1, PI + s * 0.2, 0))
	k.log_(Vector3(-6.4, 6.4, 0), Vector3(6.4, 6.0, 0), 0.3, "wood", 0.24, 8)
	k.sheet(Vector3(-2.2, 6.1, -0.1), Vector3(2.2, 6.0, -0.1), Vector3(1.7, 3.7, -0.15), Vector3(-1.9, 4.3, -0.15), "red")
	for i in 6:
		k.log_(Vector3(-4.0 + i * 1.6, 6.0, 0.05), Vector3(-4.0 + i * 1.6, 5.1 - 0.4 * (i % 3), 0.05), 0.05, "bone")
	k.done()


static func _trenches(c: OrcCamp) -> void:
	var rng := _rng(2)
	var t := 0
	for trench: Array in OrcLand.TRENCHES:
		var k := OrcKit.new(c, "Trench%d" % t)
		k.see = 140.0
		var line := OrcLand.zigzag(trench)
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var long := a.distance_to(b)
			var side := (b - a).normalized().orthogonal()
			var turn := yaw(b - a)
			var ends := 5.0 if i == 0 else 0.0
			var stop := 5.0 if i == line.size() - 2 else 0.0
			var d := ends
			while d < long - stop - 0.4:
				var p := a.lerp(b, (d + 0.75) / long)
				for s: float in [-1.0, 1.0]:
					k.at = Transform3D.IDENTITY
					var off := Vector3(side.x, 0, side.y) * s
					k.log_(OrcLand.spot(p, -0.3) + off * 1.0, OrcLand.spot(p, 2.0 + rng.randf() * 0.5) + off * 1.05, 0.1, "dark", 0.07, 5)
					for up in 3:
						if rng.randf() < 0.88:
							k.box(OrcLand.spot(p, 0.3 + up * 0.46) + off * 1.12, Vector3(0.07, 0.38, 1.62), "wood", Vector3(rng.randf_range(-0.05, 0.05), turn, 0))
					if rng.randf() < 0.6:  # bags of earth on the edge
						k.ball(OrcLand.spot(p + side * s * 3.3, 0.16), Vector3(0.62, 0.22, 0.34), "sack", 7, 4, Vector3(0, turn + PI * 0.5 + rng.randf_range(-0.3, 0.3), 0))
						if rng.randf() < 0.5:
							k.ball(OrcLand.spot(p + side * s * 3.35, 0.5), Vector3(0.58, 0.21, 0.33), "sack", 7, 4, Vector3(0, turn + PI * 0.5 + rng.randf_range(-0.4, 0.4), 0))
				k.box(OrcLand.spot(p, 0.06), Vector3(1.1, 0.07, 0.3), "wood", turn + rng.randf_range(-0.2, 0.2))
				k.box(OrcLand.spot(a.lerp(b, (d + 0.2) / long), 0.06), Vector3(1.1, 0.07, 0.3), "wood", turn + rng.randf_range(-0.2, 0.2))
				d += 1.5
		k.done()
		t += 1


static func _battlefield(c: OrcCamp) -> void:
	var rng := _rng(3)
	# Rows of crossed stakes.
	var crosses: Array = []
	var body := StaticBody3D.new()
	body.name = "Stakes"
	for row: Array in [[Vector2(340, 72), Vector2(345, 94), 3.0], [Vector2(368, 162), Vector2(362, 184), 3.0], [Vector2(374, 44), Vector2(380, 66), 3.0], [Vector2(400, 92), Vector2(411, 122), 3.0],
			[Vector2(318, 170), Vector2(315, 206), 4.5], [Vector2(315, 206), Vector2(300, 238), 4.5]]:
		var way: Vector2 = row[1] - row[0]
		var n := roundi(way.length() / float(row[2]))
		for i in n:
			var p: Vector2 = (row[0] as Vector2) + way * (i + rng.randf() * 0.4) / n
			if OrcLand.track_distance(p) < 1.6 or OrcLand.trench_distance(p) < 2.0 or rng.randf() < 0.1:
				continue
			var turn := yaw(way) + PI * 0.5 + rng.randf_range(-0.35, 0.35)
			crosses.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * rng.randf_range(0.85, 1.15)), OrcLand.spot(p)))
			var shape := BoxShape3D.new()
			shape.size = Vector3(2.0, 2.4, 0.5)
			var col := CollisionShape3D.new()
			col.shape = shape
			col.transform = Transform3D(Basis(Vector3.UP, turn), OrcLand.spot(p, 1.0))
			body.add_child(col)
	c.add_child(body)
	c.look.scatter(OrcLook.cross_stakes(), crosses, OrcLook.wood_material(), 170.0)
	# Wrecks: a broken catapult, two smashed carts. Arrows, shields, bones and wheels lie everywhere.
	var k := OrcKit.new(c, "Wrecks")
	k.put(OrcLand.spot(Vector2(366, 150), -0.35), 2.7, Vector3(0.12, 0, 0.22))
	OrcCatapult.frame(k)
	k.log_(Vector3(0.3, 1.2, 1.0), Vector3(-1.6, 0.6, -4.2), 0.17, "wood")
	for w: Array in [[Vector2(398, 120), 0.5, 0.3], [Vector2(331, 55), -0.6, -0.4]]:
		k.put(OrcLand.spot(w[0], 0.2), w[1], Vector3(0.1, 0, w[2]))
		k.box(Vector3(0, 0.75, 0), Vector3(2.6, 0.2, 5.0), "burnt")
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 1.25, 1.3, 0.3 * s), Vector3(0.14, 0.95, 4.2), "burnt", Vector3(0, 0, s * -0.12))
			k.wheel(Vector3(s * 1.6, 0.6, 1.5), 0.8, "burnt", Vector3(0, 0, s * 0.2))
		k.wheel(Vector3(3.4, 0.1, -1.6), 0.8, "burnt", Vector3(0, 0.4, PI * 0.45))
		for i in 3:
			k.log_(Vector3(-0.9 + i * 0.9, 0.9, -2.2), Vector3(-1.1 + i, 2.7 - i * 0.5, -1.9), 0.08, "burnt")
		k.solid(Vector3(0, 1.0, 0), Vector3(3.0, 2.0, 5.0))
	c.look.fire(OrcLand.spot(Vector2(399.5, 116.6)), 1.1)
	c.look.smoke(OrcLand.spot(Vector2(398, 120), 1.4), 1.2)
	c.look.smoke(OrcLand.spot(Vector2(331, 55), 1.2), 0.8)
	c.look.fire(OrcLand.spot(Vector2(364, 100)), 0.8)
	for i in 250:
		var p := OrcLand.BATTLE + Vector2(rng.randf_range(-58, 60), rng.randf_range(-76, 92))
		if i % 3 == 0:  # plenty along the road
			p = Vector2(436, 48).lerp(Vector2(310, 143), rng.randf()) + Vector2(rng.randf_range(-13, 13), rng.randf_range(-13, 13))
		if OrcLand.track_distance(p) < 0.2 and i % 4 != 0 or OrcLand.ditch_distance(p) < 11.0 or not OrcLand.BOUNDS.grow(-12).has_point(p):
			continue
		k.put(OrcLand.spot(p), rng.randf() * TAU)
		match i % 8:
			0, 1, 2:  # arrows in the ground
				for n in rng.randi_range(1, 4):
					var foot := Vector3(rng.randf_range(-0.8, 0.8), -0.1, rng.randf_range(-0.8, 0.8))
					var tip := foot + Vector3(rng.randf_range(0.15, 0.4), 0.85, rng.randf_range(-0.1, 0.1))
					k.log_(foot, tip, 0.018, "wood", -1.0, 4)
					k.box(tip - Vector3(0.04, 0.09, 0), Vector3(0.1, 0.18, 0.012), "bone", Vector3(0, 0, -0.3))
			3:  # a shield
				k.ball(Vector3(0, 0.12, 0), Vector3(0.55, 0.09, 0.55), "rust" if rng.randf() < 0.5 else "wood", 10, 4, Vector3(rng.randf_range(-0.5, 0.5), 0, 0.2))
				k.ball(Vector3(0, 0.2, 0), Vector3(0.14, 0.1, 0.14), "iron", 7, 4)
			4:  # bones
				k.skull(Vector3(0, 0.1, 0), 0.5, Vector3(0.3, 0, rng.randf_range(-0.5, 0.5)))
				for n in 3:
					k.log_(Vector3(0.4 + n * 0.14, 0.06, -0.3), Vector3(0.5 + n * 0.1, 0.06, 0.4), 0.03, "bone", -1.0, 5)
			5:  # a spear with a rag
				k.log_(Vector3(0, -0.3, 0), Vector3(0.35, 2.7, 0.1), 0.04, "wood", -1.0, 5)
				k.sheet(Vector3(0.3, 2.4, 0.1), Vector3(1.1, 2.2, 0.25), Vector3(0.95, 1.5, 0.1), Vector3(0.2, 1.6, 0.06), "red")
			6:  # a wheel half in the mud
				k.wheel(Vector3(0, 0.15, 0), 0.75, "wood", Vector3(0, 0, rng.randf_range(0.0, 0.5)))
			7:
				for n in 4:
					k.box(Vector3(rng.randf_range(-1, 1), 0.06, rng.randf_range(-1, 1)), Vector3(0.2, 0.07, rng.randf_range(0.6, 1.6)), "dark", rng.randf() * TAU)
	k.done()


# --- The three crossings ---------------------------------------------------------------------------------

## Boards running down into the mud at both ends of a crossing, so you can step onto it.
static func _ramps(k: OrcKit, wide: float, half: float) -> void:
	for s: float in [-1.0, 1.0]:
		var tilt := Vector3(s * 0.2, 0, 0)
		k.solid(Vector3(0, -0.28, s * (half + 1.45)), Vector3(wide, 0.3, 3.2), tilt)
		for i in roundi(wide / 0.6):
			k.box(Vector3(-wide * 0.5 + 0.3 + i * 0.6, -0.2, s * (half + 1.4)), Vector3(0.52, 0.1, 3.0 + 0.25 * (i % 3)), "dark" if i % 3 == 1 else "wood", tilt)


static func _drawbridge(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "Drawbridge")
	var rng := _rng(4)
	var a := Vector2(308, 144)
	var b := Vector2(276, 164)
	var way := b - a
	k.put(OrcLand.level(Vector2(294.5, 152.4)), yaw(way))
	k.solid(Vector3(0, -0.12, 0), Vector3(8.4, 0.5, 26.0))
	_ramps(k, 8.0, 13.0)
	var z := -12.8
	while z < 12.9:
		k.box(Vector3(rng.randf_range(-0.12, 0.12), 0.06, z), Vector3(8.4 + rng.randf_range(-0.3, 0.3), 0.16, 0.56), "wood" if rng.randf() < 0.7 else "dark", rng.randf_range(-0.02, 0.02))
		z += 0.62
	for s: float in [-1.0, 0.0, 1.0]:
		k.box(Vector3(s * 3.5, -0.32, 0), Vector3(0.5, 0.5, 26.0), "dark")
		for at: float in [-4.5, 4.5]:
			k.log_(Vector3(s * 3.4, -5.0, at), Vector3(s * 3.4, -0.3, at), 0.3, "dark")
	for s: float in [-1.0, 1.0]:
		# The towers on the fort's side, with chains to the middle of the bridge.
		for at: float in [12.2, 15.0]:
			k.log_(Vector3(s * 5.3, -1.0, at), Vector3(s * 5.1, 8.2, at), 0.34, "dark", 0.28, 8)
		k.box(Vector3(s * 5.2, 6.6, 13.6), Vector3(1.5, 0.2, 3.8), "wood")
		k.box(Vector3(s * 5.2, 3.2, 13.6), Vector3(0.3, 3.2, 2.8), "wood")
		k.solid(Vector3(s * 5.2, 3.0, 13.6), Vector3(1.2, 7.0, 3.6))
		k.skull(Vector3(s * 5.1, 8.5, 12.2), 1.1, Vector3(0, PI, 0), true)
		for i in 13:  # chain
			var p := Vector3(s * 5.1, 7.4, 12.2).lerp(Vector3(s * 4.1, 0.3, -1.0), (i + 0.5) / 13.0)
			k.box(p, Vector3(0.16, 0.16, 0.95), "iron", Vector3(0.49, 0, PI * 0.25 * (i % 2)))
		k.log_(Vector3(s * 4.3, 0.1, -12.5), Vector3(s * 4.3, 1.4, -12.5), 0.2, "dark")
		k.solid(Vector3(s * 4.4, 0.75, 0), Vector3(0.25, 1.3, 24.0))  # (you can't step off its side by accident)
		for i in 6:
			k.log_(Vector3(s * 4.2, 0.0, -10.0 + i * 4.0), Vector3(s * 4.2, 1.2, -10.0 + i * 4.0), 0.1, "wood")
		k.log_(Vector3(s * 4.2, 1.05, -12.5), Vector3(s * 4.2, 0.95, 12.0), 0.06, "sack", -1.0, 5)
	k.log_(Vector3(-5.6, 7.7, 13.6), Vector3(5.6, 7.7, 13.6), 0.28, "wood", -1.0, 8)
	k.done()
	c.look.fire(OrcLand.spot(Vector2(277, 173)), 0.9)


## A siege tower that fell across the ditch. You walk over its back wall, between its broken sides.
static func _siege_tower(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "SiegeTower")
	var rng := _rng(5)
	k.put(OrcLand.level(Vector2(291.8, 40.2)), yaw(Vector2(-1, 0.06)))
	k.solid(Vector3(0, -0.12, 0), Vector3(6.2, 0.5, 28.0))
	_ramps(k, 5.8, 14.0)
	var z := -14.0
	while z < 14.0:
		if rng.randf() < 0.94:
			k.box(Vector3(rng.randf_range(-0.15, 0.15), 0.07, z), Vector3(6.4 + rng.randf_range(-0.5, 0.4), 0.15, 0.7), "wood" if rng.randf() < 0.6 else "dark", rng.randf_range(-0.05, 0.05))
		z += 0.8
	for s: float in [-1.0, 1.0]:
		for up: float in [0.0, 4.4]:
			k.box(Vector3(s * 3.3, up, -1.0 if up > 0.0 else 0.0), Vector3(0.42, 0.42, 22.0 if up > 0.0 else 28.0), "dark", Vector3(0.02 * s, 0, 0))
		for i in 6:
			var at := -12.0 + i * 4.6
			k.box(Vector3(s * 3.3, 2.2, at), Vector3(0.34, 4.6, 0.34), "dark", Vector3(rng.randf_range(-0.08, 0.08), 0, 0))
			if i < 5:
				k.log_(Vector3(s * 3.3, 0.3, at), Vector3(s * 3.3, 4.2, at + 4.6), 0.12, "wood")
				for n in 4:
					if rng.randf() < 0.55:
						k.box(Vector3(s * 3.42, 0.7 + n * 1.0, at + 2.3), Vector3(0.1, 0.8, 4.5), "wood", Vector3(rng.randf_range(-0.05, 0.05), 0, 0))
		k.solid(Vector3(s * 3.35, 2.2, 0), Vector3(0.5, 4.6, 25.0))
		for at: float in [-12.4, -8.4]:
			k.wheel(Vector3(s * 4.4, 1.2, at), 1.7, "dark")
	for i in 4:  # what's left of the floors, over your head
		k.box(Vector3(0, 4.4, -10.0 + i * 5.2), Vector3(6.6, 0.3, 0.34), "dark")
	for i in 5:
		k.box(Vector3(rng.randf_range(-2, 2), 4.65, -9.0 + i * 4.0), Vector3(2.6, 0.1, 1.1), "wood", rng.randf_range(-0.6, 0.6))
	k.sheet(Vector3(-3.3, 4.5, 4.0), Vector3(-3.3, 4.5, 9.0), Vector3(-3.6, 1.9, 8.5), Vector3(-3.6, 2.6, 4.2), "hide")
	for s: float in [-2.2, 2.2]:
		for at: float in [-4.5, 4.5]:
			k.log_(Vector3(s, -5.0, at), Vector3(s, -0.2, at), 0.26, "dark")
	k.done()


## Loose planks on two logs.
static func _planks(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "Planks")
	var rng := _rng(6)
	k.put(OrcLand.level(Vector2(248, 325)), yaw(Vector2(-1, 0.04)))
	k.solid(Vector3(0, -0.12, 0), Vector3(4.0, 0.46, 25.0))
	_ramps(k, 3.8, 12.5)
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * 1.2, -0.28, -12.8), Vector3(s * 1.25, -0.3, 12.8), 0.28, "dark", -1.0, 8)
		for at: float in [-4.2, 4.2]:
			k.log_(Vector3(s * 1.4, -5.0, at), Vector3(s * 1.2, -0.4, at), 0.2, "dark")
	var z := -12.2
	while z < 12.4:
		k.box(Vector3(rng.randf_range(-0.35, 0.35), 0.06 + rng.randf() * 0.04, z), Vector3(4.2 + rng.randf_range(-0.6, 0.9), 0.09, rng.randf_range(0.45, 0.8)), "wood", rng.randf_range(-0.13, 0.13))
		z += rng.randf_range(0.8, 1.05)
	k.done()


static func _catapult_hill(c: OrcCamp) -> void:
	var aim := Vector2(350, 90)
	for p: Vector2 in [Vector2(203, 27), Vector2(217, 22), Vector2(229, 32)]:
		c.catapults.append(OrcCatapult.make(c, OrcLand.spot(p), yaw(aim - p)))
	var k := OrcKit.new(c, "CatapultHill")
	var rng := _rng(7)
	for heap: Vector2 in [Vector2(207, 37), Vector2(223, 30), Vector2(211, 20)]:
		k.put(OrcLand.spot(heap), rng.randf())
		for s: Array in [[-0.6, 0.4, 0], [0.6, 0.4, 0.1], [0, 0.4, 1.0], [0, 1.2, 0.35], [1.3, 0.35, 1.1]]:
			k.stone(Vector3(s[0], s[1], s[2]), Vector3.ONE * rng.randf_range(1.1, 1.4), rng.randf() * 6.0)
		k.solid(Vector3(0.2, 0.7, 0.4), Vector3(2.4, 1.6, 2.2))
	k.put(OrcLand.spot(Vector2(199, 38)), 0.6)
	_tent(k, "hide", 3.0)
	k.put(OrcLand.spot(Vector2(232, 22)), 0.0)  # a lookout post
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		k.log_(Vector3(s.x * 1.7, -0.5, s.y * 1.7), Vector3(s.x * 1.2, 6.2, s.y * 1.2), 0.18, "dark")
	k.box(Vector3(0, 4.2, 0), Vector3(3.2, 0.18, 3.2), "wood")
	k.sheet(Vector3(-1.6, 6.4, -1.6), Vector3(1.6, 6.2, -1.6), Vector3(1.6, 6.0, 1.6), Vector3(-1.6, 6.2, 1.6), "red")
	k.solid(Vector3(0, 2.0, 0), Vector3(3.0, 5.0, 3.0))
	k.done()
	c.look.fire(OrcLand.spot(Vector2(214, 36)))


# --- The fort ----------------------------------------------------------------------------------------------

## The old castle's wall, with the holes filled up with logs.
static func _wall(c: OrcCamp, w: int) -> void:
	var k := OrcKit.new(c, "FortWall%d" % w)
	var rng := _rng(20 + w)
	var line: Array = OrcLand.WALLS[w]
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 8.0))
		for s in n:
			var p := a.lerp(b, s / float(n))
			var q := a.lerp(b, (s + 1) / float(n))
			if (s + i * 2 + w) % 3 == 1:
				_palisade(k, rng, p, q, 5.2)
			else:
				_stone_wall(k, rng, p, q, FORT_STONE, 0.62)
		# A stub of a tower at every corner.
		if i > 0:
			k.at = Transform3D.IDENTITY
			var tall := rng.randf_range(6.5, 9.5)
			k.log_(OrcLand.spot(a, -1.0), OrcLand.spot(a, tall), 2.3, "stone", 2.1, 12)
			for m in 7:
				if rng.randf() < 0.6:
					var d := Vector2.from_angle(TAU * m / 7.0) * 1.75
					k.box(OrcLand.spot(a + d, tall + 0.4), Vector3(0.9, 1.0 + rng.randf() * 0.6, 0.6), "stone", yaw(d) + PI * 0.5)
			k.solid_round(OrcLand.spot(a, -1.0), 2.2, tall + 1.0)
		# Stakes leaning outwards, in front of it.
		var out := (b - a).normalized().orthogonal()
		if out.dot((a + b) * 0.5 - OrcLand.FORT) < 0.0:
			out = -out
		for s in roundi(a.distance_to(b) / 2.6):
			var p := a.lerp(b, (s + rng.randf()) / (a.distance_to(b) / 2.6)) + out * rng.randf_range(2.4, 3.6)
			if OrcLand.track_distance(p) > 2.0:
				k.at = Transform3D.IDENTITY
				k.log_(OrcLand.spot(p, -0.3), OrcLand.spot(p + out * 1.5, 1.9), 0.13, "wood", 0.0, 5)
	k.done()


## The two gates: a stone arch over the road, walls on both sides and the four wooden towers.
static func _gates(c: OrcCamp) -> void:
	for g: Array in [["East", Vector2(260, 163), Vector2(267, 190), Vector2(276, 164), Vector2(244, 182)], ["West", Vector2(139, 222), Vector2(154, 242), Vector2(132, 252), Vector2(166, 228)]]:
		var k := OrcKit.new(c, "Gate" + String(g[0]))
		var rng := _rng(30 + String(g[0]).length())
		var a: Vector2 = g[1]
		var b: Vector2 = g[2]
		var mid: Vector2 = Geometry2D.line_intersects_line(a, (b - a).normalized(), g[3], ((g[4] as Vector2) - g[3]).normalized())
		var way := (b - a).normalized()
		var half := 4.4
		_stone_wall(k, rng, a, mid - way * (half + 1.4), FORT_STONE, 0.35)
		_stone_wall(k, rng, mid + way * (half + 1.4), b, FORT_STONE, 0.5)
		var inward := (OrcLand.FORT - mid).normalized()
		k.put(OrcLand.spot(mid), yaw(inward))
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * (half + 0.9), 2.4, 0), Vector3(1.9, 7.0, 2.6), "stone", 0.0, true)
		var stones := 11
		for i in stones:  # the arch
			var t0 := PI * i / stones
			var t1 := PI * (i + 1) / stones
			var r0 := half
			var r1 := half + 1.5
			var p0 := Vector3(cos(t0) * r0, 3.6 + sin(t0) * 3.0, 0)
			var p1 := Vector3(cos(t1) * r0, 3.6 + sin(t1) * 3.0, 0)
			var p2 := Vector3(cos(t1) * r1, 3.6 + sin(t1) * 4.6, 0)
			var p3 := Vector3(cos(t0) * r1, 3.6 + sin(t0) * 4.6, 0)
			var z := Vector3(0, 0, 1.05)
			k.quad(k.at * (p0 + z), k.at * (p1 + z), k.at * (p2 + z), k.at * (p3 + z), k.at.basis.z, "stone")
			k.quad(k.at * (p0 - z), k.at * (p1 - z), k.at * (p2 - z), k.at * (p3 - z), -k.at.basis.z, "stone")
			k.quad(k.at * (p0 - z), k.at * (p1 - z), k.at * (p1 + z), k.at * (p0 + z), k.at.basis * -(p0 + p1 - Vector3(0, 7.2, 0)), "stone")
			k.quad(k.at * (p3 - z), k.at * (p2 - z), k.at * (p2 + z), k.at * (p3 + z), k.at.basis * (p2 + p3 - Vector3(0, 7.2, 0)), "stone")
		k.skull(Vector3(0, 8.9, -0.9), 3.0, Vector3(0, PI, 0), true)
		for s: float in [-1.0, 1.0]:  # gate doors, hanging open
			k.box(Vector3(s * (half + 0.1), 2.1, 2.9), Vector3(0.22, 4.2, 3.8), "wood", s * 0.12, true)
			for up: float in [0.9, 3.2]:
				k.box(Vector3(s * (half + 0.02), up, 2.9), Vector3(0.34, 0.25, 3.8), "iron", s * 0.12)
			k.sheet(Vector3(s * (half + 0.4), 5.4, -1.4), Vector3(s * (half + 1.6), 5.4, -1.4), Vector3(s * (half + 1.5), 2.2, -1.42), Vector3(s * (half + 0.5), 2.7, -1.42), "red")
		for p: Vector2 in [a, b]:
			k.put(OrcLand.spot(p), yaw(inward) + rng.randf_range(-0.1, 0.1))
			_watchtower(k, rng)
		k.done()
		for s: float in [-1.0, 1.0]:
			c.look.fire(OrcLand.spot(mid - inward * 4.5 + way * s * 6.6), 0.8)


static func _watchtower(k: OrcKit, rng: RandomNumberGenerator) -> void:
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		k.log_(Vector3(s.x * 2.5, -0.8, s.y * 2.5), Vector3(s.x * 2.1, 11.0, s.y * 2.1), 0.3, "dark", 0.24, 8)
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		k.log_(b * Vector3(-2.4, 0.4, 2.4), b * Vector3(2.2, 6.8, 2.2), 0.14, "wood")
		for i in 6:
			k.box(b * Vector3(rng.randf_range(-0.1, 0.1), 0.6 + i * 1.12, 2.4), Vector3(4.6, 0.9 + rng.randf() * 0.15, 0.14), "wood" if i % 3 else "dark", Vector3(0, side * PI * 0.5, rng.randf_range(-0.03, 0.03)))
		for i in 5:
			k.log_(b * Vector3(-2.2 + i * 1.1, 7.3, 2.7), b * Vector3(-2.3 + i * 1.15, 9.2 + rng.randf() * 0.5, 2.95), 0.17, "wood", 0.0, 6)
	k.box(Vector3(0, 7.3, 0), Vector3(5.8, 0.25, 5.8), "wood")
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		k.sheet(b * Vector3(-3.0, 10.6, 3.0), b * Vector3(3.0, 10.6, 3.0), Vector3(0, 13.4, 0), Vector3(0, 13.4, 0), "hide")
	k.log_(Vector3(0, 13.0, 0), Vector3(0, 15.4, 0), 0.08, "dark")
	k.sheet(Vector3(0, 15.3, 0), Vector3(1.9, 15.0, 0.3), Vector3(1.6, 14.2, 0.1), Vector3(0, 14.3, 0), "red")
	k.solid(Vector3(0, 3.6, 0), Vector3(5.2, 9.0, 5.2))


## What's left of the castle: a round tower with half a roof on posts, and a tall broken corner of the keep.
static func _castle(c: OrcCamp) -> void:
	var rng := _rng(40)
	var k := OrcKit.new(c, "RoundTower")
	k.put(OrcLand.spot(Vector2(163, 160)), 0.3)
	k.log_(Vector3(0, -1.0, 0), Vector3(0, 17.0, 0), 4.6, "stone", 4.2, 20)
	k.log_(Vector3(0, 16.4, 0), Vector3(0, 17.4, 0), 4.7, "stone", 4.7, 20)
	for i in 10:
		var d := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0))
		if i % 10 not in [3, 4]:
			k.box(d * 4.3 + Vector3(0, 18.0, 0), Vector3(0.7, 1.3, 1.5), "stone", -TAU * i / 10.0)
		if i % 2 == 0 and i != 4:
			k.log_(d * 3.6 + Vector3(0, 17.2, 0), d * 3.7 + Vector3(0, 20.8, 0), 0.17, "dark")
	for i in 14:  # the roof, with a hole in it
		if i in [4, 5, 9]:
			continue
		var d0 := Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0))
		var d1 := Vector3(cos(TAU * (i + 1) / 14.0), 0, sin(TAU * (i + 1) / 14.0))
		k.sheet(d0 * 5.4 + Vector3(0, 20.3, 0), d1 * 5.4 + Vector3(0, 20.3, 0), d1 * 0.3 + Vector3(0, 23.8, 0), d0 * 0.3 + Vector3(0, 23.8, 0), "dark")
	for i in 5:
		var a := 0.5 + i * 1.3
		k.box(Vector3(cos(a) * 4.42, 4.0 + i * 2.6, sin(a) * 4.42), Vector3(0.3, 1.7, 0.55), "black", -a)
	k.solid_round(Vector3(0, -1.0, 0), 4.6, 22.0)
	k.done()
	k = OrcKit.new(c, "OldKeep")
	# Two walls of the keep meet at the back; the orcs pulled the rest down.
	var corner := Vector2(184, 145)
	for leg: Array in [[Vector2(0.86, 0.5), 17.0, 15.0], [Vector2(-0.5, 0.86), 13.0, 12.0]]:
		var d: Vector2 = leg[0]
		var long: float = leg[1]
		var top: float = leg[2]
		var n := roundi(long / 1.3)
		for i in n:
			var p := corner + d * (i + 0.5) * long / n
			var t := (i + 0.5) / n
			var h := top * (1.0 - 0.75 * pow(t, 1.5)) + rng.randf_range(-1.3, 1.3)
			var hole := i % 4 == 2
			k.at = Transform3D.IDENTITY
			var turn := yaw(d)
			for part: Array in ([[-1.0, 2.6], [4.6, 7.4], [9.4, h]] if hole else [[-1.0, h]]):
				var lo: float = part[0]
				var hi := minf(part[1], h)
				if hi > lo:
					k.box(OrcLand.spot(p, (lo + hi) * 0.5), Vector3(1.5, hi - lo, long / n + 0.04), "stone", turn)
			if i % 3 == 0 and h > 8.0:
				k.box(OrcLand.spot(p + d.orthogonal() * (1.4 if d.x > 0.0 else -1.4), 6.3), Vector3(1.6, 0.4, long / n), "stone", turn)
		_solid_line(k, corner, corner + d * long, 1.6, top)
	for i in 34:
		var p := corner + Vector2(rng.randf_range(-6, 16), rng.randf_range(1, 15))
		if p.distance_to(Vector2(206, 178)) < 13.0:
			continue
		var size := rng.randf_range(0.4, 1.4)
		k.at = Transform3D.IDENTITY
		k.box(OrcLand.spot(p, size * 0.15), Vector3(size * 1.3, size * 0.8, size), "stone", Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)), size > 1.0)
	k.done()
	# The breach: logs and stones lying about where a wall was.
	k = OrcKit.new(c, "Breach")
	for i in 16:
		var p := Vector2(214.5, 146) + Vector2(rng.randf_range(-11, 11), rng.randf_range(-6, 9))
		if OrcLand.track_distance(p) < 1.6:
			continue
		k.put(OrcLand.spot(p), rng.randf() * TAU)
		if i % 2 == 0:
			k.log_(Vector3(-2.2, 0.2, 0), Vector3(2.2, 0.35 + rng.randf() * 0.8, 0.3), 0.24, "wood")
		else:
			k.box(Vector3(0, 0.3, 0), Vector3(1.3, 0.9, 1.0), "stone", Vector3(rng.randf_range(-0.4, 0.4), 0, 0.2), true)
	# The drain: a round stone mouth under the wall, with a bent grate.
	k.put(OrcLand.spot(Vector2(201, 255.5)), yaw(Vector2(0, 1)))
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		k.box(Vector3(cos(a) * 2.5, 0.4 + sin(a) * 2.6, 0), Vector3(1.1, 0.9, 2.6), "stone", Vector3(0, 0, a))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 4.6, 1.8, 0), Vector3(3.4, 5.0, 1.6), "stone", 0.0, true)
		k.box(Vector3(s * 2.55, 0.2, 0), Vector3(1.0, 1.4, 2.6), "stone", 0.0, true)
		k.log_(Vector3(s * 1.7, 0.0, 1.5), Vector3(s * 2.5, 2.4, 2.1), 0.07, "iron")
	k.box(Vector3(0, 3.7, 0), Vector3(7.0, 1.6, 1.6), "stone")
	k.solid(Vector3(0, 4.0, 0), Vector3(7.0, 1.6, 2.4))
	k.done()


## The Big Orc: a giant statue of the chief, made of whatever they could find. One arm fell off again.
static func _big_orc(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "BigOrc")
	var rng := _rng(50)
	k.put(OrcLand.spot(Vector2(206, 178)), yaw(Vector2(262, 172) - Vector2(206, 178)))
	for i in 9:  # its base: logs
		k.log_(Vector3(-4.6 + i * 1.15, 0.3, -3.4), Vector3(-4.6 + i * 1.15, 0.3, 3.4), 0.6, "dark", -1.0, 8)
	for i in 7:
		k.log_(Vector3(-4.6, 1.2, -3.0 + i), Vector3(4.6, 1.2, -3.0 + i), 0.5, "wood", -1.0, 8)
	k.solid(Vector3(0, 0.8, 0), Vector3(10.6, 2.2, 7.2))
	for s: float in [-1.0, 1.0]:
		k.bent([Vector3(s * 2.0, 1.4, 0.3), Vector3(s * 1.9, 4.0, 0.5), Vector3(s * 1.2, 6.4, 0)], [1.15, 1.2, 1.3], "wood", 10)
		k.box(Vector3(s * 2.1, 2.0, 0.9), Vector3(2.2, 1.2, 3.4), "dark")
	k.bent([Vector3(0, 5.8, 0), Vector3(0, 7.6, 0.2), Vector3(0, 10.0, 0.1), Vector3(0, 11.6, -0.1)], [1.8, 2.5, 2.9, 1.9], "wood", 12)
	for up: float in [6.5, 8.6, 10.4]:  # iron bands hold it together
		var r := 2.35 if up < 7.0 else (2.82 if up < 9.0 else 2.85)
		k.log_(Vector3(0, up - 0.2, 0.15), Vector3(0, up + 0.2, 0.15), r, "iron", r, 14)
	for i in 26:  # shields and planks nailed on
		var a := rng.randf() * TAU
		var up := rng.randf_range(6.4, 10.8)
		k.box(Vector3(cos(a) * 2.75, up, sin(a) * 2.75 + 0.1), Vector3(rng.randf_range(0.6, 1.5), rng.randf_range(0.5, 1.6), 0.16), ["rust", "wood", "dark", "iron"][i % 4], Vector3(rng.randf_range(-0.1, 0.1), PI * 0.5 - a, rng.randf_range(-0.4, 0.4)))
	# The head: green, with tusks made of tree trunks and lanterns for eyes.
	k.ball(Vector3(0, 13.4, 0.5), Vector3(1.85, 1.75, 1.8), "skin", 14, 9)
	k.box(Vector3(0, 12.35, 1.35), Vector3(2.9, 1.1, 1.9), "skin")
	k.box(Vector3(0, 14.1, 2.0), Vector3(2.7, 0.5, 0.7), "skin", Vector3(0.25, 0, 0))
	k.ball(Vector3(0, 13.3, 2.35), Vector3(0.45, 0.4, 0.4), "skin", 8, 5)
	k.box(Vector3(0, 12.6, 2.32), Vector3(1.9, 0.14, 0.1), "black")
	for s: float in [-1.0, 1.0]:
		k.bent([Vector3(s * 0.85, 12.2, 2.2), Vector3(s * 1.15, 12.9, 2.7), Vector3(s * 1.1, 14.0, 2.75)], [0.3, 0.24, 0.0], "bone", 8)
		k.log_(Vector3(s * 1.7, 13.7, 0.3), Vector3(s * 3.1, 14.5, -0.3), 0.5, "skin", 0.0, 7)
		k.ball(Vector3(s * 0.68, 13.65, 2.18), Vector3.ONE * 0.3, "eyes", 8, 5)
	for i in 6:  # a crown of swords
		var a := TAU * i / 6.0
		k.box(Vector3(cos(a) * 1.4, 15.4, 0.5 + sin(a) * 1.4), Vector3(0.34, 1.9, 0.08), "iron", Vector3(0, -a + PI * 0.5, 0))
	k.log_(Vector3(0, 14.5, 0.5), Vector3(0, 14.95, 0.5), 1.62, "iron", 1.62, 12)
	# The arm it still has, holding a club up.
	k.bent([Vector3(2.4, 10.7, 0), Vector3(4.4, 9.9, 0.7), Vector3(5.2, 12.4, 2.0)], [1.2, 0.95, 0.75], "wood", 9)
	k.ball(Vector3(5.2, 12.9, 2.1), Vector3.ONE * 1.0, "skin", 9, 6)
	k.log_(Vector3(5.3, 11.6, 2.8), Vector3(4.9, 18.2, 0.4), 0.36, "dark", 0.95, 9)
	for i in 8:
		var a := i * 2.4
		var p := Vector3(5.0, 15.2 + i * 0.35, 1.5 - i * 0.12)
		k.log_(p, p + Vector3(cos(a), 0.2, sin(a)) * 1.6, 0.14, "iron", 0.0, 5)
	# The other shoulder is torn off; the arm lies next to it.
	k.ball(Vector3(-2.5, 10.7, 0), Vector3(0.9, 1.1, 1.0), "dark", 9, 5)
	for i in 7:
		k.log_(Vector3(-2.8, 10.7, 0), Vector3(-3.9 - rng.randf() * 0.5, 10.2 + rng.randf() * 1.4, rng.randf_range(-0.8, 0.8)), 0.13, "wood", 0.0, 5)
	k.put(OrcLand.spot(Vector2(191, 170)), 2.0)
	k.bent([Vector3(0, 0.9, -4.0), Vector3(0.3, 0.95, -0.4), Vector3(-0.6, 0.8, 3.4)], [1.15, 0.95, 0.75], "wood", 9)
	k.ball(Vector3(-0.7, 0.9, 4.1), Vector3.ONE * 1.0, "skin", 9, 6)
	for i in 4:
		k.log_(Vector3(-1.1 + i * 0.3, 0.9 + 0.2 * (i % 2), 4.8), Vector3(-1.5 + i * 0.5, 0.4, 6.0), 0.24, "skin", 0.16, 6)
	k.solid(Vector3(0, 0.9, 0.4), Vector3(2.2, 2.0, 10.0))
	# The scaffold they never take down.
	k.put(OrcLand.spot(Vector2(206, 178)), yaw(Vector2(262, 172) - Vector2(206, 178)))
	for z: float in [-5.0, -2.0]:
		for x: float in [-6.4, -4.2]:
			k.log_(Vector3(x, -0.5, z), Vector3(x + 0.1, 12.0, z), 0.13, "wood", -1.0, 5)
	for up: float in [3.4, 7.0, 10.4]:
		k.box(Vector3(-5.3, up, -3.5), Vector3(2.8, 0.14, 4.2), "wood", rng.randf_range(-0.06, 0.06))
		k.log_(Vector3(-6.5, up - 3.2, -5.1), Vector3(-6.5, up, -1.9), 0.08, "wood", -1.0, 4)
	for i in 20:
		k.box(Vector3(-5.3, 0.4 + i * 0.5, -5.15), Vector3(0.7, 0.07, 0.08), "wood")
	for x: float in [-6.4, -4.2]:
		for z: float in [-5.0, -2.0]:
			k.solid_round(Vector3(x, -0.5, z), 0.2, 6.0)
	k.done({"eyes": OrcKit.glow(Color(1.0, 0.75, 0.2), 3.0)})
	c.look.lamp(OrcLand.spot(Vector2(210, 177.6), 13.6), Color(1.0, 0.7, 0.25), 2.0, 9.0)


## The chief's hall: a long roof on crooked posts, open at the front, with his throne inside.
static func _hall(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "ChiefsHall")
	var rng := _rng(60)
	var at := Vector2(168, 190)
	k.put(OrcLand.spot(at), yaw(Vector2(206, 200) - at))
	var w := 6.2
	var l := 10.5
	for i in 6:
		var z := -l + i * (l * 2.0 / 5.0)
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * w, -0.6, z), Vector3(s * w, 4.4, z), 0.34, "dark", 0.28, 8)
			k.log_(Vector3(s * (w + 1.4), 3.6, z), Vector3(-s * 0.7, 9.4, z), 0.24, "dark", 0.2, 7)  # the rafters cross at the top
			k.solid_round(Vector3(s * w, -0.6, z), 0.36, 5.0)
		if i > 0 and i < 5:
			k.log_(Vector3(-w, 4.3, z), Vector3(w, 4.3, z), 0.22, "wood")
	k.log_(Vector3(0, 8.7, -l - 1.5), Vector3(0, 8.9, l + 1.8), 0.28, "dark")
	for s: float in [-1.0, 1.0]:  # the roof: boards and hides in rows
		for row in 5:
			var t0 := row / 5.0
			var t1 := (row + 1.15) / 5.0
			var z := -l - 1.0
			while z < l + 0.9:
				var wide := rng.randf_range(1.2, 2.2)
				if rng.randf() < 0.94:
					var a := Vector3(s * 0.2, 8.95, 0).lerp(Vector3(s * (w + 1.5), 3.75, 0), t0)
					var b := Vector3(s * 0.2, 8.95, 0).lerp(Vector3(s * (w + 1.5), 3.75, 0), t1)
					k.sheet(a + Vector3(0, 0.06, z), a + Vector3(0, 0.06, z + wide), b + Vector3(0, 0.2, z + wide + rng.randf_range(-0.1, 0.1)), b + Vector3(0, 0.2, z), "hide" if rng.randf() < 0.35 else ("dark" if rng.randf() < 0.5 else "wood"))
				z += wide * 0.94
		for i in 5:  # the side walls
			var z := -l + (i + 0.5) * l * 0.4
			k.box(Vector3(s * w, 1.9, z), Vector3(0.25, 3.8, l * 0.4 - 0.5), "stone" if i % 2 == 0 else "wood")
		k.solid(Vector3(s * w, 2.2, 0), Vector3(0.6, 5.0, l * 2.0))
	k.box(Vector3(0, 2.6, -l), Vector3(w * 2.0, 5.4, 0.4), "wood", 0.0, true)
	for i in 3:  # skull over the way in, horns on the gable
		k.log_(Vector3(0, 8.4 - i * 1.3, l + 1.2), Vector3(0, 8.4 - i * 1.3, l + 1.2) + Vector3(0.01, 0.01, 0), 0.01, "bone")
	k.skull(Vector3(0, 7.2, l + 1.2), 3.4, Vector3.ZERO, true)
	# The throne on its step, a red rag on the floor, a table.
	k.box(Vector3(0, 0.25, -l + 2.4), Vector3(5.0, 0.6, 3.8), "stone", 0.0, true)
	k.box(Vector3(0, 1.1, -l + 2.2), Vector3(2.0, 1.1, 1.7), "dark")
	k.box(Vector3(0, 2.6, -l + 1.3), Vector3(2.2, 3.4, 0.35), "wood", Vector3(-0.1, 0, 0))
	k.solid(Vector3(0, 1.8, -l + 1.8), Vector3(2.2, 3.2, 2.2))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.05, 1.9, -l + 2.2), Vector3(0.3, 0.6, 1.7), "dark")
		k.skull(Vector3(s * 1.05, 2.35, -l + 3.0), 0.8)
		k.bent([Vector3(s * 0.9, 4.2, -l + 1.2), Vector3(s * 1.9, 4.8, -l + 1.2), Vector3(s * 2.0, 5.9, -l + 1.4)], [0.2, 0.16, 0.0], "bone")
	k.box(Vector3(0, 0.03, -1.0), Vector3(2.6, 0.04, 13.0), "red")
	k.box(Vector3(3.2, 0.95, 2.0), Vector3(1.7, 0.16, 5.6), "wood", 0.04, true)
	for z: float in [0.0, 4.0]:
		k.box(Vector3(3.2, 0.45, z), Vector3(1.3, 0.9, 0.2), "dark")
	for i in 7:
		k.log_(Vector3(2.8 + rng.randf() * 0.8, 1.03, -0.4 + i * 0.75), Vector3(2.8 + rng.randf() * 0.8, 1.06, 0.0 + i * 0.75), 0.05, "bone", -1.0, 5)
	k.done()
	c.look.fire(OrcLand.spot(at), 1.2)


static func _forge(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "Forge")
	var at := Vector2(237, 207.5)
	k.put(OrcLand.spot(at), yaw(Vector2(222, 196) - at))
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		k.log_(Vector3(s.x * 5.0, -0.5, s.y * 3.4), Vector3(s.x * 5.0, 3.6 if s.y > 0.0 else 4.8, s.y * 3.4), 0.26, "dark", -1.0, 8)
		k.solid_round(Vector3(s.x * 5.0, -0.5, s.y * 3.4), 0.28, 4.0)
	for i in 9:
		k.box(Vector3(-5.0 + i * 1.25, 4.3 + 0.05 * (i % 2), 0), Vector3(1.22, 0.1, 8.4), "dark" if i % 2 else "wood", Vector3(0.18, 0, 0))
	# The furnace.
	k.box(Vector3(-1.4, 1.3, -2.4), Vector3(4.2, 2.8, 2.4), "stone", 0.0, true)
	k.box(Vector3(-1.4, 4.6, -2.8), Vector3(1.8, 5.4, 1.4), "stone")
	k.box(Vector3(-1.4, 1.1, -1.2), Vector3(1.9, 1.1, 0.14), "fire")
	# The anvil on a stump, and what they're making.
	k.log_(Vector3(1.8, -0.2, 0.4), Vector3(1.8, 0.65, 0.4), 0.5, "wood", -1.0, 9)
	k.box(Vector3(1.8, 0.95, 0.4), Vector3(0.5, 0.35, 0.9), "iron")
	k.log_(Vector3(1.8, 1.0, 0.8), Vector3(1.8, 1.05, 1.4), 0.16, "iron", 0.0)
	k.solid(Vector3(1.8, 0.5, 0.4), Vector3(1.0, 1.2, 1.2))
	for i in 6:
		k.box(Vector3(4.6, 1.5, -2.6 + i * 0.75), Vector3(0.08, 2.0 + 0.2 * (i % 3), 0.28), "iron", Vector3(0, 0, 0.18))
	k.box(Vector3(4.9, 1.3, -0.8), Vector3(0.2, 0.2, 5.0), "wood")
	k.log_(Vector3(3.2, 0, -2.4), Vector3(3.2, 1.0, -2.4), 0.6, "dark", 0.66, 10)
	k.done({"fire": OrcKit.glow(Color(1.0, 0.4, 0.08), 4.0)})
	c.look.lamp(OrcLand.spot(at + Vector2(-2.5, -1.5), 1.8), Color(1.0, 0.5, 0.18), 3.4, 13.0)
	var out := (Vector2(222, 196) - at).normalized()
	c.look.smoke(OrcLand.spot(at - out * 2.8 - out.orthogonal() * -1.4, 7.6), 1.0)


## The smashing yard: a ring full of things they broke, with one cart still to do.
static func _yard(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "SmashingYard")
	var rng := _rng(70)
	var at := Vector2(224, 227)
	for i in 70:
		var p := at + Vector2.from_angle(rng.randf() * TAU) * 9.0 * sqrt(rng.randf())
		k.put(OrcLand.spot(p), rng.randf() * TAU)
		var tilt := Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		match i % 6:
			0, 1:
				k.box(Vector3(0, 0.15, 0), Vector3(0.25, 0.09, rng.randf_range(0.8, 2.2)), "wood", tilt)
			2:
				k.box(Vector3(0, 0.25, 0), Vector3(rng.randf_range(0.5, 1.0), 0.6, 0.7), "stone", tilt)
			3:  # a piece of a pot
				k.ball(Vector3(0, 0.15, 0), Vector3(0.4, 0.3, 0.4), "rust", 7, 4, tilt)
			4:
				k.box(Vector3(0, 0.45, 0), Vector3(0.6, 0.1, 0.6), "wood", tilt)
				for s: float in [-0.25, 0.25]:
					k.log_(Vector3(s, 0.4, 0.25), Vector3(s * 1.2, 0, 0.3), 0.05, "wood", -1.0, 4)
			5:
				k.box(Vector3(0, 0.2, 0), Vector3(0.9, 0.06, 0.6), "yellow" if i % 12 == 5 else "blue", tilt)
	k.put(OrcLand.spot(at + Vector2(1, 0)), 0.8, Vector3(0.08, 0, 0.12))
	k.box(Vector3(0, 1.0, 0), Vector3(2.2, 0.2, 4.0), "wood")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.05, 1.5, 0), Vector3(0.12, 0.8, 4.0), "wood")
	k.wheel(Vector3(1.35, 0.8, 1.0), 0.8, "wood")
	k.wheel(Vector3(-1.35, 0.8, -1.0), 0.8, "wood")
	k.solid(Vector3(0, 0.9, 0), Vector3(2.6, 1.8, 4.2))
	for i in 12:  # a low ring of posts
		var a := TAU * i / 12.0
		if i in [7, 8]:
			continue
		k.put(OrcLand.spot(at + Vector2.from_angle(a) * 10.5), -a)
		k.log_(Vector3(0, -0.3, 0), Vector3(0, 1.3, 0), 0.2, "dark")
		if i % 3 == 0:
			k.skull(Vector3(0, 1.6, 0), 0.9, Vector3(0, -PI * 0.5, 0))
	# The great cooking pot, next to it.
	k.put(OrcLand.spot(Vector2(200, 231)))
	k.ball(Vector3(0, 1.6, 0), Vector3(1.8, 1.5, 1.8), "iron", 14, 7)
	k.log_(Vector3(0, 2.3, 0), Vector3(0, 2.65, 0), 1.75, "iron", 1.85, 14)
	k.log_(Vector3(0, 2.6, 0), Vector3(0, 2.7, 0), 1.6, "soup", 1.6, 14)
	for s: float in [0.3, 2.4, 4.5]:
		k.log_(Vector3(cos(s) * 2.3, -0.2, sin(s) * 2.3), Vector3(cos(s) * 1.3, 0.9, sin(s) * 1.3), 0.2, "iron")
	k.log_(Vector3(0.4, 2.0, 0), Vector3(2.0, 4.2, 0.6), 0.09, "wood")
	k.log_(Vector3(-0.5, 2.4, 0.4), Vector3(-0.9, 3.5, 0.6), 0.09, "bone")
	k.solid_round(Vector3(0, -0.3, 0), 1.9, 3.2)
	k.done({"soup": OrcKit.glow(Color(0.35, 0.5, 0.12), 0.35)})
	c.look.fire(OrcLand.spot(Vector2(200, 231)), 1.3)
	c.look.smoke(OrcLand.spot(Vector2(200, 231), 2.8), 0.5)


## A tent of hides on crossed poles, open in front (+z).
static func _tent(k: OrcKit, kind: String, r: float) -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [-r, 0.0, r]:
			k.log_(Vector3(side * r * 0.85, -0.3, z), Vector3(-side * 0.35, r * 1.32, z), 0.08, "dark", -1.0, 5)
		for i in 4:
			var z0 := -r + i * r * 0.5
			var a := Vector3(0, r * 1.06 + 0.1, z0)
			var low := Vector3(side * (r * 0.83 + 0.08 * (i % 2)), 0.05, z0)
			k.sheet(a, a + Vector3(0, 0.05 * (i % 2), r * 0.52), low + Vector3(0, 0, r * 0.52), low, kind)
		k.solid(Vector3(side * r * 0.5, r * 0.5, 0), Vector3(0.2, r * 1.35, r * 2.0), Vector3(0, 0, side * 0.66))
	k.log_(Vector3(0, r * 1.08, -r - 0.3), Vector3(0, r * 1.08, r + 0.4), 0.07, "dark", -1.0, 5)
	k.sheet(Vector3(0, r * 1.06, -r), Vector3(0, r * 1.06, -r), Vector3(r * 0.84, 0, -r), Vector3(-r * 0.84, 0, -r), kind)
	k.solid(Vector3(0, r * 0.5, -r), Vector3(r * 1.4, r, 0.2))
	k.box(Vector3(0, 0.08, -r * 0.2), Vector3(r * 0.7, 0.12, r * 1.2), "straw")


static func _huts(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "FortTents")
	for t: Array in [[Vector2(178, 170), "red"], [Vector2(240, 160), "red"], [Vector2(250, 208), "hide"], [Vector2(246, 221), "red"], [Vector2(231, 246), "hide"], [Vector2(183, 247), "red"], [Vector2(150, 208), "hide"], [Vector2(228, 152), "hide"]]:
		var to := Vector2(205, 204) - (t[0] as Vector2)
		k.put(OrcLand.spot(t[0]), yaw(to))
		_tent(k, t[1], 2.7)
	k.done()
	c.look.fire(OrcLand.spot(Vector2(233, 168)), 0.9)
	c.look.fire(OrcLand.spot(Vector2(167, 222)), 1.0)


# --- Round the loops --------------------------------------------------------------------------------------------

## What the orcs left of a village.
static func _village(c: OrcCamp) -> void:
	var rng := _rng(80)
	var k := OrcKit.new(c, "BurntVillage")
	for h: Array in [[Vector2(98, 78), 9.0, 7.0, -0.2], [Vector2(121, 72), 8.0, 7.0, 0.2], [Vector2(130, 101), 9.0, 7.0, -0.5], [Vector2(111, 110), 8.0, 6.0, 0.15]]:
		k.put(OrcLand.spot(h[0]), h[3])
		var x: float = h[1] * 0.5
		var z: float = h[2] * 0.5
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * x, 0.4, 0), Vector3(0.6, 1.2, z * 2.0 + 0.6), "rubble", 0.0, true)
			k.box(Vector3(s * x * 0.62, 0.4, z), Vector3(x * 0.76, 1.2, 0.6), "rubble", 0.0, true)
			k.box(Vector3(0, 0.4, -z) if s > 0.0 else Vector3(-x * 0.5, 1.2, -z), Vector3(x * 2.0, 1.2, 0.6) if s > 0.0 else Vector3(x * 0.9, 1.2, 0.5), "rubble", 0.0, s > 0.0)
			for e: float in [-1.0, 1.0]:
				var tall := rng.randf_range(1.6, 4.2)
				k.box(Vector3(s * x, tall * 0.5, e * z), Vector3(0.3, tall, 0.3), "burnt", Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08)))
		for i in 7:  # fallen beams
			var a := Vector3(rng.randf_range(-x, x), 0.2, rng.randf_range(-z, z))
			k.log_(a, a + Vector3(rng.randf_range(-3, 3), rng.randf_range(0.0, 2.6), rng.randf_range(-3, 3)), 0.15, "burnt", 0.1, 6)
		for i in 5:
			k.ball(Vector3(rng.randf_range(-x, x) * 0.7, 0.0, rng.randf_range(-z, z) * 0.7), Vector3(1.3, 0.35, 1.1), "burnt", 8, 4)
		if h[0].x < 100.0 or h[0].x > 129.0:  # a chimney still stands
			k.box(Vector3(x * 0.5, 2.6, -z + 0.2), Vector3(1.3, 5.6, 1.1), "stone", 0.0, true)
	# The well.
	k.put(OrcLand.spot(Vector2(113, 92)))
	for i in 10:
		var a := TAU * i / 10.0
		k.box(Vector3(cos(a) * 1.25, 0.45, sin(a) * 1.25), Vector3(0.5, 1.1, 0.85), "rubble", -a)
	k.log_(Vector3(0, 0.1, 0), Vector3(0, 0.2, 0), 1.1, "black", 1.1, 12)
	k.log_(Vector3(-1.3, 0, 0), Vector3(-1.2, 2.8, 0), 0.12, "burnt")
	k.log_(Vector3(-1.3, 2.6, 0), Vector3(1.2, 1.0, 0.3), 0.1, "burnt")
	k.solid_round(Vector3(0, -0.2, 0), 1.6, 1.4)
	k.done()
	c.look.smoke(OrcLand.spot(Vector2(121, 72), 0.6), 1.1)
	c.look.smoke(OrcLand.spot(Vector2(98, 78), 0.6), 0.8)


static func _altar(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "BlackAltar")
	var rng := _rng(90)
	k.put(OrcLand.spot(OrcLand.ALTAR), yaw(Vector2(52, 62) - OrcLand.ALTAR))
	k.log_(Vector3(0, -0.5, 0), Vector3(0, 0.22, 0), 4.6, "slab", 4.3, 9)
	k.log_(Vector3(0, 0.2, 0), Vector3(0, 0.5, 0), 3.2, "slab", 3.0, 7)
	k.solid_round(Vector3(0, -0.5, 0), 4.4, 0.72)
	k.solid_round(Vector3(0, -0.2, 0), 3.1, 0.7)
	k.box(Vector3(0, 1.0, 0), Vector3(2.0, 1.0, 1.0), "slab", 0.0, true)
	k.box(Vector3(0, 1.6, 0), Vector3(2.9, 0.28, 1.5), "slab", 0.0, true)
	for s: float in [-1.0, 1.0]:
		k.bent([Vector3(s * 1.4, 1.5, 0), Vector3(s * 2.0, 2.2, 0), Vector3(s * 1.9, 3.3, 0)], [0.2, 0.15, 0.0], "slab")
		for z: float in [-0.5, 0.5]:
			k.log_(Vector3(s * 1.1, 1.74, z), Vector3(s * 1.1, 2.0 + 0.1 * z, z), 0.06, "bone")
			k.ball(Vector3(s * 1.1, 2.08 + 0.1 * z, z), Vector3(0.04, 0.09, 0.04), "glow", 6, 4)
	k.box(Vector3(0, 1.76, 0), Vector3(1.1, 0.04, 0.5), "glow")
	for i in 7:  # leaning stones with a rune each
		var a := TAU * (i + 0.5) / 7.0
		if i == 0 or i == 6:
			a += 0.25 * (1.0 if i == 0 else -1.0)
		var tall := rng.randf_range(3.4, 5.6)
		k.put(OrcLand.spot(OrcLand.ALTAR + Vector2.from_angle(a + yaw(Vector2(52, 62) - OrcLand.ALTAR) * -1.0 + PI * 0.5) * 8.4))
		var to := OrcLand.spot(OrcLand.ALTAR) - k.at.origin
		k.put(k.at.origin, atan2(to.x, to.z), Vector3(0.14, 0, rng.randf_range(-0.12, 0.12)))
		k.box(Vector3(0, tall * 0.5 - 0.5, 0), Vector3(1.5, tall, 0.8), "slab", 0.0, true)
		k.box(Vector3(0, tall - 0.6, 0), Vector3(1.0, 0.9, 0.7), "slab", Vector3(0, 0, 0.3))
		k.box(Vector3(0, tall * 0.55, 0.42), Vector3(0.1, 1.1, 0.04), "glow")
		k.box(Vector3(0.14, tall * 0.55 + 0.3, 0.42), Vector3(0.1, 0.6, 0.04), "glow", Vector3(0, 0, 0.8 if i % 2 else -0.8))
	k.done({"glow": OrcKit.glow(Color(0.62, 0.18, 1.0), 2.2)})
	c.look.lamp(OrcLand.spot(OrcLand.ALTAR, 3.0), Color(0.62, 0.25, 1.0), 3.0, 16.0)


static func _beasts(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "BeastPens")
	var rng := _rng(100)
	for pen: Array in [[OrcLand.BEASTS[0], 9.5, 8.0, 0.14], [OrcLand.BEASTS[1], 8.5, 7.5, -0.17]]:
		k.put(OrcLand.spot(pen[0]), pen[3])
		var x: float = pen[1]
		var z: float = pen[2]
		for side: Array in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(-x, 0, z), Vector3(x, 0, z)], [Vector3(-x, 0, -z), Vector3(-x, 0, z)], [Vector3(x, 0, -z), Vector3(x, 0, -2.2)], [Vector3(x, 0, 2.2), Vector3(x, 0, z)]]:
			var a: Vector3 = side[0]
			var b: Vector3 = side[1]
			var n := maxi(2, roundi(a.distance_to(b) / 2.6))
			for i in n + 1:
				var p := a.lerp(b, i / float(n))
				k.log_(p + Vector3(0, -0.5, 0), p + Vector3(rng.randf_range(-0.1, 0.1), 2.2, 0), 0.2, "dark", 0.0 if i % 2 else 0.16, 6)
			for up: float in [0.6, 1.3, 1.9]:
				k.log_(a + Vector3(0, up, 0), b + Vector3(0, up + rng.randf_range(-0.15, 0.15), 0), 0.12, "wood", -1.0, 6)
			var way := b - a
			k.solid((a + b) * 0.5 + Vector3(0, 1.2, 0), Vector3(absf(way.x) + 0.3, 3.0, absf(way.z) + 0.3))
		for i in 7:
			k.ball(Vector3(rng.randf_range(-x, x) * 0.7, 0.0, rng.randf_range(-z, z) * 0.7), Vector3(1.2, 0.25, 0.9), "straw", 8, 4)
		k.log_(Vector3(-x + 1.2, 0.35, -2.0), Vector3(-x + 1.2, 0.35, 2.0), 0.55, "dark", -1.0, 8)
		for i in 5:
			k.log_(Vector3(rng.randf_range(-x, x) * 0.7, 0.1, rng.randf_range(-z, z) * 0.7), Vector3(rng.randf_range(-x, x) * 0.7, 0.1, rng.randf_range(-z, z) * 0.7).normalized() * 2.0, 0.06, "bone", -1.0, 5)
	k.done()


static func _prison(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "Prison")
	var rng := _rng(110)
	for g: Array in [[Vector2(318, 251), 0.15, false], [Vector2(332, 248), -0.2, true], [Vector2(339, 259), -1.2, false]]:
		k.put(OrcLand.spot(g[0]), g[1])
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				k.log_(Vector3(x * 2.6, -0.5, z * 2.6), Vector3(x * 2.6, 3.4, z * 2.6), 0.24, "dark", -1.0, 7)
		for side in 4:
			var b := Basis(Vector3.UP, side * PI * 0.5)
			for up: float in [0.25, 3.1]:
				k.log_(b * Vector3(-2.7, up, 2.6), b * Vector3(2.7, up, 2.6), 0.15, "dark")
			var broken: bool = g[2] and side == 0
			for i in 8:
				if broken and i in [3, 4, 5]:
					continue
				k.log_(b * Vector3(-2.2 + i * 0.63, 0.1, 2.6), b * Vector3(-2.2 + i * 0.63, 3.2, 2.6), 0.06, "iron", -1.0, 5)
			if not broken:
				k.solid(b * Vector3(0, 1.6, 2.6), Vector3(5.4, 3.6, 0.3), side * PI * 0.5)
		for i in 8:
			k.box(Vector3(-2.45 + i * 0.7, 3.35, 0), Vector3(0.6, 0.12, 5.6), "wood", rng.randf_range(-0.03, 0.03))
		k.ball(Vector3(-1.2, 0.0, -1.0), Vector3(1.1, 0.2, 0.8), "straw", 8, 4)
		k.log_(Vector3(2.4, 2.4, 2.3), Vector3(2.0, 0.4, 2.0), 0.04, "iron", -1.0, 4)
		k.skull(Vector3(1.4, 0.18, -1.6), 0.7, Vector3(0, 0.8, 0.3))
	k.put(OrcLand.spot(Vector2(315, 265)), 1.2)
	_tent(k, "red", 2.8)
	k.put(OrcLand.spot(Vector2(327, 270)))
	for a: float in [0.6, 2.6, 4.6]:
		k.log_(Vector3(cos(a) * 2.6 - sin(a) * 1.1, 0.3, sin(a) * 2.6 + cos(a) * 1.1), Vector3(cos(a) * 2.6 + sin(a) * 1.1, 0.3, sin(a) * 2.6 - cos(a) * 1.1), 0.32, "wood", -1.0, 8)
	k.done()
	c.look.fire(OrcLand.spot(Vector2(327, 270)))


static func _mud_ring(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "MudRing")
	var rng := _rng(120)
	var r := OrcLand.MUD_R + 0.8
	for i in 30:
		var a := TAU * i / 30.0
		if i in [6, 7, 8, 21, 22]:
			continue  # the ways in
		k.put(OrcLand.spot(OrcLand.MUD_RING + Vector2.from_angle(a) * r), -a)
		k.log_(Vector3(0, -0.4, 0), Vector3(0, 0.75 + rng.randf() * 0.3, 0), 0.2, "dark", -1.0, 6)
		if i % 5 == 0:
			k.log_(Vector3(0, 0.5, 0), Vector3(0, 3.0, 0), 0.1, "wood")
			k.skull(Vector3(0, 3.2, 0), 1.0, Vector3(0, -PI * 0.5, 0), true)
		k.log_(Vector3(0, 0.6, -1.35), Vector3(0, 0.6, 1.35), 0.13, "sack", -1.0, 5)
	for i in 10:  # seats: two rows of logs on the north side
		for row in 2:
			var a := PI + 0.35 + i * 0.27
			k.put(OrcLand.spot(OrcLand.MUD_RING + Vector2.from_angle(a) * (r + 2.6 + row * 2.2)), -a)
			k.log_(Vector3(0, 0.3 + row * 0.45, -1.6), Vector3(0, 0.3 + row * 0.45, 1.6), 0.34, "wood", -1.0, 8)
			if row == 1:
				k.box(Vector3(0, 0.1, 0), Vector3(0.6, 0.6, 2.4), "dark")
			if i % 2 == row:
				k.solid(Vector3(0, 0.3, 0), Vector3(0.6, 0.7 + row * 0.8, 5.0))
	k.done()
	c.look.water(OrcLand.level(OrcLand.MUD_RING, OrcLand.height(OrcLand.MUD_RING) + 0.16), OrcLand.MUD_R - 1.6, OrcLook.water_material(Color(0.3, 0.26, 0.21), 0.85))
	for a: float in [0.5, 2.5]:
		c.look.fire(OrcLand.spot(OrcLand.MUD_RING + Vector2.from_angle(a) * (r + 3.0)), 0.8)


## Skull Hill: a ring of giant ribs round the War Chief.
static func _skull_hill(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "SkullHill")
	var rng := _rng(130)
	var up_path := (Vector2(78, 300) - OrcLand.SKULLS).angle()
	for i in 14:
		var a := up_path + TAU * (i + 0.5) / 14.0
		var tall := rng.randf_range(7.0, 10.0) * (0.6 if i % 5 == 2 else 1.0)
		k.put(OrcLand.spot(OrcLand.SKULLS + Vector2.from_angle(a) * 12.5), -a + PI)  # local +x points to the middle
		k.bent([Vector3(0, -1.0, 0), Vector3(-1.3, tall * 0.4, 0), Vector3(-0.6, tall * 0.75, 0), Vector3(2.4, tall, 0)], [0.72, 0.6, 0.42, 0.0], "bone", 8)
		k.solid_round(Vector3(-0.6, -1.0, 0), 0.7, 5.0)
	for i in 60:  # heaps of skulls between them
		var a := up_path + TAU * rng.randf()
		if absf(angle_difference(a, up_path)) < 0.35:
			continue
		var out := rng.randf_range(13.5, 16.0)
		k.put(OrcLand.spot(OrcLand.SKULLS + Vector2.from_angle(a) * out, 0.15 + 0.5 * rng.randf()), rng.randf() * TAU)
		k.skull(Vector3.ZERO, rng.randf_range(0.7, 1.3), Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)))
	# His seat: the skull of something far too big.
	var back := OrcLand.SKULLS - Vector2.from_angle(up_path) * 8.6
	k.put(OrcLand.spot(back), yaw(Vector2.from_angle(up_path)))
	k.skull(Vector3(0, 2.4, -0.6), 7.0, Vector3(-0.12, 0, 0), true)
	k.box(Vector3(0, 0.5, 2.6), Vector3(3.4, 1.0, 2.0), "stone", 0.0, true)
	k.solid(Vector3(0, 2.4, -0.4), Vector3(5.0, 5.6, 5.0))
	for s: float in [-1.0, 1.0]:
		k.put(OrcLand.spot(Vector2(78, 300) + Vector2.from_angle(up_path).orthogonal() * s * 4.6), yaw(-Vector2.from_angle(up_path)))
		k.log_(Vector3(0, -0.6, 0), Vector3(0, 6.6, 0), 0.22, "dark")
		k.sheet(Vector3(-0.9, 6.2, 0.1), Vector3(0.9, 6.2, 0.1), Vector3(0.7, 2.6, 0.1), Vector3(-0.8, 3.2, 0.1), "red")
		k.box(Vector3(0, 6.2, 0), Vector3(2.2, 0.16, 0.16), "wood")
		k.skull(Vector3(0, 7.0, 0), 1.4, Vector3(0, PI, 0), true)
		k.solid_round(Vector3(0, -0.6, 0), 0.25, 5.0)
	k.done()
	for p: Vector2 in [Vector2(82, 306), Vector2(74, 295.5), Vector2(55, 305), Vector2(60, 321)]:
		c.look.fire(OrcLand.spot(p), 1.3)


## The Party Orcs: four bright tents, the purp pot, a loud box and lights on a string.
static func _party(c: OrcCamp) -> void:
	var k := OrcKit.new(c, "PartyOrcs")
	var rng := _rng(140)
	for t: Array in [[Vector2(371, 292), "purple"], [Vector2(403, 293), "pink"], [Vector2(404, 320), "blue"], [Vector2(371, 321), "yellow"]]:
		var to := OrcLand.PARTY - (t[0] as Vector2)
		k.put(OrcLand.spot(t[0]), yaw(to))
		_tent(k, t[1], 3.1)
	# The purp.
	k.put(OrcLand.spot(OrcLand.PARTY))
	k.ball(Vector3(0, 1.35, 0), Vector3(1.6, 1.3, 1.6), "iron", 14, 7)
	k.log_(Vector3(0, 2.0, 0), Vector3(0, 2.3, 0), 1.5, "iron", 1.62, 14)
	k.log_(Vector3(0, 2.25, 0), Vector3(0, 2.36, 0), 1.4, "purp", 1.4, 14)
	for i in 5:
		k.ball(Vector3(cos(i * 2.2) * 0.8, 2.36, sin(i * 2.2) * 0.8), Vector3.ONE * (0.14 + 0.05 * (i % 3)), "purp", 7, 4)
	k.log_(Vector3(0.3, 2.0, 0.2), Vector3(1.5, 3.8, 0.8), 0.08, "wood")
	k.solid_round(Vector3(0, -0.3, 0), 1.7, 2.8)
	# The loud box.
	var at := Vector2(387, 289)
	k.put(OrcLand.spot(at), yaw(OrcLand.PARTY - at))
	k.box(Vector3(0, 1.2, 0), Vector3(4.4, 2.2, 1.3), "dark", 0.0, true)
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * 1.35, 1.2, 0.6), Vector3(s * 1.35, 1.2, 0.78), 0.82, "iron", 0.75, 14)
		k.log_(Vector3(s * 1.35, 1.2, 0.76), Vector3(s * 1.35, 1.2, 0.82), 0.3, "purple", 0.2, 10)
		k.log_(Vector3(s * 2.0, 2.3, 0), Vector3(s * 1.4, 2.9, 0), 0.09, "iron")
	k.log_(Vector3(-1.4, 2.9, 0), Vector3(1.4, 2.9, 0), 0.09, "iron")
	k.box(Vector3(0, 1.7, 0.67), Vector3(0.7, 0.35, 0.06), "lamp0")
	# Lights on strings between poles.
	var poles := [Vector2(374, 299), Vector2(386, 294.5), Vector2(398, 299), Vector2(399, 313), Vector2(386, 318.5), Vector2(374, 313)]
	for i in poles.size():
		k.put(OrcLand.spot(poles[i]))
		k.log_(Vector3(0, -0.4, 0), Vector3(0, 4.2, 0), 0.1, "wood")
		k.solid_round(Vector3(0, -0.4, 0), 0.15, 4.0)
		k.at = Transform3D.IDENTITY
		var a := OrcLand.spot(poles[i], 4.1)
		var b := OrcLand.spot(poles[(i + 1) % poles.size()], 4.1)
		var last := a
		for n in range(1, 9):
			var p := a.lerp(b, n / 8.0) - Vector3(0, sin(PI * n / 8.0) * 0.8, 0)
			k.log_(last, p, 0.02, "black", -1.0, 4)
			if n < 8:
				k.ball(p - Vector3(0, 0.14, 0), Vector3(0.1, 0.14, 0.1), "lamp%d" % ((n + i) % 4), 6, 4)
			last = p
	for a: float in [0.4, 2.1, 3.4, 5.3]:  # seats
		k.put(OrcLand.spot(OrcLand.PARTY + Vector2.from_angle(a) * 6.8), -a)
		k.log_(Vector3(0, 0.3, -1.4), Vector3(0, 0.3, 1.4), 0.34, "wood", -1.0, 8)
		k.solid(Vector3(0, 0.3, 0), Vector3(0.6, 0.7, 2.8))
	for i in 10:  # cups
		var p := OrcLand.PARTY + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3, 10)
		k.put(OrcLand.spot(p))
		k.log_(Vector3(0, 0.05, 0), Vector3(0.05, 0.22, 0), 0.07, "pink" if i % 2 else "yellow", 0.09, 6)
	k.done({"purp": OrcKit.glow(Color(0.55, 0.12, 0.95), 1.4), "lamp0": OrcKit.glow(Color(1.0, 0.8, 0.35), 2.6), "lamp1": OrcKit.glow(Color(1.0, 0.4, 0.65), 2.6), "lamp2": OrcKit.glow(Color(0.4, 0.85, 1.0), 2.6), "lamp3": OrcKit.glow(Color(0.6, 1.0, 0.45), 2.6)})
	c.look.lamp(OrcLand.spot(OrcLand.PARTY, 3.2), Color(0.7, 0.35, 1.0), 2.6, 13.0)
	c.look.lamp(OrcLand.spot(Vector2(376, 306), 4.0), Color(1.0, 0.8, 0.5), 1.6, 12.0)
	c.look.lamp(OrcLand.spot(Vector2(397, 306), 4.0), Color(1.0, 0.65, 0.7), 1.6, 12.0)
	# A free bed in the blue tent.
	var tent := Vector2(404, 320)
	var bed := c._bed(OrcLand.spot(tent, 0.05), c, yaw(OrcLand.PARTY - tent))
	bed.price = 0
