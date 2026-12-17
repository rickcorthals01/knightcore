class_name SwampPlaces
extends RefCounted
## What stands in the Mud Swamps (GDD §33.2): the landmarks you find your way by, the crossings nobody
## built on purpose, and the witch's hut. MudSwamps calls all() and runs what it gets.


static func all(c: MudSwamps) -> Array:
	return [_way_in.bind(c), _leaning_tree.bind(c), _ribs.bind(c), _split_rock.bind(c), _hollow.bind(c), _roots.bind(c), _hut.bind(c), _dam.bind(c), _frogs.bind(c), _wallow.bind(c), _nest.bind(c), _leeches.bind(c)]


static func yaw(d: Vector2) -> float:
	return atan2(d.x, d.y)


static func _rng(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r


## Trees fallen across the river where it comes in, so the way in is the only way in.
static func _way_in(c: MudSwamps) -> void:
	c.forest.fallen(SwampLand.level(Vector2(263, 1), -0.6), SwampLand.level(Vector2(291, 4), 0.2), 1.1)
	c.forest.fallen(SwampLand.level(Vector2(290, -1), 0.4), SwampLand.level(Vector2(268, 8), -0.7), 0.8)
	for i in 5:
		c.forest.boulder(SwampLand.level(Vector2(267 + i * 5, 5 + (i % 2) * 3), -1.0), Vector3(2.6, 2.4, 2.2) * (0.8 + 0.12 * i), i * 1.3, i)


## A giant that fell over a hundred years ago and never noticed. You can walk up it and look round.
static func _leaning_tree(c: MudSwamps) -> void:
	var a := SwampLand.spot(Vector2(187, 130), -1.95)
	var b := SwampLand.spot(Vector2(228, 110), 13.5)
	c.forest.fallen(a, b, 2.0)
	var k := OrcKit.new(c, "LeaningTree")
	var rng := _rng(1)
	var way := b - a
	var flat := Vector2(way.x, way.z)
	k.put(a, yaw(flat))
	var long := flat.length()
	var tilt := -atan2(way.y, long)
	# Its top side is flat with moss: easy to walk on.
	for i in 12:
		var t := (i + 0.5) / 12.0
		k.box(Vector3(0, way.y * t + lerpf(2.12, 1.8, t), long * t), Vector3(2.5 + 0.35 * sin(i * 2.0), 0.3, long / 11.0), "moss", Vector3(tilt, 0, 0.02 * sin(i)))
	k.solid(Vector3(0, way.y * 0.5 + 1.93, long * 0.5), Vector3(2.5, 0.35, way.length()), Vector3(tilt, 0, 0))
	# At the end the trunk splits into a wide fork you can stand in.
	k.ball(Vector3(0, way.y + 0.95, long + 1.4), Vector3(3.3, 0.95, 3.1), "bark", 12, 6)
	k.solid(Vector3(0, way.y + 1.35, long + 1.2), Vector3(4.6, 1.0, 4.4))
	for i in 7:
		var d := Vector2.from_angle(lerpf(-2.5, 2.5, i / 6.0))
		var far := rng.randf_range(5.0, 7.5)
		var foot := Vector3(d.y * 2.4, way.y + 0.7, long + 1.2 + d.x * 2.2)
		var tip := Vector3(d.y * far, way.y + rng.randf_range(-2.2, -0.9), long + 1.2 + d.x * far)
		k.log_(foot, tip, 0.5, "bark", 0.14)
		c.look.leaf_ball(k.at * tip, rng.randf_range(2.6, 3.4), false, i)
	for i in 5:  # roots in the air
		var out := (i - 2) * 0.7
		k.bent([Vector3(out, 1.4, 0.4), Vector3(out * 2.4, 3.2 + (i % 2), -1.2), Vector3(out * 3.2, 4.6 + (i % 3) * 0.7, -1.0)], [0.5, 0.28, 0.04], "bark")
	k.done({"moss": WorldLook.material("moss", 2.2, Color(1.9, 1.9, 1.1), true), "bark": WorldLook.material("redwood", 1.7, Color(1.1, 1.0, 0.85), true)})


## What's left of something huge.
static func _ribs(c: MudSwamps) -> void:
	var k := OrcKit.new(c, "Ribs")
	k.put(SwampLand.level(SwampLand.RIBS, SwampLand.WATER + 0.7), yaw(Vector2.from_angle(deg_to_rad(16.0))))
	for i in 15:
		k.ball(Vector3(0.15 * sin(i * 1.7), 0.35, -18.0 + i * 2.5), Vector3(0.95, 0.85, 1.35) * (1.0 - absf(i - 6.0) * 0.045), "bone", 8, 5)
		k.log_(Vector3(0, 0.6, -18.0 + i * 2.5), Vector3(0, 2.3 - absf(i - 6.0) * 0.14, -17.2 + i * 2.5), 0.3, "bone", 0.08, 5)
	k.solid(Vector3(0, 0.2, -0.5), Vector3(1.5, 1.3, 36.0))
	for i in 6:
		var z := -11.5 + i * 4.5
		var big := 1.15 - absf(i - 2.5) * 0.14
		for s: float in [-1.0, 1.0]:
			if i == 4 and s > 0.0:  # one broke off and lies next to it
				k.bent([Vector3(2.0, 0.2, z), Vector3(6.0, 0.4, z + 1.5), Vector3(9.0, 0.3, z + 4.5)], [0.6, 0.5, 0.1], "bone")
				k.log_(Vector3(0.6, 0.2, z), Vector3(1.9, 0.9, z), 0.6, "bone", 0.45)
				continue
			var p: Array = [Vector3(s * 0.5, 0.3, z), Vector3(s * 3.9, 0.2, z + 0.3), Vector3(s * 6.5, 2.6, z + 0.8), Vector3(s * 7.2, 5.8, z + 1.4), Vector3(s * 5.6, 8.8, z + 2.0), Vector3(s * 3.4, 10.4, z + 2.4)]
			p = p.map(func(v: Vector3) -> Vector3: return Vector3(v.x * big, v.y * big, v.z))
			k.bent(p, [0.75, 0.7, 0.62, 0.5, 0.34, 0.05], "bone")
			for n in 3:
				var a: Vector3 = p[n]
				var b: Vector3 = p[n + 1]
				k.solid((a + b) * 0.5, Vector3(1.0, 1.0, a.distance_to(b)), Vector3(-asin((b - a).normalized().y), atan2(b.x - a.x, b.z - a.z), 0))
	k.skull(Vector3(0, 1.5, -23.4), 7.0, Vector3(0.1, PI, 0.12), true)
	k.solid(Vector3(0, 1.2, -23.2), Vector3(4.2, 4.6, 5.0))
	k.done()


## One rock, two halves. You can walk through the middle.
static func _split_rock(c: MudSwamps) -> void:
	for s: float in [-1.0, 1.0]:
		c.forest.boulder(SwampLand.level(SwampLand.ROCK + Vector2(s * 8.2, s * 1.2), 4.2), Vector3(13.2, 36.0 - s * 3.0, 21.0), 0.12 * s, 0)
	var rng := _rng(4)
	for i in 9:
		var p := SwampLand.ROCK + Vector2.from_angle(i * 0.7) * rng.randf_range(14.0, 20.0)
		if absf(p.x - SwampLand.ROCK.x) > 5.0:
			c.forest.boulder(SwampLand.spot(p, 0.1), Vector3.ONE * rng.randf_range(1.3, 3.4), rng.randf() * TAU, i)


## The grove of great purple trees round a glowing pool.
static func _hollow(c: MudSwamps) -> void:
	var rng := _rng(5)
	var trunks: Array = []
	for i in 7:
		var a := i * TAU / 7.0 + 0.35
		var p := SwampLand.HOLLOW + Vector2(cos(a) * 18.0, sin(a) * 15.5)
		trunks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(2.1, 2.3, 2.1) * rng.randf_range(0.92, 1.12)), SwampLand.spot(p, -0.4)))
	c.look.plant_swamp(trunks)
	c.look.round_bodies(trunks, 0.62, 4.0)
	for i in 5:  # shelves of fungus and glowing bulbs round the pool
		var a := i * 1.31 + 0.8
		var p := SwampLand.HOLLOW + Vector2(cos(a) * 11.5, sin(a) * 10.5)
		c.look.bulbs(SwampLand.spot(p), 1.0 + 0.25 * (i % 3), i)
	c.look.lamp(SwampLand.level(SwampLand.HOLLOW, 3.0), Color(0.66, 0.35, 1.0), 4.0, 24.0).light_specular = 0.0
	c.look.lamp(SwampLand.level(SwampLand.HOLLOW + Vector2(9, 7), 1.4), Color(1.0, 0.45, 0.25), 1.6, 10.0).light_specular = 0.0


## Roots that run under the water to the hut's island.
static func _roots(c: MudSwamps) -> void:
	var k := OrcKit.new(c, "HutRoots")
	var line: Array = SwampLand.ROOTS
	var rng := _rng(6)
	for n in 4:
		var p: Array = []
		var r: Array = []
		for i in 13:
			var t := i / 12.0 * (line.size() - 1)
			var s := mini(int(t), line.size() - 2)
			var at: Vector2 = (line[s] as Vector2).lerp(line[s + 1], t - s) + Vector2(1.35 * sin(i * 0.9 + n * 1.6), 0.0)
			p.append(SwampLand.level(at, SwampLand.WATER - 0.2 + 0.28 * sin(i * 1.3 + n * 2.0)))
			r.append(0.3 * rng.randf_range(0.8, 1.2))
		k.bent(p, r, "wood", 6)
	k.done()


## The witch's hut. Nobody's home yet.
static func _hut(c: MudSwamps) -> void:
	var k := OrcKit.new(c, "WitchHut")
	var rng := _rng(7)
	var way := yaw(Vector2(0.06, -1))  # its door looks at the roots
	k.put(SwampLand.spot(SwampLand.HUT), way)
	for x: float in [-2.6, 0.0, 2.6]:
		for z: float in [-2.1, 2.1]:
			k.log_(Vector3(x * 1.08, -1.2, z * 1.1), Vector3(x, 1.1, z), 0.22, "dark", 0.18)
	k.box(Vector3(0, 1.1, 0.4), Vector3(6.6, 0.25, 6.2), "dark", 0.0, true)
	var lean := Vector3(0.0, 0, 0.05)  # the whole house leans
	for side: float in [-1.0, 1.0]:
		for i in 9:
			k.box(Vector3(side * 2.75, 2.6, -2.25 + i * 0.55), Vector3(0.16, 3.0, 0.5), "wood", Vector3(rng.randf_range(-0.04, 0.04), 0, lean.z))
		k.solid(Vector3(side * 2.75, 2.6, 0), Vector3(0.2, 3.0, 4.8))
	for i in 10:
		var x := -2.5 + i * 0.55
		k.box(Vector3(x, 2.6, -2.35), Vector3(0.5, 3.0, 0.16), "wood", Vector3(0, 0, rng.randf_range(-0.03, 0.06)))
		if absf(x) > 0.7:
			k.box(Vector3(x, 2.6, 2.35), Vector3(0.5, 3.0, 0.16), "wood", Vector3(0, 0, rng.randf_range(-0.03, 0.06)))
	k.box(Vector3(0, 3.8, 2.35), Vector3(1.7, 0.6, 0.16), "wood")
	k.solid(Vector3(0, 2.6, 0), Vector3(5.6, 3.0, 4.8))
	for x: float in [-0.75, 0.75]:
		k.log_(Vector3(x, 1.2, 2.45), Vector3(x * 0.95, 3.6, 2.45), 0.11, "dark")
	# The roof: an old witch's hat, bent at the top.
	for n in 4:
		k.ball(Vector3(0, 4.05 - n * 0.06, 0), Vector3(4.5, 0.2, 4.1) * (1.0 - n * 0.02), "roof", 14, 4, Vector3(0.05, 0, 0.06))
	k.bent([Vector3(0, 3.9, 0), Vector3(0.1, 5.4, 0), Vector3(0.35, 7.0, -0.1), Vector3(1.1, 8.5, -0.2), Vector3(2.3, 9.2, -0.2)], [3.3, 2.3, 1.35, 0.7, 0.05], "roof", 12)
	k.log_(Vector3(0.04, 4.3, 0), Vector3(0.1, 4.75, 0), 3.15, "purple", 2.85, 12)
	k.log_(Vector3(-1.9, 4.2, -1.2), Vector3(-2.2, 7.2, -1.3), 0.3, "rubble", 0.34)
	c.look.smoke(k.at * Vector3(-2.2, 7.3, -1.3), 0.35)
	# Windows with green light.
	var green := OrcKit.glow(Color(0.45, 1.0, 0.4), 1.6)
	for w: Array in [[Vector3(1.75, 2.7, 2.44), Vector3(0.75, 0.85, 0.06)], [Vector3(2.86, 2.7, 0.2), Vector3(0.06, 0.8, 0.8)], [Vector3(-2.86, 2.7, -0.3), Vector3(0.06, 0.8, 0.8)]]:
		k.box(w[0], w[1], "green")
		for s: float in [-0.5, 0.5]:
			var size: Vector3 = w[1]
			k.box((w[0] as Vector3) + Vector3(0, s * size.y, 0), Vector3(size.x + 0.15, 0.09, size.z + 0.15), "dark")
		k.box(w[0], Vector3(0.06 if size_x(w) else 0.1, w[1].y, 0.1 if size_x(w) else 0.06), "dark")
	# Steps, a lantern, pumpkins, and a kettle that's still bubbling.
	for i in 3:
		k.box(Vector3(0, 0.85 - i * 0.33, 4.0 + i * 0.42), Vector3(1.9, 0.2, 0.5), "dark", 0.02 * i, true)
	for x: float in [-3.0, 3.0]:
		k.log_(Vector3(x, 1.1, 3.3), Vector3(x * 0.96, 4.0, 3.3), 0.13, "dark")
	k.box(Vector3(2.4, 3.1, 3.3), Vector3(0.3, 0.42, 0.3), "green")
	k.log_(Vector3(2.4, 3.3, 3.3), Vector3(2.4, 4.0, 3.3), 0.03, "iron")
	k.ball(Vector3(4.4, 0.75, 3.4), Vector3(0.95, 0.8, 0.95), "iron", 12, 7)
	k.ball(Vector3(4.4, 1.28, 3.4), Vector3(0.78, 0.14, 0.78), "brew", 12, 4)
	for i in 3:
		var d := Vector3(cos(i * 2.1), 0, sin(i * 2.1))
		k.log_(Vector3(4.4, 0.3, 3.4) + d * 0.6, Vector3(4.4, -0.3, 3.4) + d * 0.95, 0.09, "iron")
	k.solid_round(Vector3(4.4, -0.2, 3.4), 0.9, 1.5)
	for i in 4:
		k.box(Vector3(-4.2 + (i % 2) * 0.5, 0.15 + (0.35 if i > 1 else 0.0), 2.2 + i * 0.35), Vector3(0.45, 0.4, 0.45), "yellow", i * 0.8)
	k.done({"green": green, "brew": OrcKit.glow(Color(0.4, 1.0, 0.25), 1.2), "roof": WorldLook.material("shingles", 2.0, Color(0.5, 0.36, 0.62), true)})
	c.look.lamp(k.at * Vector3(1.6, 2.6, 4.6), Color(0.5, 1.0, 0.45), 1.7, 13.0).light_specular = 0.0
	c.look.lamp(k.at * Vector3(4.4, 1.9, 3.4), Color(0.45, 1.0, 0.3), 1.0, 6.0).light_specular = 0.0
	var door := HutDoor.new()
	door.name = "HutDoor"
	c.add_child(door)
	door.transform = k.at * Transform3D(Basis.IDENTITY, Vector3(0, 2.35, 2.5))


static func size_x(w: Array) -> bool:
	return (w[1] as Vector3).x > (w[1] as Vector3).z


## The beavers' dam: a ridge in the land (SwampLand), covered in sticks.
static func _dam(c: MudSwamps) -> void:
	var k := OrcKit.new(c, "BeaverDam")
	var rng := _rng(8)
	k.put(SwampLand.level(SwampLand.DAM, SwampLand.WATER), yaw(SwampLand.DAM_WAY))
	for i in 130:
		var z := rng.randf_range(-10.5, 10.5)
		var x := rng.randf_range(-3.2, 3.2)
		var half := rng.randf_range(0.8, 1.9)
		var turn := rng.randf_range(-1.1, 1.1) + (PI * 0.5 if i % 3 == 0 else 0.0)
		var d := Vector3(sin(turn), rng.randf_range(-0.16, 0.16), cos(turn)) * half
		var at := Vector3(x, 0.5 - maxf(absf(x) - 1.4, 0.0) * 0.42 + rng.randf_range(-0.06, 0.08), z)
		k.log_(at - d, at + d, rng.randf_range(0.06, 0.13), ["wood", "dark", "straw"][i % 3], -1.0, 5)
	k.ball(Vector3(-4.6, 0.1, 5.0), Vector3(2.6, 1.5, 2.6), "dark", 11, 6)  # their house
	for i in 40:
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		k.log_(Vector3(-4.6, 0.0, 5.0) + d * 2.7, Vector3(-4.6, rng.randf_range(0.9, 1.7), 5.0) + d.rotated(Vector3.UP, 0.6) * rng.randf_range(0.6, 1.7), 0.09, ["wood", "straw"][i % 2], 0.06, 5)
	k.solid_round(Vector3(-4.6, -1.2, 5.0), 2.2, 2.5)
	k.done()


static func _pads(c: MudSwamps, mid: Vector2, r: float, many: int, seed_: int) -> void:
	var rng := _rng(seed_)
	var k := OrcKit.new(c, "LilyPads")
	k.see = 110.0
	k.put(SwampLand.level(mid, SwampLand.WATER + 0.02))
	for i in many:
		var d := Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf())
		if SwampLand.water_depth(mid + d) < 0.08:
			continue
		k.ball(Vector3(d.x, 0, d.y), Vector3(1, 0.05, 1) * rng.randf_range(0.35, 0.75), "pad", 9, 3)
		if i % 5 == 0:
			k.ball(Vector3(d.x, 0.16, d.y), Vector3(0.16, 0.14, 0.16), "pink", 6, 4)
	k.done({"pad": WorldLook.material("moss", 1.4, Color(1.6, 2.2, 1.1), true)})


static func _frogs(c: MudSwamps) -> void:
	_pads(c, SwampLand.FROGS, 8.0, 34, 9)
	for p: Array in [[Vector2(150, 112), 14.0], [Vector2(300, 138), 12.0], [Vector2(92, 222), 14.0], [Vector2(352, 214), 13.0], [Vector2(62, 330), 12.0]]:
		_pads(c, p[0], p[1], 26, int(p[0].x))


## A mud bath, trampled flat.
static func _wallow(c: MudSwamps) -> void:
	var rng := _rng(10)
	for i in 9:
		var a := i * 0.72
		c.forest.boulder(SwampLand.spot(SwampLand.WALLOW + Vector2.from_angle(a) * rng.randf_range(14.0, 17.0), 0.0), Vector3.ONE * rng.randf_range(0.8, 1.9), a, i)
	c.forest.stump(SwampLand.spot(SwampLand.WALLOW + Vector2(-12, -9)), 0.9, 1.0)


## The magpies' nest: on an old stump, full of things that aren't theirs.
static func _nest(c: MudSwamps) -> void:
	var at := SwampLand.spot(SwampLand.NEST)
	var k := OrcKit.new(c, "MagpieTree")
	var rng := _rng(11)
	k.put(at)
	k.log_(Vector3(0, -0.6, 0), Vector3(0, 0.75, 0), 1.9, "wood", 1.6, 11)
	k.solid_round(Vector3(0, -0.4, 0), 1.6, 1.1)
	k.bent([Vector3(1.1, 0.5, -0.6), Vector3(1.9, 3.2, -1.2), Vector3(1.4, 5.6, -1.9), Vector3(2.4, 7.6, -2.2)], [0.75, 0.5, 0.32, 0.06], "wood")
	k.bent([Vector3(1.6, 4.4, -1.6), Vector3(0.0, 5.6, -1.0), Vector3(-1.4, 5.9, -0.6)], [0.24, 0.15, 0.04], "wood")
	k.solid_round(Vector3(1.5, 0, -0.9), 0.6, 4.0)
	for i in 70:
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var e := d.rotated(Vector3.UP, rng.randf_range(0.5, 1.0))
		k.log_(Vector3(0, rng.randf_range(0.75, 1.15), 0) + d * rng.randf_range(1.0, 1.5), Vector3(0, rng.randf_range(0.75, 1.25), 0) + e * rng.randf_range(1.0, 1.6), 0.045, ["wood", "dark", "straw"][i % 3], -1.0, 4)
	k.done()
	var nest := MagpieNest.new()
	nest.name = "MagpieNest"
	c.add_child(nest)
	nest.position = at + Vector3(0, 0.8, 0)


static func _leeches(c: MudSwamps) -> void:
	var rng := _rng(12)
	var dead: Array = []
	for i in 7:
		var a := i * 0.9
		dead.append(Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3.ONE * rng.randf_range(0.6, 0.95)), SwampLand.spot(SwampLand.LEECHES + Vector2.from_angle(a) * rng.randf_range(12.0, 16.0), -0.3)))
	dead = dead.filter(func(t: Transform3D) -> bool: return SwampLand.water_depth(SwampLand.to_map(t.origin)) < 0.6)
	c.look.scatter(OrcLook.dead_trees()[2], dead, OrcLook.wood_material(), 160.0)
	c.look.round_bodies(dead, 0.4, 5.0)
