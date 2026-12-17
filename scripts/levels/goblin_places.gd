class_name GoblinPlaces
extends RefCounted
## What stands in the Goblin Forest (GDD §33): the crossings, the goblins' town made of other people's
## things, and the places along the paths. GoblinForest calls all() and runs what it gets.

## Colours of things they took: doors, signs, car doors, wardrobes.
const JUNK := ["wood", "rust", "blue", "yellow", "iron", "red", "dark", "pink", "wood", "purple"]


static func all(c: GoblinForest) -> Array:
	return [_toll_bridge.bind(c), _giant.bind(c), _ford.bind(c), _fence.bind(c), _huts.bind(c), _junk_tower.bind(c), _market.bind(c), _pit.bind(c), _knights.bind(c), _wagon.bind(c),
		_mushrooms.bind(c), _tower.bind(c), _falls.bind(c), _boars.bind(c), _woodcutters.bind(c), _war_camp.bind(c), _dump.bind(c), _gates.bind(c)]


static func yaw(d: Vector2) -> float:
	return atan2(d.x, d.y)


static func _rng(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r


# --- The river's crossings --------------------------------------------------------------------------------

## A stone bridge somebody else built, with the goblins' toll bar and their little house.
static func _toll_bridge(c: GoblinForest) -> void:
	var k := OrcKit.new(c, "TollBridge")
	var rng := _rng(1)
	var way := Vector2(268, 154) - Vector2(310, 122)
	k.put(GoblinLand.level(GoblinLand.BRIDGE), yaw(way))
	k.box(Vector3(0, 0.02, 0), Vector3(7.6, 0.5, 17.0), "stone", 0.0, true)
	for s: float in [-1.0, 1.0]:  # down to the road at both ends
		k.box(Vector3(0, -0.03, s * 10.2), Vector3(7.6, 0.5, 3.6), "stone", Vector3(s * 0.085, 0, 0), true)
		for n in 13:  # the sides, with a few stones gone
			if (n + int(s)) % 7 == 3:
				continue
			k.box(Vector3(s * 3.75, 0.5, -9.6 + n * 1.6), Vector3(0.5, 1.45 + 0.12 * (n % 2), 1.62), "stone", rng.randf_range(-0.05, 0.05))
		k.solid(Vector3(s * 3.75, 0.8, 0), Vector3(0.5, 1.6, 20.6))
		for z: float in [-10.6, 10.6]:
			k.box(Vector3(s * 3.75, 0.9, z), Vector3(0.95, 2.6, 0.95), "stone", 0.0, true)
			k.stone(Vector3(s * 3.75, 2.4, z), Vector3.ONE * 0.9, s + z)
		for i in 10:  # the arch, seen from the water
			var a := PI * (i + 0.5) / 10.0
			k.box(Vector3(s * 3.6, -2.3 + sin(a) * 2.1, cos(a) * 5.6), Vector3(0.6, 0.8, 1.9), "stone", Vector3(a - PI * 0.5 if a < PI * 0.5 else a - PI * 0.5, 0, 0))
	for z: float in [-7.4, 7.4]:
		k.box(Vector3(0, -1.5, z), Vector3(7.4, 2.8, 2.2), "stone")
	# The toll bar stands open; nobody pays anyway.
	k.put(GoblinLand.spot(Vector2(304.5, 126.4)), yaw(way))
	k.log_(Vector3(-4.4, -0.3, 0), Vector3(-4.4, 1.7, 0), 0.16, "dark")
	k.log_(Vector3(-4.4, 1.2, 0.2), Vector3(-5.9, 6.4, 0.3), 0.1, "wood", 0.07)
	for i in 4:
		k.log_(Vector3(-4.6 - i * 0.33, 1.9 + i * 1.15, 0.22), Vector3(-4.72 - i * 0.33, 2.35 + i * 1.15, 0.23), 0.115, "red")
	k.stone(Vector3(-4.0, 1.0, 0.2), Vector3.ONE * 0.6, 1.0)
	k.put(GoblinLand.spot(Vector2(305.5, 140)), yaw(Vector2(303, 127) - Vector2(305.5, 140)))
	_hut(k, rng, 2.6)
	k.box(Vector3(-2.2, 1.5, 3.2), Vector3(1.9, 0.9, 0.1), "yellow", 0.1)
	k.log_(Vector3(-2.2, -0.3, 3.1), Vector3(-2.2, 1.6, 3.1), 0.08, "dark")
	k.done()
	var sign_ := ShopKit.letters(c, "Toll: all of it", Vector3.ZERO, 90, Color(0.16, 0.08, 0.05))
	sign_.transform = k.at * Transform3D(Basis(Vector3.UP, 0.1), Vector3(-2.2, 1.5, 3.28))
	c.look.fire(GoblinLand.spot(Vector2(311, 131)), 0.7)


## The fallen giant: a huge tree over the river. Its top is trodden flat; boards lead up at both ends.
static func _giant(c: GoblinForest) -> void:
	var a: Vector2 = GoblinLand.GIANT[0]
	var b: Vector2 = GoblinLand.GIANT[1]
	var way := b - a
	var long := way.length()
	var r := 2.5
	var top := 1.15
	var k := OrcKit.new(c, "FallenGiant")
	var rng := _rng(2)
	k.put(GoblinLand.level((a + b) * 0.5), yaw(way))
	var h := long * 0.5
	k.log_(Vector3(0, top - r, -h), Vector3(0, top - r, h), r, "bark", r * 0.94, 16)
	k.solid(Vector3(0, top - 1.0, 0), Vector3(3.2, 2.0, long))
	# The flat, trodden strip with some moss and mushrooms beside it.
	var z := -h + 0.6
	while z < h - 0.4:
		k.box(Vector3(rng.randf_range(-0.1, 0.1), top + 0.0, z), Vector3(2.0 + rng.randf() * 0.3, 0.07, 0.5), "wood", rng.randf_range(-0.12, 0.12))
		z += 0.72
	# Torn roots at one end, broken branches along it.
	for i in 13:
		var t := TAU * i / 13.0
		var d := Vector3(cos(t), sin(t), 0)
		if d.y > 0.75:
			continue  # (where the boards go up)
		k.bent([Vector3(0, top - r, -h + 0.4) + d * 1.6, Vector3(0, top - r, -h - 0.8) + d * 3.6, Vector3(0, top - r, -h - 0.5) + d * (5.0 + rng.randf() * 1.6)], [0.6, 0.34, 0.0], "bark", 6)
	for i in 6:
		var s := -1.0 if i % 2 else 1.0
		var at := -h * 0.5 + i * h * 0.27
		k.bent([Vector3(s * 1.9, top - 1.4, at), Vector3(s * 3.6, top - 0.6 + rng.randf(), at + 1.0), Vector3(s * (4.6 + rng.randf()), top + 1.2, at + 1.6)], [0.4, 0.24, 0.0], "bark", 6)
	k.log_(Vector3(0, top - r, h - 0.02), Vector3(0, top - r, h + 0.05), r * 0.86, "wood", r * 0.86, 16)
	for s: float in [-1.0, 1.0]:  # the boards up
		var run := 6.0
		var tilt := atan2(top + 0.12, run)
		k.box(Vector3(0, top * 0.5 - 0.12, s * (h + run * 0.5 - 0.1)), Vector3(2.6, 0.16, run + 0.3), "dark", Vector3(s * tilt, 0, 0), true)
		for i in 9:
			var f := (i + 0.5) / 9.0
			k.box(Vector3(0, top * (1.0 - f) + 0.0 - 0.02, s * (h + run * f - 0.1)), Vector3(2.8, 0.07, 0.3), "wood", Vector3(s * tilt, 0, 0))
	k.done({"bark": WorldLook.material("redwood", 1.9, Color(1.05, 0.95, 0.82), true)})


static func _ford(c: GoblinForest) -> void:
	var k := OrcKit.new(c, "SteppingStones")
	var rng := _rng(3)
	k.put(GoblinLand.level(GoblinLand.FORD, GoblinLand.WATER), yaw(Vector2(-1, 0.16)))
	for i in 11:
		k.stone(Vector3(rng.randf_range(0.2, 0.5) * (1.0 if i % 2 else -1.0), -0.12, -6.0 + i * 1.2), Vector3(1.3, 0.75, 1.1) * rng.randf_range(0.85, 1.15), rng.randf() * 6.0, "rubble")
	k.done()


# --- Goblin Town ------------------------------------------------------------------------------------------------

static func _ring(a: float, r: float = GoblinLand.TOWN_R) -> Vector2:
	return GoblinLand.TOWN + Vector2.from_angle(deg_to_rad(a)) * r


## The fence: logs, doors, signs and other people's garden gates, with two gates and a hole.
static func _fence(c: GoblinForest) -> void:
	var rng := _rng(4)
	for part: Array in [[-3.0, 82.0], [92.0, 151.0], [169.0, 250.0], [250.0, 331.0]]:
		var k := OrcKit.new(c, "TownFence%d" % int(part[0]))
		var a: float = part[0]
		while a < part[1]:
			var b := minf(a + 5.0, part[1])
			var p := _ring(a)
			var q := _ring(b)
			k.at = Transform3D.IDENTITY
			var n := 6
			for i in n:
				var foot := GoblinLand.spot(p.lerp(q, (i + 0.5) / n), -0.4)
				var tall := rng.randf_range(3.2, 4.5)
				var tip := foot + Vector3(rng.randf_range(-0.2, 0.2), tall, rng.randf_range(-0.2, 0.2))
				if rng.randf() < 0.24:  # something that isn't a log
					k.put(foot, yaw((q - p).orthogonal()) + rng.randf_range(-0.08, 0.08), Vector3(0, 0, rng.randf_range(-0.12, 0.12)))
					k.box(Vector3(0, 1.5, 0.25), Vector3(0.95, 2.3 + rng.randf() * 0.8, 0.12), JUNK[rng.randi() % JUNK.size()])
					k.ball(Vector3(0.32, 1.5, 0.34), Vector3.ONE * 0.06, "iron", 6, 4)
					k.at = Transform3D.IDENTITY
				k.log_(foot, tip, rng.randf_range(0.2, 0.28), "wood" if rng.randf() < 0.7 else "dark", 0.2, 6)
				k.log_(tip, tip + Vector3(0, 0.6, 0), 0.2, "wood", 0.0, 6)
			for up: float in [1.1, 2.7]:
				k.log_(GoblinLand.spot(p, up), GoblinLand.spot(q, up + rng.randf_range(-0.2, 0.2)), 0.1, "dark", -1.0, 5)
			var mid := (p + q) * 0.5
			k.solid(GoblinLand.level(mid, 2.6), Vector3(0.6, 7.5, p.distance_to(q) + 0.25), yaw(q - p))
			a = b
		k.done()
	# The gates: two crooked towers with a beam of junk between them.
	for g: Array in [["East", -29.0, -3.0, "Goblin Town"], ["West", 151.0, 169.0, "No orcs"]]:
		var k := OrcKit.new(c, "TownGate" + String(g[0]))
		var mid := (_ring(g[1]) + _ring(g[2])) * 0.5
		var out := (mid - GoblinLand.TOWN).normalized()
		for a: float in [g[1], g[2]]:
			k.put(GoblinLand.spot(_ring(a)), yaw(out) + rng.randf_range(-0.12, 0.12), Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.04, 0.04)))
			_gate_tower(k, rng)
		# Between the towers, beside the road.
		var wide := _ring(g[1]).distance_to(_ring(g[2]))
		k.put(GoblinLand.spot(mid), yaw(out))
		k.log_(Vector3(-wide * 0.5 + 1.5, 6.2, 0), Vector3(wide * 0.5 - 1.5, 6.5, 0), 0.3, "dark", 0.24, 8)
		for i in 7:
			k.box(Vector3(-4.2 + i * 1.4, 7.1, 0.05), Vector3(1.15, 0.9 + 0.5 * ((i * 3) % 4) * 0.5, 0.12), JUNK[(i * 3 + 1) % JUNK.size()], Vector3(0, 0, rng.randf_range(-0.2, 0.2)))
		k.box(Vector3(0, 5.35, 0.1), Vector3(5.6, 1.1, 0.14), "wood", Vector3(0, 0, 0.04))
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * 2.2, 6.2, 0.1), Vector3(s * 2.2, 5.8, 0.1), 0.04, "iron", -1.0, 5)
		k.done()
		var l := ShopKit.letters(c, g[3], Vector3.ZERO, 260, Color(0.95, 0.85, 0.5))
		l.transform = k.at * Transform3D(Basis.from_euler(Vector3(0, 0, 0.04)), Vector3(0, 5.33, 0.2))
		for s: float in [-1.0, 1.0]:
			c.look.fire(GoblinLand.spot(mid + out * 4.0 + out.orthogonal() * s * 6.5), 0.7)


static func _gate_tower(k: OrcKit, rng: RandomNumberGenerator) -> void:
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		k.log_(Vector3(s.x * 1.8, -0.6, s.y * 1.8), Vector3(s.x * 1.5, 7.4, s.y * 1.5), 0.22, "dark", 0.18, 7)
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		for i in 5:
			k.box(b * Vector3(rng.randf_range(-0.15, 0.15), 0.5 + i * 0.95, 1.72), Vector3(3.5, 0.78, 0.12), "wood" if i % 2 else JUNK[rng.randi() % JUNK.size()], Vector3(0, side * PI * 0.5, rng.randf_range(-0.05, 0.05)))
		k.box(b * Vector3(0, 5.9, 1.75), Vector3(3.7, 0.7, 0.12), JUNK[rng.randi() % JUNK.size()], Vector3(0, side * PI * 0.5, rng.randf_range(-0.07, 0.07)))
		k.sheet(b * Vector3(-2.5, 7.3, 2.5), b * Vector3(2.5, 7.3, 2.5), Vector3(0.2, 9.6, 0), Vector3(0.2, 9.6, 0), "straw")
	k.box(Vector3(0, 5.4, 0), Vector3(3.6, 0.2, 3.6), "wood")
	k.solid(Vector3(0, 3.0, 0), Vector3(3.8, 7.4, 3.8))


## A round hut: crooked boards, a pointed straw roof with a hat of something stolen. The door is at +z.
static func _hut(k: OrcKit, rng: RandomNumberGenerator, r: float) -> void:
	var tall := 1.9 + rng.randf() * 0.6
	var n := 11
	for i in n:
		var a := TAU * (i + 0.5) / n + PI * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		if i == 0 or i == n - 1:
			continue
		var wide := TAU * r / n
		k.box(d * r + Vector3(0, tall * 0.5 - 0.1, 0), Vector3(wide * 1.06, tall + 0.3, 0.16), "wood" if rng.randf() < 0.62 else JUNK[rng.randi() % JUNK.size()], Vector3(0, PI * 0.5 - a, rng.randf_range(-0.04, 0.04)))
	k.box(Vector3(0, tall * 0.45, r * 0.72), Vector3(r * 0.85, tall * 0.95, 0.06), "black")
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * r * 0.36, -0.2, r * 1.02), Vector3(s * r * 0.33, tall + 0.1, r * 1.0), 0.1, "dark", -1.0, 6)
	var lean := Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
	var eaves := r * 1.42
	var top := Vector3(0, tall + r * 1.15, 0) + lean
	k.log_(Vector3(0, tall - 0.25, 0), Vector3(0, tall + r * 0.55, 0) + lean * 0.4, eaves, "straw", eaves * 0.58, 13)
	k.log_(Vector3(0, tall + r * 0.45, 0) + lean * 0.4, top, eaves * 0.68, "straw", 0.12, 13)
	k.log_(Vector3(0, tall - 0.32, 0), Vector3(0, tall - 0.2, 0), eaves * 1.02, "dark", eaves * 1.02, 13)
	match rng.randi() % 4:
		0: k.ball(top, Vector3(0.36, 0.26, 0.36), "iron", 8, 5)  # a cooking pot
		1: k.skull(top + Vector3(0, 0.2, 0), 0.9)
		2:
			k.log_(top, top + Vector3(0.05, 1.5, 0), 0.04, "dark", -1.0, 5)
			k.sheet(top + Vector3(0.05, 1.45, 0), top + Vector3(0.9, 1.3, 0.15), top + Vector3(0.8, 0.8, 0.1), top + Vector3(0.05, 0.85, 0), "yellow")
		3: k.wheel(top + Vector3(0, 0.2, 0), 0.5, "dark", Vector3(0, 0, PI * 0.45))
	k.solid_round(Vector3(0, -0.3, 0), r * 1.02, tall + 0.6)


static func _huts(c: GoblinForest) -> void:
	var rng := _rng(5)
	var k := OrcKit.new(c, "TownHuts")
	for h: Array in [[Vector2(176, 165), 3.2], [Vector2(184, 153), 2.8], [Vector2(198, 146), 3.2], [Vector2(214, 147), 2.7], [Vector2(228, 154), 2.9], [Vector2(172, 209), 2.8], [Vector2(186, 216), 3.0], [Vector2(233, 198), 3.1], [Vector2(226, 211), 2.8], [Vector2(240, 184), 2.5], [Vector2(190, 166), 2.5]]:
		k.put(GoblinLand.spot(h[0]), yaw(Vector2(206, 184) - h[0]) + rng.randf_range(-0.3, 0.3))
		_hut(k, rng, h[1])
	k.done()
	# Washing lines and coloured lanterns between them.
	k = OrcKit.new(c, "TownLines")
	for l: Array in [[Vector2(184, 153), Vector2(198, 146)], [Vector2(214, 147), Vector2(228, 154)], [Vector2(233, 198), Vector2(226, 211)], [Vector2(190, 166), Vector2(176, 165)], [Vector2(196, 222), Vector2(186, 216)]]:
		var a := GoblinLand.spot(l[0], 3.4)
		var b := GoblinLand.spot(l[1], 3.4)
		k.at = Transform3D.IDENTITY
		var last := a
		for i in range(1, 9):
			var p := a.lerp(b, i / 8.0) - Vector3(0, sin(PI * i / 8.0) * 0.5, 0)
			k.log_(last, p, 0.02, "dark", -1.0, 4)
			if i % 2 == 0 and i < 8:
				k.ball(p - Vector3(0, 0.2, 0), Vector3(0.15, 0.2, 0.15), "lantern", 7, 4)
			elif i > 1 and i < 8:
				var side := (b - a).normalized() * 0.32
				k.sheet(p - side, p + side, p + side * 0.8 - Vector3(0, 0.8, 0), p - side * 0.8 - Vector3(0, 0.75, 0), JUNK[(i * 3 + 2) % JUNK.size()])
			last = p
	k.done({"lantern": OrcKit.glow(Color(1.0, 0.68, 0.25), 2.2)})
	for p: Vector2 in [Vector2(192, 152), Vector2(221, 153), Vector2(228, 203)]:
		c.look.lamp(GoblinLand.spot(p, 3.0), Color(1.0, 0.7, 0.35), 1.8, 11.0)


## The Junk Tower: everything that was ever stolen round here, piled up 27 m high.
static func _junk_tower(c: GoblinForest) -> void:
	var rng := _rng(6)
	var k := OrcKit.new(c, "JunkTower")
	var at := Vector2(203, 170)
	k.put(GoblinLand.spot(at), yaw(Vector2(252, 165) - at))
	var up := -0.3
	var wide := 8.2
	for layer in 9:
		var tall := rng.randf_range(2.3, 3.3)
		var lean := Vector3(sin(layer * 1.7) * 0.35, 0, cos(layer * 2.3) * 0.35)
		k.box(Vector3(0, up + tall * 0.5, 0) + lean, Vector3(wide * 0.8, tall, wide * 0.8), "dark", layer * 0.22)
		# Things stuck on all sides of it.
		for side in 4:
			var b := Basis(Vector3.UP, side * PI * 0.5 + layer * 0.22)
			var n := 5 if wide > 5.0 else 3
			for i in n:
				var p := lean + b * Vector3((i - (n - 1) * 0.5) * wide * 0.95 / n, up + tall * rng.randf_range(0.2, 0.8), wide * 0.41)
				var turn := Vector3(rng.randf_range(-0.15, 0.15), side * PI * 0.5 + layer * 0.22, rng.randf_range(-0.3, 0.3))
				match rng.randi() % 7:
					0, 1:  # a door
						k.box(p, Vector3(1.2, 2.3, 0.14), JUNK[rng.randi() % JUNK.size()], turn)
						k.ball(p + b * Vector3(0.4, 0, 0.14), Vector3.ONE * 0.08, "iron", 6, 4)
					2:  # a window, with a light on
						k.box(p, Vector3(1.3, 1.5, 0.2), "wood", turn)
						k.box(p + b * Vector3(0, 0, 0.08), Vector3(0.95, 1.15, 0.12), "lit" if rng.randf() < 0.6 else "black", turn)
					3:  # a barrel
						k.log_(p - b * Vector3(0, 0, 0.4), p + b * Vector3(0.1, 0.1, 0.75), 0.55, "wood", 0.48, 10)
					4:
						k.wheel(p + b * Vector3(0, 0, 0.2), 0.8, "iron", Vector3(0, side * PI * 0.5 + layer * 0.22 + PI * 0.5, 0))
					5:  # a wardrobe or a crate
						k.box(p, Vector3(1.5, 1.6, 0.9), JUNK[rng.randi() % JUNK.size()], turn)
					6:  # a road sign
						k.log_(p - b * Vector3(0, 0, 0.3), p + b * Vector3(0, 0.2, 1.3), 0.05, "iron", -1.0, 5)
						k.log_(p + b * Vector3(0, 0.2, 1.3), p + b * Vector3(0, 0.2, 1.38), 0.5, "red" if rng.randf() < 0.5 else "yellow", 0.5, 8)
		up += tall
		wide = maxf(wide * 0.86, 2.6)
	# Half a bathtub, a throne with a crown on it, and a flag made of someone's curtains.
	k.ball(Vector3(1.6, up - 5.2, 1.9), Vector3(1.7, 0.7, 0.9), "bone", 12, 6, Vector3(0.3, 0.4, 0.2))
	k.box(Vector3(0, up + 0.7, 0), Vector3(1.6, 1.4, 1.5), "red", 0.2)
	k.box(Vector3(0, up + 2.0, -0.6), Vector3(1.6, 2.6, 0.35), "red", 0.2)
	k.log_(Vector3(0, up + 3.4, -0.6), Vector3(0, up + 3.9, -0.6), 0.6, "gold", 0.75, 8)
	for i in 6:
		var a := TAU * i / 6.0
		k.log_(Vector3(cos(a) * 0.7, up + 3.8, -0.6 + sin(a) * 0.7), Vector3(cos(a) * 0.82, up + 4.6, -0.6 + sin(a) * 0.82), 0.2, "gold", 0.0, 5)
	k.log_(Vector3(-0.9, up, 0), Vector3(-1.3, up + 6.5, 0), 0.1, "dark")
	k.sheet(Vector3(-1.3, up + 6.3, 0), Vector3(-4.6, up + 5.8, 0.5), Vector3(-4.2, up + 4.0, 0.2), Vector3(-1.15, up + 4.2, 0), "purple")
	# A car drove into its foot once. It's part of the tower now.
	k.put(GoblinLand.spot(at + Vector2(1.5, 6.4), 0.5), 0.5, Vector3(-0.22, 0, 0.1))
	k.box(Vector3(0, 0.55, 0), Vector3(1.9, 0.7, 4.2), "blue")
	k.box(Vector3(0, 1.15, -0.3), Vector3(1.6, 0.65, 2.1), "blue")
	k.box(Vector3(0, 1.17, -0.3), Vector3(1.64, 0.45, 1.8), "black")
	for x: float in [-0.95, 0.95]:
		for z: float in [-1.3, 1.3]:
			k.log_(Vector3(x - 0.1, 0.25, z), Vector3(x + 0.1, 0.25, z), 0.38, "black", -1.0, 10)
	k.solid(Vector3(0, 0.7, 0), Vector3(2.0, 1.6, 4.3))
	k.put(GoblinLand.spot(at), yaw(Vector2(252, 165) - at))
	k.solid(Vector3(0, 8.0, 0), Vector3(7.2, 18.0, 7.2))
	for i in 26:  # what fell off
		var a := rng.randf() * TAU
		var p := at + Vector2.from_angle(a) * rng.randf_range(5.2, 7.6)
		if GoblinLand.track_distance(p) < 0.6:
			continue
		k.put(GoblinLand.spot(p), rng.randf() * TAU, Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)))
		k.box(Vector3(0, 0.2, 0), Vector3(rng.randf_range(0.4, 1.1), rng.randf_range(0.1, 0.7), rng.randf_range(0.4, 1.3)), JUNK[rng.randi() % JUNK.size()])
	k.done({"lit": OrcKit.glow(Color(1.0, 0.75, 0.3), 1.6), "gold": OrcKit.glow(Color(0.95, 0.7, 0.2), 0.35)})
	c.look.lamp(GoblinLand.spot(at + Vector2(6, 2), 4.0), Color(1.0, 0.72, 0.35), 2.2, 14.0)


static func _market(c: GoblinForest) -> void:
	var rng := _rng(7)
	var k := OrcKit.new(c, "Market")
	# Barrels, crates and sacks nobody has looked for yet, in heaps along the fence and by the huts.
	for h: Vector2 in [Vector2(191, 158), Vector2(221, 148.5), Vector2(168, 173), Vector2(240, 191), Vector2(179, 215), Vector2(219, 212), Vector2(212, 163), Vector2(196, 208)]:
		for i in 6:
			var p := h + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 2.2)
			k.put(GoblinLand.spot(p), rng.randf() * TAU)
			match i % 3:
				0: k.log_(Vector3(0, -0.1, 0), Vector3(0, 1.05, 0), 0.42, "wood", 0.42, 10, true)
				1: k.box(Vector3(0, 0.38, 0), Vector3.ONE * 0.78, JUNK[rng.randi() % JUNK.size()], 0.0, true)
				2: k.ball(Vector3(0, 0.25, 0), Vector3(0.5, 0.35, 0.4), "sack", 8, 5)
	c.look.fire(GoblinLand.spot(Vector2(224, 198)), 1.3)
	c.look.fire(GoblinLand.spot(Vector2(199, 156)), 0.9)
	for s: Array in [[Vector2(222, 164.5), "red"], [Vector2(232, 162), "yellow"], [Vector2(217, 189), "blue"]]:
		var at: Vector2 = s[0]
		k.put(GoblinLand.spot(at), yaw((at - GoblinLand.TOWN).orthogonal()) if false else (PI * 0.06 if at.y < 180.0 else PI * 1.06))
		for x: float in [-1.8, 1.8]:
			for z: float in [-1.1, 1.1]:
				k.log_(Vector3(x, -0.3, z), Vector3(x, 2.5 if z > 0.0 else 3.1, z), 0.09, "dark", -1.0, 6)
		for i in 6:  # a striped cloth
			k.sheet(Vector3(-2.1 + i * 0.7, 3.15, -1.4), Vector3(-1.4 + i * 0.7, 3.15, -1.4), Vector3(-1.4 + i * 0.7, 2.4, 1.6), Vector3(-2.1 + i * 0.7, 2.4, 1.6), s[1] if i % 2 == 0 else "bone")
		k.box(Vector3(0, 0.9, 0.9), Vector3(3.7, 0.12, 0.9), "wood", rng.randf_range(-0.04, 0.04))
		k.box(Vector3(0, 0.45, 1.2), Vector3(3.5, 0.85, 0.08), "wood")
		k.solid(Vector3(0, 0.6, 0.9), Vector3(3.7, 1.3, 0.9))
		for i in 9:  # for sale: your things
			var p := Vector3(-1.6 + i * 0.4, 1.05, 0.7 + 0.4 * rng.randf())
			match i % 4:
				0: k.ball(p, Vector3(0.15, 0.13, 0.15), "iron", 7, 4)
				1: k.box(p, Vector3(0.24, 0.2, 0.18), JUNK[rng.randi() % JUNK.size()], rng.randf())
				2: k.log_(p - Vector3(0, 0.1, 0), p + Vector3(0.03, 0.22, 0), 0.07, "blue", 0.04, 6)
				3: k.skull(p + Vector3(0, 0.05, 0), 0.35)
		k.box(Vector3(2.6, 0.4, 0), Vector3(0.8, 0.8, 0.8), "wood", 0.3, true)
	k.done()


## The fighting pit, with rows of seats and a skull over the way in.
static func _pit(c: GoblinForest) -> void:
	var rng := _rng(8)
	var k := OrcKit.new(c, "FightingPit")
	var mid := Vector2(188, 197.5)
	var r := 6.4
	for i in 26:
		var a := TAU * i / 26.0
		if i in [16, 17, 18]:
			continue  # the way in, from the road
		k.put(GoblinLand.spot(mid + Vector2.from_angle(a) * r), -a)
		k.log_(Vector3(0, -0.4, 0), Vector3(0, 1.25 + rng.randf() * 0.4, 0), 0.17, "dark", 0.1, 6)
		k.box(Vector3(0, 0.6, 0), Vector3(0.1, 0.3, 1.6), "wood", Vector3(rng.randf_range(-0.08, 0.08), 0, 0))
		k.solid(Vector3(0, 0.7, 0), Vector3(0.3, 1.8, 1.6))
		if i % 2 == 0 and i < 14:  # seats
			k.log_(Vector3(1.7, 0.35, -0.9), Vector3(1.7, 0.35, 0.9), 0.3, "wood", -1.0, 8)
		elif i % 5 == 0:
			k.log_(Vector3(0, 1.0, 0), Vector3(0, 2.9, 0), 0.09, "dark")
			k.ball(Vector3(0, 3.0, 0), Vector3(0.16, 0.3, 0.16), "flame", 7, 5)
	for i in 14:  # bones and broken teeth in the sand
		k.put(GoblinLand.spot(mid + Vector2.from_angle(rng.randf() * TAU) * 5.0 * sqrt(rng.randf())), rng.randf() * TAU)
		k.log_(Vector3(0, 0.05, 0), Vector3(0.4, 0.06, 0), 0.035, "bone", -1.0, 5)
	k.put(GoblinLand.spot(mid), 0.0)
	k.log_(Vector3(0, -0.2, 0), Vector3(0, 0.05, 0), 5.9, "straw", 5.9, 26)
	k.done({"flame": OrcKit.glow(Color(1.0, 0.55, 0.15), 3.5)})
	c.look.lamp(GoblinLand.spot(mid, 3.4), Color(1.0, 0.65, 0.3), 2.2, 12.0)


# --- Along the paths -------------------------------------------------------------------------------------------------

## The knights' camp, where it's safe: three tents, a fire, a rack of spears, a flag and a free bed.
## (Only the place: its story needs its own talk first, GDD §10.)
static func _knights(c: GoblinForest) -> void:
	var k := OrcKit.new(c, "KnightsCamp")
	var fire := Vector2(380, 55)
	for t: Array in [[Vector2(369, 47), "bone"], [Vector2(381, 43), "red"], [Vector2(393, 49), "bone"]]:
		k.put(GoblinLand.spot(t[0]), yaw(fire - t[0]))
		OrcPlaces._tent(k, t[1], 3.0)
		k.log_(Vector3(0, 3.1, 3.2), Vector3(0, 4.6, 3.2), 0.05, "dark", -1.0, 5)
		k.sheet(Vector3(0, 4.5, 3.2), Vector3(1.2, 4.2, 3.3), Vector3(0.02, 3.9, 3.2), Vector3(0.02, 3.9, 3.2), "blue")
	k.put(GoblinLand.spot(Vector2(366, 59)), 1.4)
	k.box(Vector3(0, 1.1, 0), Vector3(3.2, 0.12, 0.12), "dark")
	for x: float in [-1.5, 1.5]:
		k.log_(Vector3(x, -0.3, 0), Vector3(x, 1.4, 0), 0.08, "dark")
	for i in 6:
		k.log_(Vector3(-1.2 + i * 0.48, 0, 0.35), Vector3(-1.2 + i * 0.48, 2.5, -0.3), 0.035, "wood", -1.0, 5)
		k.log_(Vector3(-1.2 + i * 0.48, 2.5, -0.3), Vector3(-1.2 + i * 0.48, 2.95, -0.42), 0.09, "iron", 0.0, 5)
	k.solid(Vector3(0, 0.9, 0), Vector3(3.2, 1.8, 0.6))
	for a: float in [0.7, 2.6, 4.4]:
		k.put(GoblinLand.spot(fire + Vector2.from_angle(a) * 3.0), -a)
		k.log_(Vector3(0, 0.28, -1.3), Vector3(0, 0.28, 1.3), 0.32, "wood", -1.0, 8)
		k.solid(Vector3(0, 0.3, 0), Vector3(0.6, 0.7, 2.6))
	for b: Array in [[Vector2(396, 59), 0.9], [Vector2(397.2, 59.6), 0.8], [Vector2(396.4, 60.4), 0.7]]:
		k.put(GoblinLand.spot(b[0]), b[1])
		k.box(Vector3(0, b[1] * 0.5, 0), Vector3.ONE * float(b[1]), "wood", 0.0, true)
	k.done()
	c.look.fire(GoblinLand.spot(fire), 1.0)
	var tent := Vector2(381, 43)
	c._bed(GoblinLand.spot(tent, 0.05), c, yaw(fire - tent)).price = 0


static func _wagon(c: GoblinForest) -> void:
	var k := OrcKit.new(c, "RobbedWagon")
	var rng := _rng(9)
	k.put(GoblinLand.spot(Vector2(328, 115.5), 0.35), 1.15, Vector3(0, 0, 0.3))
	k.box(Vector3(0, 0.8, 0), Vector3(2.3, 0.2, 4.6), "wood")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.1, 1.25, 0), Vector3(0.1, 0.8, 4.6), "wood")
	k.wheel(Vector3(-1.45, 0.65, 1.4), 0.85, "dark")
	k.wheel(Vector3(-1.45, 0.65, -1.4), 0.85, "dark")
	k.wheel(Vector3(1.45, 0.65, 1.4), 0.85, "dark")
	for i in 4:  # hoops, and what's left of the cloth
		var z := -1.9 + i * 1.25
		k.bent([Vector3(-1.1, 1.5, z), Vector3(-0.8, 2.8, z), Vector3(0.8, 2.8, z), Vector3(1.1, 1.5, z)], [0.05, 0.05, 0.05, 0.05], "dark", 5)
	k.sheet(Vector3(-0.85, 2.85, -1.9), Vector3(0.85, 2.85, -1.9), Vector3(0.8, 2.8, -0.3), Vector3(-0.85, 2.8, 0.4), "bone")
	k.sheet(Vector3(0.85, 2.8, -1.9), Vector3(0.85, 2.8, -0.4), Vector3(1.2, 1.2, -0.9), Vector3(1.2, 1.5, -1.8), "bone")
	k.solid(Vector3(0, 1.0, 0), Vector3(2.6, 2.0, 4.8))
	k.put(GoblinLand.spot(Vector2(334.6, 112.6)), 0.4, Vector3(0, 0, PI * 0.47))
	k.wheel(Vector3(0.1, 0, 0), 0.85, "dark")
	for i in 14:
		k.put(GoblinLand.spot(Vector2(327, 113) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.6, 7.0)), rng.randf() * TAU)
		if GoblinLand.track_distance(GoblinLand.to_map(k.at.origin)) < 0.2:
			continue
		if i % 2 == 0:
			k.box(Vector3(0, 0.3, 0), Vector3(0.8, 0.6, 0.7), "wood", Vector3(0.1, 0, 0.3 if i % 4 else 0.0))
		else:
			k.ball(Vector3(0, 0.2, 0), Vector3(0.4, 0.24, 0.3), "sack", 8, 5)
	for i in 5:  # arrows in it
		k.put(GoblinLand.spot(Vector2(328, 115.5), 1.4 + i * 0.12), i * 0.5)
		k.log_(Vector3(0, 0, 1.0), Vector3(0.1, 0.3, 2.1), 0.02, "dark", -1.0, 4)
	k.done()


static func _mushrooms(c: GoblinForest) -> void:
	var rng := _rng(10)
	var k := OrcKit.new(c, "GlowingMushrooms")
	for m: Array in [[Vector2(221, 34), 3.6], [Vector2(231, 31), 2.6], [Vector2(241, 35), 3.1], [Vector2(218, 54), 2.3], [Vector2(240, 54), 2.8], [Vector2(227, 58), 1.6], [Vector2(214, 39), 1.5], [Vector2(246, 40), 1.4]]:
		var s: float = m[1]
		k.put(GoblinLand.spot(m[0]), rng.randf() * TAU, Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08)))
		k.bent([Vector3(0, -0.4, 0), Vector3(0.05, s * 0.4, 0), Vector3(0, s * 1.15, 0)], [s * 0.26, s * 0.19, s * 0.22], "stem", 10)
		k.log_(Vector3(0, s * 1.05, 0), Vector3(0, s * 1.2, 0), s * 0.95, "gills", s * 1.0, 16)
		k.log_(Vector3(0, s * 1.2, 0), Vector3(0, s * 1.5, 0), s * 1.0, "cap", s * 0.82, 16)
		k.log_(Vector3(0, s * 1.5, 0), Vector3(0, s * 1.74, 0), s * 0.82, "cap", s * 0.42, 16)
		k.log_(Vector3(0, s * 1.74, 0), Vector3(0, s * 1.82, 0), s * 0.42, "cap", 0.0, 16)
		for i in 9:  # its white spots
			var a := i * 2.4
			var out := 0.28 + 0.07 * i
			var up := lerpf(1.79, 1.42, smoothstep(0.35, 0.9, out))
			k.ball(Vector3(cos(a) * out * s, up * s, sin(a) * out * s), Vector3(0.13, 0.05, 0.13) * s * (0.7 + 0.5 * rng.randf()), "stem", 7, 4)
		k.solid_round(Vector3(0, -0.4, 0), s * 0.26, s * 1.6)
	for i in 70:  # and little ones everywhere
		var p := GoblinLand.MUSHROOMS + Vector2(0, -1) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3, 17)
		if GoblinLand.track_distance(p) < 0.4:
			continue
		var s := rng.randf_range(0.14, 0.42)
		k.put(GoblinLand.spot(p))
		k.log_(Vector3(0, -0.05, 0), Vector3(0, s, 0), s * 0.16, "gills", -1.0, 6)
		k.log_(Vector3(0, s * 0.9, 0), Vector3(0, s * 1.5, 0), s * 0.75, "cap", 0.0, 8)
	k.done({"stem": WorldLook.material("plaster", 1.2, Color(0.85, 0.95, 0.82), true), "gills": OrcKit.glow(Color(0.12, 0.62, 0.5), 0.75), "cap": WorldLook.material("plaster", 1.6, Color(0.95, 0.2, 0.3), true)})
	for p: Vector2 in [Vector2(222, 36), Vector2(240, 37), Vector2(232, 54)]:
		c.look.lamp(GoblinLand.spot(p, 2.2), Color(0.4, 1.0, 0.82), 2.6, 14.0)


## The old watchtower: a stone tower on its hill. Wooden stairs run round it to the top, over the trees.
static func _tower(c: GoblinForest) -> void:
	var k := OrcKit.new(c, "Watchtower")
	var rng := _rng(11)
	var r := 4.2
	var tall := 23.0
	k.put(GoblinLand.spot(GoblinLand.TOWER))
	k.log_(Vector3(0, -1.5, 0), Vector3(0, 1.2, 0), r + 0.9, "stone", r + 0.3, 20)
	k.log_(Vector3(0, 1.0, 0), Vector3(0, tall, 0), r, "stone", r - 0.1, 20)
	k.solid_round(Vector3(0, -1.5, 0), r, tall + 1.5)
	# The top: a wide floor with a broken wall round it, and half a roof on posts.
	k.log_(Vector3(0, tall - 0.5, 0), Vector3(0, tall, 0), r + 0.12, "stone", r + 0.12, 20)
	# The stairs: up to the edge of the floor. Two and a half rounds.
	var steps := 76
	var turn := TAU * 2.55
	var mid := r + 1.05
	var last := Vector3.ZERO
	var start := deg_to_rad(38.0)  # (from the side of the path)
	var rise := tall + 0.02
	for i in steps + 1:
		var t := i / float(steps)
		var a := start + turn * t
		var p := Vector3(cos(a) * mid, rise * t, sin(a) * mid)
		k.box(p + Vector3(0, -0.06, 0), Vector3(1.9, 0.12, 0.62), "wood" if i % 3 else "dark", Vector3(0, -a, 0))
		if i % 3 == 0:
			var out := Vector3(cos(a), 0, sin(a))
			k.log_(p + out * 0.75 + Vector3(0, -0.1, 0), p - out * 1.1 - Vector3(0, 1.5, 0), 0.09, "dark", -1.0, 5)
			k.log_(p + out * 0.9, p + out * 0.92 + Vector3(0, 1.1, 0), 0.06, "dark", -1.0, 5)
		if i > 0:
			var m := (p + last) * 0.5
			var d := p - last
			var flat := Vector2(d.x, d.z).length()
			k.solid(m + Vector3(0, -0.14, 0), Vector3(1.95, 0.24, d.length() + 0.35), Vector3(-atan2(d.y, flat), atan2(d.x, d.z), 0))
			# Something to keep you on it.
			var outward := Vector3(m.x, 0, m.z).normalized()
			k.solid(m + outward * 1.0 + Vector3(0, 0.7, 0), Vector3(0.1, 1.5, d.length() + 0.2), atan2(d.x, d.z))
			k.log_(last + outward * 0.92 + Vector3(0, 1.0, 0), p + outward * 0.92 + Vector3(0, 1.0, 0), 0.045, "wood", -1.0, 4)
		last = p
	var end := start + turn
	for i in 18:
		var a := end + TAU * (i + 0.5) / 18.0
		var d := Vector3(cos(a), 0, sin(a))
		if i in [0, 16, 17]:
			continue  # where the stairs arrive
		var h := rng.randf_range(0.7, 1.5)
		k.box(d * (r - 0.2) + Vector3(0, tall + h * 0.5, 0), Vector3(0.5, h, 1.5), "stone", -a)
		k.solid(d * (r - 0.2) + Vector3(0, tall + 0.8, 0), Vector3(0.5, 1.7, 1.55), -a)
	for i in 6:
		var a := end + 1.2 + i * 0.75
		k.log_(Vector3(cos(a) * 3.2, tall, sin(a) * 3.2), Vector3(cos(a) * 3.1, tall + 3.6, sin(a) * 3.1), 0.14, "dark")
		if i < 4:
			var b := a + 0.75
			k.sheet(Vector3(cos(a) * 4.6, tall + 3.2, sin(a) * 4.6), Vector3(cos(b) * 4.6, tall + 3.2, sin(b) * 4.6), Vector3(0, tall + 6.2, 0), Vector3(0, tall + 6.2, 0), "dark")
	for i in 5:  # windows
		var a := 1.1 + i * 1.5
		k.box(Vector3(cos(a) * (r - 0.02), 3.4 + i * 4.2, sin(a) * (r - 0.02)), Vector3(0.25, 1.6, 0.6), "black", -a)
	for i in 12:  # stones that fell off
		var a := rng.randf() * TAU
		var p := GoblinLand.TOWER + Vector2.from_angle(a) * rng.randf_range(8.5, 15.0)
		if GoblinLand.track_distance(p) < 2.0 or p.distance_to(Vector2(92, 110)) < 10.0:
			continue
		k.put(GoblinLand.spot(p), a)
		k.box(Vector3(0, 0.2, 0), Vector3(1.2, 0.8, 0.9) * rng.randf_range(0.7, 1.4), "stone", Vector3(rng.randf_range(-0.4, 0.4), 0, 0.3), true)
	k.done()


## The waterfall at the north edge. Beside it, half behind the rocks, is the cave with the treasure.
static func _falls(c: GoblinForest) -> void:
	var rng := _rng(12)
	var at := GoblinLand.FALLS
	var f := c.forest
	_cliff(c, at)
	for b: Array in [[Vector2(-27, 3), 0.5, Vector3(9, 8, 7), 1], [Vector2(13, 1), 0.5, Vector3(8, 9, 6), 1], [Vector2(24, 4), 0.5, Vector3(10, 8, 8), 0],
			[Vector2(6.0, 1.0), 0.2, Vector3(5, 5, 4), 2], [Vector2(-3.4, 1.0), 0.2, Vector3(3.4, 4.4, 4), 0]]:
		f.boulder(GoblinLand.level(at + b[0], b[1]), b[2], rng.randf() * TAU, b[3])
	# The cave: a hollow of rocks beside the water, open towards the trail.
	var cave := Vector2(98, 14)
	for b: Array in [[Vector2(-5.2, 0.0), 1.4, Vector3(6.0, 10.0, 12.0), 0.1, 1], [Vector2(4.9, -0.8), 1.4, Vector3(5.2, 10.0, 11.0), 0.2, 2], [Vector2(0, -6.2), 1.5, Vector3(12, 11, 5), 0.0, 0]]:
		f.boulder(GoblinLand.spot(cave + b[0], b[1]), b[2], b[3], b[4])
	f.boulder(GoblinLand.spot(cave + Vector2(0, -1.4), 5.1), Vector3(15, 5.6, 13), 0.5, 1)  # its roof
	var k := OrcKit.new(c, "WaterfallCave")
	k.put(GoblinLand.spot(cave + Vector2(0, -2.0)), 0.0)
	for i in 5:
		k.skull(Vector3(-1.6 + i * 0.4, 0.12, -0.6 + 0.3 * (i % 2)), 0.6, Vector3(0, i * 0.8, 0.2))
	k.log_(Vector3(1.7, 0, 0.2), Vector3(1.7, 0.35, 0.2), 0.07, "bone")
	k.ball(Vector3(1.7, 0.44, 0.2), Vector3(0.05, 0.11, 0.05), "flame", 6, 4)
	k.done({"flame": OrcKit.glow(Color(1.0, 0.7, 0.3), 4.0)})
	c.look.lamp(GoblinLand.spot(cave + Vector2(1.0, -1.5), 1.6), Color(1.0, 0.7, 0.35), 1.8, 7.0)
	var chest := TreasureChest.make("goblin_cave_treasure", 150)
	c.add_child(chest)
	chest.position = GoblinLand.spot(cave + Vector2(0.2, -2.6))
	# The falling water, in three sheets, and foam where it lands.
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/waterfall.gdshader")
	for s: Array in [[0.0, 5.0, 11.6, -3.2], [-0.8, 3.0, 10.2, -2.6], [1.1, 2.4, 9.4, -2.4]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const N := 8
		for i in N:
			for v: Array in [[0, i], [1, i], [1, i + 1], [0, i], [1, i + 1], [0, i + 1]]:
				var t := float(v[1]) / N
				st.set_uv(Vector2(v[0], t))
				st.set_normal(Vector3(0, 0.3, 1).normalized())
				st.add_vertex(Vector3((float(v[0]) - 0.5) * float(s[1]) * (1.0 + 0.2 * t), lerpf(s[2], GoblinLand.WATER - 0.1, pow(t, 1.35)), float(s[3]) + 3.6 * sqrt(t)))
		var mi := WorldLook.mesh(c, st.commit(), GoblinLand.level(at + Vector2(float(s[0]) + 1.0, 1.0)), mat)
		mi.name = "Waterfall"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam := GPUParticles3D.new()
	foam.name = "Foam"
	foam.amount = 40
	foam.lifetime = 1.8
	foam.preprocess = 2.0
	foam.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 10, 16))
	foam.visibility_range_end = 120.0
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.6, 0.1, 0.8)
	p.direction = Vector3.UP
	p.spread = 55.0
	p.gravity = Vector3(0, -1.2, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.7
	p.scale_min = 0.7
	p.scale_max = 1.6
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(0.8, 0.9, 0.95, 0), Color(0.8, 0.9, 0.95, 0.35), Color(0.8, 0.9, 0.95, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	p.color_ramp = ramp
	foam.process_material = p
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5
	quad.material = OrcLook.puff_material()
	foam.draw_pass_1 = quad
	foam.position = GoblinLand.level(at + Vector2(1.0, 2.0), GoblinLand.WATER + 0.2)
	c.add_child(foam)


## The rock wall behind the falls, with a nose the water runs over.
static func _cliff(c: GoblinForest, at: Vector2) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.09
	const COLS := 34
	const ROWS := 9
	var grid: Array = []
	for i in COLS + 1:
		var x := lerpf(-44.0, 44.0, i / float(COLS))
		var tall := 14.5 * (1.0 - 0.55 * smoothstep(14.0, 44.0, absf(x))) + 3.0 * noise.get_noise_2d(x * 2.0, 50.0)
		if absf(x - 1.0) < 2.4:
			tall = 11.5
		var out := -7.5 + 4.6 * (1.0 - smoothstep(3.0, 8.0, absf(x - 1.0))) + 6.0 * smoothstep(18.0, 44.0, absf(x))
		var row: Array = []
		for j in ROWS + 3:
			var t := minf(j / float(ROWS), 1.0)
			var ledge := 1.8 * noise.get_noise_2d(x * 1.5, floorf(j / 2.0) * 23.0) + 0.9 * noise.get_noise_2d(x * 5.0, j * 31.0)
			var back := maxf(0.0, j - ROWS) * 6.0  # the top goes back into the hill
			row.append(GoblinLand.level(at + Vector2(x, out - t * 2.2 + ledge * (1.0 - 0.6 * float(j >= ROWS)) - back), lerpf(-3.0, tall, t) - back * 0.12))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in COLS:
		for j in ROWS + 2:
			for p: Vector3 in [grid[i][j], grid[i + 1][j + 1], grid[i + 1][j], grid[i][j], grid[i][j + 1], grid[i + 1][j + 1]]:
				st.add_vertex(p)
	st.generate_normals()
	var mesh := st.commit()
	var mi := WorldLook.mesh(c, mesh, Vector3.ZERO, WorldLook.material("boulder", 2.6, Color(0.95, 1.0, 0.95)))
	mi.name = "FallsCliff"
	var body := StaticBody3D.new()
	body.name = "FallsCliffSolid"
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	shape.backface_collision = true
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	c.add_child(body)


static func _boars(c: GoblinForest) -> void:
	var rng := _rng(13)
	var k := OrcKit.new(c, "BoarPens")
	for pen: Array in [[Vector2(355, 182), 7.0, 6.2, -0.14], [Vector2(387.5, 171), 6.4, 6.0, 0.17]]:
		k.put(GoblinLand.spot(pen[0]), pen[3])
		var x: float = pen[1]
		var z: float = pen[2]
		var toward := 1.0 if (pen[0] as Vector2).x < 370.0 else -1.0  # the gate is on the path's side
		for side: Array in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(-x, 0, z), Vector3(x, 0, z)], [Vector3(-toward * x, 0, -z), Vector3(-toward * x, 0, z)], [Vector3(toward * x, 0, -z), Vector3(toward * x, 0, -1.5)], [Vector3(toward * x, 0, 1.5), Vector3(toward * x, 0, z)]]:
			var a: Vector3 = side[0]
			var b: Vector3 = side[1]
			var n := maxi(2, roundi(a.distance_to(b) / 2.2))
			for i in n + 1:
				k.log_(a.lerp(b, i / float(n)) + Vector3(0, -0.4, 0), a.lerp(b, i / float(n)) + Vector3(0, 1.5 + rng.randf() * 0.3, 0), 0.13, "dark", 0.1, 6)
			for up: float in [0.45, 0.95, 1.4]:
				k.log_(a + Vector3(0, up, 0), b + Vector3(0, up + rng.randf_range(-0.1, 0.1), 0), 0.08, "wood", -1.0, 5)
			var way := b - a
			k.solid((a + b) * 0.5 + Vector3(0, 0.9, 0), Vector3(absf(way.x) + 0.2, 2.4, absf(way.z) + 0.2))
		k.log_(Vector3(-1.4, 0.3, -z + 1.2), Vector3(1.4, 0.3, -z + 1.2), 0.4, "dark", -1.0, 8)  # the trough
		for i in 5:
			k.ball(Vector3(rng.randf_range(-x, x) * 0.7, 0.0, rng.randf_range(-z, z) * 0.7), Vector3(1.0, 0.2, 0.8), "straw", 8, 4)
	k.put(GoblinLand.spot(Vector2(385, 191)), yaw(Vector2(372, 178) - Vector2(385, 191)))
	_hut(k, rng, 2.7)
	k.done()


static func _woodcutters(c: GoblinForest) -> void:
	var rng := _rng(14)
	var k := OrcKit.new(c, "Woodcutters")
	for heap: Array in [[Vector2(204, 291), 1.5], [Vector2(232, 292), 0.4]]:
		k.put(GoblinLand.spot(heap[0]), heap[1])
		for row in 3:
			for i in 4 - row:
				k.log_(Vector3((i - (3 - row) * 0.5) * 1.1, 0.5 + row * 0.92, -4.6 + rng.randf() * 0.6), Vector3((i - (3 - row) * 0.5) * 1.1, 0.5 + row * 0.92, 4.4 + rng.randf() * 0.6), 0.53, "bark", -1.0, 9)
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * 2.4, -0.4, 2.5), Vector3(s * 2.5, 1.9, 2.5), 0.12, "dark")
		k.solid(Vector3(0, 1.2, 0), Vector3(4.4, 3.0, 9.6))
	k.put(GoblinLand.spot(Vector2(207, 262.5)), yaw(Vector2(1, 1)))
	_hut(k, rng, 2.8)
	# The chopping block with an axe in it, and a saw horse with half a log.
	k.put(GoblinLand.spot(Vector2(226, 267)), 0.5)
	k.log_(Vector3(0, -0.2, 0), Vector3(0, 0.7, 0), 0.5, "bark", -1.0, 10, true)
	k.log_(Vector3(0.1, 0.75, 0), Vector3(0.7, 1.5, 0.1), 0.04, "wood", -1.0, 5)
	k.box(Vector3(0.08, 0.8, 0), Vector3(0.36, 0.26, 0.07), "iron", Vector3(0, 0, 0.7))
	k.put(GoblinLand.spot(Vector2(213, 284)), 1.1)
	for z: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * 0.6, -0.1, z), Vector3(-s * 0.35, 1.3, z), 0.07, "dark", -1.0, 5)
	k.log_(Vector3(0, 1.1, -1.8), Vector3(0, 1.1, 1.6), 0.28, "bark", -1.0, 9)
	k.solid(Vector3(0, 0.7, 0), Vector3(1.0, 1.5, 3.2))
	for i in 34:  # chips
		k.put(GoblinLand.spot(Vector2(226, 268) + Vector2.from_angle(rng.randf() * TAU) * 4.0 * sqrt(rng.randf())), rng.randf() * TAU)
		k.box(Vector3(0, 0.03, 0), Vector3(0.28, 0.05, 0.1), "straw", Vector3(0.1, 0, 0.2))
	k.done({"bark": WorldLook.material("redwood", 1.6, Color(1.15, 1.05, 0.9), true)})
	for s: Array in [[Vector2(228, 258.5), 0.7], [Vector2(238, 279), 0.8], [Vector2(199, 270), 0.75], [Vector2(194, 284), 0.8], [Vector2(221, 296), 0.7]]:
		c.forest.stump(GoblinLand.spot(s[0]), s[1], rng.randf() * TAU)
	c.look.fire(GoblinLand.spot(Vector2(221, 286)), 0.9)


## The goblins' war camp on the road to the orcs: stakes pointing south-west, tents, and a map of nothing.
static func _war_camp(c: GoblinForest) -> void:
	var rng := _rng(15)
	var k := OrcKit.new(c, "WarCamp")
	for i in 84:
		var a := TAU * i / 84.0
		var p := GoblinLand.WAR + Vector2.from_angle(a) * 27.5
		if GoblinLand.track_distance(p) < 1.8 or i % 12 == 7:
			continue
		k.at = Transform3D.IDENTITY
		var out := Vector3(cos(a), 0, sin(a))
		var foot := GoblinLand.spot(p, -0.3)
		k.log_(foot, foot + out * 1.0 + Vector3(0, rng.randf_range(2.3, 3.1), 0), 0.17, "wood" if i % 3 else "dark", 0.0, 6)
		k.solid(foot + Vector3(0, 1.3, 0) + out * 0.4, Vector3(0.7, 3.0, 1.9), -a)
	for t: Array in [[Vector2(59, 262), "red"], [Vector2(57, 283), "hide"], [Vector2(80, 289), "red"], [Vector2(95, 273), "hide"], [Vector2(66, 249), "hide"]]:
		k.put(GoblinLand.spot(t[0]), yaw(GoblinLand.WAR - t[0]))
		OrcPlaces._tent(k, t[1], 2.3)
	# The plan of attack, on a table: one arrow, and a drawing of an orc with a big nose.
	k.put(GoblinLand.spot(Vector2(84, 256)), 0.6)
	k.box(Vector3(0, 0.75, 0), Vector3(2.2, 0.1, 1.4), "wood", 0.0, true)
	for x: float in [-0.9, 0.9]:
		k.box(Vector3(x, 0.35, 0), Vector3(0.12, 0.75, 1.2), "dark")
	k.box(Vector3(0, 0.82, 0), Vector3(1.6, 0.02, 1.0), "bone", 0.1)
	k.box(Vector3(-0.2, 0.84, 0.1), Vector3(0.8, 0.02, 0.07), "red", 0.4)
	for s: float in [-0.25, 0.25]:
		k.box(Vector3(-0.5, 0.84, 0.2 + s * 0.4), Vector3(0.28, 0.02, 0.07), "red", 0.4 + s * 5.0)
	for i in 3:  # flags towards the orcs, and a heap of helmets that were too big
		k.put(GoblinLand.spot(Vector2(40, 290) + Vector2(i * 7.0 - 4.0, i * 9.0 - 14.0)), 2.2)
		if GoblinLand.track_distance(GoblinLand.to_map(k.at.origin)) < 0.8:
			continue
		k.log_(Vector3(0, -0.4, 0), Vector3(0.2, 5.0, 0), 0.08, "dark")
		k.sheet(Vector3(0.2, 4.9, 0), Vector3(2.0, 4.5, 0.2), Vector3(1.8, 3.3, 0.1), Vector3(0.15, 3.5, 0), "yellow")
	k.put(GoblinLand.spot(Vector2(70, 283)))
	for i in 9:
		k.ball(Vector3(rng.randf_range(-1, 1), 0.2 + 0.2 * (i % 2), rng.randf_range(-1, 1)), Vector3(0.36, 0.32, 0.36), "iron" if i % 3 else "rust", 9, 5)
	k.done()
	c.look.fire(GoblinLand.spot(Vector2(73, 263)), 1.2)
	c.look.smoke(GoblinLand.spot(Vector2(73, 263), 1.6), 0.6)


## The dump: what even goblins don't want. It smells; you can see that.
static func _dump(c: GoblinForest) -> void:
	var rng := _rng(16)
	var k := OrcKit.new(c, "Dump")
	var mid := GoblinLand.DUMP + Vector2(1, 2)
	for i in 230:
		var out := 10.5 * sqrt(rng.randf())
		var p := mid + Vector2.from_angle(rng.randf() * TAU) * out
		if p.distance_to(Vector2(390, 268)) < 3.0:
			continue
		var up := maxf(0.1, 2.4 * sqrt(maxf(0.0, 1.0 - pow(out / 9.0, 2.0))) - 0.1)
		k.put(GoblinLand.spot(p, up + rng.randf_range(-0.1, 0.3)), rng.randf() * TAU, Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7)))
		match i % 8:
			0, 1, 2: k.box(Vector3.ZERO, Vector3(rng.randf_range(0.7, 2.0), rng.randf_range(0.5, 1.2), rng.randf_range(0.6, 1.6)), JUNK[rng.randi() % JUNK.size()])
			3: k.log_(Vector3(-0.6, 0, 0), Vector3(0.6, 0, 0), 0.5, "rust", -1.0, 10)
			4: k.wheel(Vector3.ZERO, 0.6, "iron")
			5: k.ball(Vector3.ZERO, Vector3(0.9, 0.5, 0.7), "sack", 8, 5)
			6:  # a chair with three legs
				k.box(Vector3(0, 0.4, 0), Vector3(0.6, 0.08, 0.6), "wood")
				k.box(Vector3(0, 0.85, -0.28), Vector3(0.6, 0.9, 0.07), "wood")
				for s: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
					k.log_(Vector3(s.x * 0.25, 0.4, s.y * 0.25), Vector3(s.x * 0.27, -0.05, s.y * 0.27), 0.04, "wood", -1.0, 4)
			7: k.log_(Vector3(0, -0.2, 0), Vector3(0, 1.2, 0.2), 0.05, "iron", -1.0, 5)
	k.put(GoblinLand.spot(mid))
	k.ball(Vector3(0, -0.4, 0), Vector3(9.0, 2.4, 9.0), "mud", 18, 7)
	k.solid_round(Vector3(0, -0.4, 0), 8.0, 2.6)
	k.solid_round(Vector3(0, 1.0, 0), 5.0, 2.6)
	k.done()


## The gate to the orcs (open) and the one to the Mud Swamps (they gave up on keeping it shut).
static func _gates(c: GoblinForest) -> void:
	var rng := _rng(17)
	var k := OrcKit.new(c, "OrcSideGate")
	var at := Vector2(17, 322)
	k.put(GoblinLand.spot(at), yaw(Vector2(0, 334) - Vector2(48, 296)))
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * 5.2, -0.6, 0), Vector3(s * 4.9, 6.0, 0), 0.36, "dark", 0.28, 8)
		k.solid_round(Vector3(s * 5.1, -0.6, 0), 0.45, 5.0)
		k.skull(Vector3(s * 4.9, 6.4, 0), 1.3, Vector3(0, PI, 0), true)
		for i in 6:  # sharp poles beside it
			k.log_(Vector3(s * (6.0 + i * 0.8), -0.5, 0), Vector3(s * (6.1 + i * 0.8), rng.randf_range(2.6, 3.8), 0.3), 0.2, "wood", 0.0, 6)
		k.solid(Vector3(s * 8.2, 1.4, 0), Vector3(5.2, 4.0, 0.7))
		k.box(Vector3(s * 4.6, 1.8, 2.2), Vector3(0.18, 3.4, 3.9), "wood", s * 0.1, true)  # the doors, open
	k.log_(Vector3(-5.6, 5.2, 0), Vector3(5.6, 5.0, 0), 0.24, "dark", -1.0, 8)
	k.box(Vector3(0, 4.3, -0.1), Vector3(4.2, 1.0, 0.12), "wood", Vector3(0, 0, -0.05))
	k.done()
	var l := ShopKit.letters(c, "Orcs. Your problem.", Vector3.ZERO, 130, Color(0.95, 0.85, 0.5))
	l.transform = k.at * Transform3D(Basis.from_euler(Vector3(0, PI, 0.05)), Vector3(0, 4.3, -0.2))
	k = OrcKit.new(c, "SwampGate")
	k.put(GoblinLand.spot(GoblinLand.SWAMP_GATE), yaw(Vector2(0.1, 1)))
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * 2.8, -0.5, 0), Vector3(s * 2.7, 4.0, 0), 0.26, "dark", -1.0, 8)
		for i in 7:
			k.log_(Vector3(s * (3.4 + i * 0.75), -0.5, 0), Vector3(s * (3.4 + i * 0.75), rng.randf_range(2.6, 3.6), 0), 0.22, "wood", 0.0, 6)
	for s: float in [-1.0, 1.0]:  # two doors, stuck open in the mud
		for i in 4:
			k.box(Vector3(s * 2.75, 1.6, 0.4 + i * 0.66), Vector3(0.14, 3.2 - 0.2 * (i % 3), 0.62), "wood", Vector3(rng.randf_range(-0.03, 0.03), 0, 0))
		for up: float in [0.8, 2.5]:
			k.box(Vector3(s * 2.63, up, 1.4), Vector3(0.1, 0.22, 2.6), "dark")
		k.solid(Vector3(s * 2.75, 1.6, 1.4), Vector3(0.2, 3.2, 2.7))
		k.solid(Vector3(s * 5.7, 2.0, 0), Vector3(5.9, 6.0, 0.6))
	k.box(Vector3(0, 4.0, 0), Vector3(6.4, 0.3, 0.3), "dark")
	k.box(Vector3(0, 3.6, -0.25), Vector3(2.4, 0.85, 0.08), "yellow", Vector3(0, 0, 0.08))
	for i in 9:  # boards into the wet, on the other side
		k.box(Vector3(0.1 * (i % 3), 0.1, 2.5 + i * 3.6), Vector3(4.4, 0.14, 2.4), "dark", rng.randf_range(-0.06, 0.06))
	k.done()
	l = ShopKit.letters(c, "Too muddy.", Vector3.ZERO, 90, Color(0.16, 0.08, 0.05))
	l.transform = k.at * Transform3D(Basis.from_euler(Vector3(0, PI, -0.08)), Vector3(0, 3.6, -0.31))
