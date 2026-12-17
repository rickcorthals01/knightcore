class_name ManaWell
extends HubZone
## The Mana Well (GDD §36.2): a huge well on stone steps at the crossing of three roads, beside Lake Sally.
## Where its water runs over, everything grew too big. RegionStreamer loads it when you're near.

const WELL := Vector2(190, 136)
const ENTRY := Vector2(12, 177.4)
const WEST := [Vector2(-44, 179), Vector2(-10, 178), Vector2(40, 176), Vector2(90, 168), Vector2(134, 156), Vector2(161, 147)]
const EAST := [Vector2(219, 142), Vector2(256, 148), Vector2(300, 142), Vector2(340, 126), Vector2(392, 112), Vector2(424, 106)]
const SOUTH := [Vector2(190, 166), Vector2(186, 196), Vector2(196, 232), Vector2(190, 268), Vector2(196, 312), Vector2(198, 344)]
const SPILL := [Vector2(182, 128), Vector2(166, 112), Vector2(160, 94), Vector2(168, 76), Vector2(164, 50)]
const SPILL2 := [Vector2(200, 146), Vector2(224, 170), Vector2(252, 190), Vector2(282, 214)]
const SHORE := [Vector2(-80, 66), Vector2(-20, 64), Vector2(30, 58), Vector2(70, 46), Vector2(112, 52), Vector2(150, 60), Vector2(196, 54), Vector2(236, 46), Vector2(270, 56), Vector2(310, 62), Vector2(348, 48), Vector2(400, 40), Vector2(460, 42)]
const LAKE_Y := -1.0  # the lake's water
const BOARD := Vector2(156, 166)
const HOUSE := Vector2(236, 120)
const CART := Vector2(147, 133)
const FIRE := Vector2(224, 101)
const PARKING := Vector2(160, 184)
const MEADOW := Vector2(84, 92)
const SHALLOWS := Vector2(286, 84)
const STONES := Vector2(112, 240)
const POOL := Vector2(292, 220)
## Ponds: [middle, radius, how deep, their water].
const PONDS := [[Vector2(72, 90), 7.0, 0.55, -0.16], [Vector2(94, 83), 5.5, 0.55, -0.16], [Vector2(91, 101), 6.0, 0.55, -0.16], [Vector2(76, 105), 4.5, 0.55, -0.16], [POOL, 14.0, 0.95, -0.35]]
const CYAN := Color(0.3, 0.82, 1.0)

## DRAFT lines: rewrite freely.
const KEEPER := ["One sip each. I've seen what happens after two.", "The snails were this big when I got here. The second week they were that big.", "Elementals fall apart into mana drops. I buy those. Don't lick them first."]
const SELLER := ["Well water, in a bottle. Completely different from the free water behind you.", "The bottle is what you pay for."]

static var _land_: HubLand
var _stones: Array = []
var _time := 0.0


static func get_land() -> HubLand:
	if _land_ == null:
		var l := HubLand.new(Transform3D(Basis.IDENTITY, Vector3(880, -2.4, -3290)))
		l.seed_ = 3690
		l.on_road = false
		l.hills = 3.5
		var ring: Array = []
		for i in 33:
			ring.append(WELL + Vector2.from_angle(TAU * i / 32.0) * 31.0)
		l.tracks = [[WEST, 3.0], [EAST, 3.0], [SOUTH, 3.0], [ring, 2.8]]
		l.streams = [[SPILL, 0.75], [SPILL2, 0.75]]
		l.clears = [[WELL, 37.0], [HOUSE, 14.0], [CART, 9.0], [BOARD, 10.0], [FIRE, 10.0], [PARKING, 11.0], [MEADOW, 25.0], [SHALLOWS, 25.0], [STONES, 31.0], [POOL, 27.0], [Vector2(206, 56), 11.0], [Vector2(350, 123), 8.0], [Vector2(194, 286), 8.0]]
		l.muds = [[FIRE, 8.0, 0.75], [BOARD + Vector2(0, 2), 8.0, 0.75], [PARKING, 10.0, 0.8], [HOUSE + Vector2(-6, 5), 8.0, 0.7], [CART + Vector2(2, 2), 7.0, 0.7], [STONES, 9.0, 0.6], [POOL, 18.0, 0.7]]
		for p: Array in PONDS.slice(0, 4):
			l.muds.append([p[0], float(p[1]) + 3.0, 0.65])
		for x in range(-30, 415, 11):  # the beach
			l.muds.append([Vector2(x, shore(x) - 4.0), 12.0, 0.72])
		l.meadows = [[WELL, 46.0], [MEADOW, 30.0], [SHALLOWS, 30.0], [STONES, 34.0], [POOL, 32.0], [Vector2(150, 160), 26.0], [HOUSE, 20.0], [Vector2(300, 170), 30.0], [Vector2(40, 130), 30.0]]
		l.shape = _shape
		l.blocked = _in_water
		_land_ = l
	return _land_


## Where the lake starts (map y) at this x. The Shallows are a bay.
static func shore(x: float) -> float:
	var y := 60.0
	for i in SHORE.size() - 1:
		var a: Vector2 = SHORE[i]
		var b: Vector2 = SHORE[i + 1]
		if x >= a.x and x <= b.x:
			y = lerpf(a.y, b.y, smoothstep(a.x, b.x, x))
	return y + 36.0 * exp(-pow((x - SHALLOWS.x) / 24.0, 2.0))


static func _shape(p: Vector2, y: float) -> float:
	var s := p.y - shore(p.x)
	if s < 34.0:
		y = lerpf(minf(y, 0.3), y, smoothstep(8.0, 34.0, s))
		var bed := lerpf(-1.45, -2.2, smoothstep(-30.0, -60.0, s))
		y = lerpf(bed, y, smoothstep(-13.0, 9.0, s))
	for q: Array in PONDS:
		y -= float(q[2]) * (1.0 - smoothstep(float(q[1]) - 2.5, float(q[1]) + 1.5, p.distance_to(q[0])))
	return y


## In the water, or where something stands: nothing grows there.
static func _in_water(p: Vector2, room: float) -> bool:
	return BoarTracks.is_on(BoarTracks.WELL_WAY, p, room) or p.distance_to(WELL) < 28.5 or p.distance_to(HOUSE) < 6.0 or p.distance_to(CART) < 3.5 or p.y - shore(p.x) < room + 3.0 or PONDS.any(func(q: Array) -> bool: return p.distance_to(q[0]) < float(q[1]) + room + 1.0)


static func entry() -> Vector3:
	return get_land().frame * Vector3(ENTRY.x, 1.2, ENTRY.y)


static func entry_yaw() -> float:
	return -PI * 0.5


func _init() -> void:
	hub = "well"
	land = get_land()
	pace = 11.0
	groups = [["small", MEADOW, 13.0, 6, false], ["shallows", SHALLOWS, 13.0, 6, false], ["boars", STONES, 14.0, 8, false], ["spill", POOL, 15.0, 3, false]]


func _all_places() -> Array:
	return [_lake, _ponds, _the_well, _stream_bridges, _yard, _house, _cart, _pier, _stone_meadow, _big_plants, _gates, _folk, _words]


func _gaps() -> Array:
	return [[Vector2(0, 177.6), 5.0]]


## From the road's own walls to the gap in this land's.
func _edges() -> void:
	super()
	var body := StaticBody3D.new()
	body.name = "WayIn"
	for side: float in [-1.0, 1.0]:
		var a := land.to_map(ManaRoad.spot(ManaRoad.length(), ManaRoad.WALL * side))
		var b := Vector2(0, 177.6 + 5.0 * side)
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.0, 70.0, a.distance_to(b) + 1.5)
		var col := CollisionShape3D.new()
		col.shape = shape
		var mid := (a + b) * 0.5
		col.position = Vector3(mid.x, 20.0, mid.y)
		col.rotation.y = atan2(b.x - a.x, b.y - a.y)
		body.add_child(col)
	add_child(body)


# --- Water ------------------------------------------------------------------------------------------------

## Glowing mana water.
static func mana_material() -> ShaderMaterial:
	if _mana == null:
		_mana = ShaderMaterial.new()
		_mana.shader = preload("res://assets/shaders/mana_water.gdshader")
		_mana.set_shader_parameter("noise_tex", load(WorldLook.TEX % "mud"))
	return _mana

static var _mana: ShaderMaterial


func _stream_material() -> Material:
	return mana_material()


func _water_y(p: Vector2) -> float:
	return lerpf(LAKE_Y + 0.03, land.water, smoothstep(-3.0, 9.0, p.y - shore(p.x)))


func _lake() -> void:
	var line := PackedVector2Array()
	for x in range(-40, 421, 10):
		line.append(Vector2(x, shore(x) + 14.0))
	# Past this land it goes on over the plain, with a bending shore.
	for p: Vector2 in [Vector2(424, 18), Vector2(470, 30), Vector2(530, 10), Vector2(600, -60), Vector2(590, -170), Vector2(500, -260), Vector2(380, -300), Vector2(240, -280), Vector2(90, -310), Vector2(-60, -270), Vector2(-150, -190), Vector2(-190, -100), Vector2(-160, -30), Vector2(-100, 8), Vector2(-44, 20)]:
		line.append(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := Geometry2D.triangulate_polygon(line)
	for i in range(0, index.size(), 3):
		var t := [line[index[i]], line[index[i + 1]], line[index[i + 2]]]
		if ((t[1] - t[0]) as Vector2).cross(t[2] - t[0]) < 0.0:
			t.reverse()
		for p: Vector2 in t:
			st.set_uv(Vector2.ZERO)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, LAKE_Y, p.y))
	var mi := WorldLook.mesh(self, st.commit(), Vector3.ZERO, OrcLook.water_material(Color(0.13, 0.36, 0.52), 0.06))
	mi.name = "LakeSally"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in range(-20, 380, 20):
		_wet(Vector2(x + 10, shore(x + 10) * 0.5 - 3.0), Vector2(20.5, shore(x + 10) + 2.0), LAKE_Y)


## Water you wade through: a box from this height down.
func _wet(mid: Vector2, size: Vector2, top: float) -> void:
	var w := Water.new()
	w.name = "Wet"
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 1.2, size.y)
	var col := CollisionShape3D.new()
	col.shape = shape
	w.add_child(col)
	w.position = Vector3(mid.x, top - 0.75, mid.y)
	add_child(w)


func _ponds() -> void:
	for q: Array in PONDS:
		var big: bool = q[0] == POOL
		look.water(Vector3(q[0].x, q[3], q[0].y), float(q[1]) + 0.8, mana_material() if big else OrcLook.water_material(Color(0.2, 0.5, 0.62), 0.05))
		_wet(q[0], Vector2.ONE * float(q[1]) * 1.6, q[3])
	look.lamp(land.local(POOL, 2.6), CYAN, 2.0, 18.0)


# --- The well ---------------------------------------------------------------------------------------------

func _the_well() -> void:
	var k := OrcKit.new(self, "Well")
	k.put(Vector3(WELL.x, 0, WELL.y))
	# Steps, in two flights. You walk up over a smooth slope.
	for s: Array in [[27.0, 0.0, 0.22], [26.0, 0.2, 0.42], [25.0, 0.4, 0.62], [17.6, 0.6, 0.82], [16.6, 0.8, 1.02], [15.6, 1.0, 1.22]]:
		k.log_(Vector3(0, float(s[1]) - 0.4, 0), Vector3(0, s[2], 0), s[0], "stone", -1.0, 40)
	_cone(k, 27.4, 24.8, 0.0, 0.62)
	_cone(k, 18.0, 15.4, 0.6, 1.22)
	# The wall round the water, with a rim.
	for i in 28:
		var a := TAU * i / 28.0
		var d := Vector3(sin(a), 0, cos(a))
		k.box(d * 11.2 + Vector3(0, 1.75, 0), Vector3(2.62, 1.1, 1.3), "stone", a)
		k.box(d * 11.2 + Vector3(0, 2.4, 0), Vector3(2.72, 0.22, 1.65), "rubble", a)
	# The stones round it, with a glowing sign each.
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var d := Vector3(sin(a), 0, cos(a)) * 21.2
		var tall := 4.6 + 0.9 * (i % 3)
		k.box(d + Vector3(0, 0.6 + tall * 0.5, 0), Vector3(2.0, tall, 0.95), "rubble", Vector3(0.03 * (i % 3 - 1), a, 0.03 * (i % 2)), true)
		k.box(d + Vector3(0, 0.75 + tall, 0), Vector3(1.5, 0.5, 0.8), "rubble", Vector3(0, a, 0.14 * (i % 2 * 2 - 1)))
		for side: float in [-1.0, 1.0]:
			var front := d + Vector3(sin(a), 0, cos(a)) * 0.5 * side
			k.box(front + Vector3(0, 0.6 + tall * 0.6, 0), Vector3(0.16, 1.5, 0.08), "rune", a)
			k.box(front + Vector3(0, 0.6 + tall * 0.6 + 0.3 * (i % 3 - 1), 0), Vector3(0.8, 0.16, 0.08), "rune", Vector3(0, a, 0.7 * (i % 2)))
	# Where the water comes out from under the steps.
	for a: float in [-PI * 0.75, PI * 0.25]:
		var d := Vector3(sin(a), 0, cos(a))
		k.box(d * 26.9 + Vector3(0, 0.0, 0), Vector3(4.2, 0.9, 0.6), "black", a)
		for s: float in [-1.0, 1.0]:
			k.box(d * 27.1 + Vector3(d.z, 0, -d.x) * s * 2.5 + Vector3(0, 0.2, 0), Vector3(1.0, 1.4, 1.2), "rubble", a)
		k.box(d * 27.1 + Vector3(0, 0.75, 0), Vector3(6.0, 0.4, 1.2), "rubble", a)
	k.done({"rune": OrcKit.glow(CYAN, 2.4), "stone": WorldLook.material("stone_wall", 3.4, Color(1.25, 1.2, 1.02), true), "rubble": WorldLook.material("cliff", 2.6, Color(2.0, 1.95, 1.75), true)})
	look.water(Vector3(WELL.x, 2.0, WELL.y), 10.8, mana_material())
	look.lamp(Vector3(WELL.x, 5.0, WELL.y), CYAN, 4.0, 30.0)
	# Stones that hang over it and turn.
	for i in 6:
		var n := Node3D.new()
		n.name = "HangingStone"
		add_child(n)
		var s := OrcKit.new(n, "Stone")
		s.stone(Vector3.ZERO, Vector3(1.1, 1.5, 1.0) * (0.7 + 0.18 * (i % 4)), i * 1.3)
		s.done()
		_stones.append([n, i * TAU / 6.0, 5.0 + (i % 3) * 2.0, 5.4 + (i % 2) * 1.8])
	var drink := WellDrink.new()
	drink.name = "WellDrink"
	drink.position = Vector3(WELL.x, 0, WELL.y)
	for i in 28:
		var a := TAU * i / 28.0
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.7, 2.6, 1.5)
		col.shape = shape
		col.position = Vector3(sin(a) * 11.2, 1.3, cos(a) * 11.2)
		col.rotation.y = a
		drink.add_child(col)
	add_child(drink)
	var lid := StaticBody3D.new()  # (you can't jump in yet)
	lid.name = "WellLid"
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 11.8
	shape.height = 40.0
	col.shape = shape
	col.position = Vector3(WELL.x, 23.0, WELL.y)
	lid.add_child(col)
	add_child(lid)


## A smooth slope you walk on, from radius r0 at height y0 to r1 at y1.
func _cone(k: OrcKit, r0: float, r1: float, y0: float, y1: float) -> void:
	var pts := PackedVector3Array()
	for i in 32:
		var d := Vector3(sin(TAU * i / 32.0), 0, cos(TAU * i / 32.0))
		pts.append(d * r0 + Vector3(0, y0, 0))
		pts.append(d * r0 + Vector3(0, y0 - 0.5, 0))
		pts.append(d * r1 + Vector3(0, y1, 0))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	k._shape(shape, Transform3D.IDENTITY)


## Slabs where the round road crosses the streams.
func _stream_bridges() -> void:
	var k := OrcKit.new(self, "SlabBridge")
	for a: float in [-PI * 0.75, PI * 0.25]:
		var d := Vector3(sin(a), 0, cos(a)) * 31.2
		k.put(Vector3(WELL.x + d.x, 0, WELL.y + d.z), a)
		k.box(Vector3(0, -0.08, 0), Vector3(9.4, 0.28, 6.0), "stone", 0.0, true)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0, 0.14, s * 3.1), Vector3(8.6, 0.4, 0.4), "rubble", 0.0, true)
	k.done()


# --- Round the well ----------------------------------------------------------------------------------------

static func _yaw(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


func _yard() -> void:
	_board(BOARD, BOARD + Vector2(0.4, 1))
	look.fire(land.local(FIRE), 0.9)
	var k := OrcKit.new(self, "Yard")
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		k.put(land.local(FIRE + Vector2(cos(a), sin(a)) * 3.3), -a)
		k.log_(Vector3(0, 0.28, -1.0), Vector3(0, 0.28, 1.0), 0.28, "wood", -1.0, 8, true)
	k.put(land.local(PARKING + Vector2(-1, 6)))
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		k.log_(Vector3(x, -0.3, 0), Vector3(x, 0.95, 0), 0.12, "wood", 0.1, 7, true)
	k.log_(Vector3(-6.3, 0.72, 0), Vector3(6.3, 0.72, 0), 0.09, "wood", -1.0, 6)
	k.solid(Vector3(0, 0.5, 0), Vector3(12.4, 1.0, 0.2))
	# "One sip each."
	k.put(Vector3(WELL.x - 1.5, 1.22, WELL.y + 13.6), 0.15)
	k.log_(Vector3.ZERO, Vector3(0, 1.1, 0), 0.06, "wood", -1.0, 6)
	k.box(Vector3(0, 1.3, 0), Vector3(1.5, 0.55, 0.07), "wood", 0.0, true)
	k.done()
	var words := ShopKit.letters(self, "One sip each.", Vector3.ZERO, 40, Color(0.98, 0.93, 0.8))
	words.transform = Transform3D(Basis(Vector3.UP, 0.15), Vector3(WELL.x - 1.5, 1.22, WELL.y + 13.6)) * Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0.05))
	for p: Vector2 in [Vector2(152, 178), Vector2(222, 150), Vector2(182, 172)]:
		var lamp := StreetLamp.new()
		lamp.style = StreetLamp.Style.LANTERN
		lamp.position = land.local(p)
		add_child(lamp)


## The Keeper lives in a mushroom.
func _house() -> void:
	var node := Node3D.new()
	node.name = "KeepersHouse"
	node.position = land.local(HOUSE)
	node.rotation.y = _yaw(HOUSE, WELL + Vector2(20, 14))
	add_child(node)
	var k := OrcKit.new(node, "Mushroom")
	const R := 4.6
	k.log_(Vector3(0, -0.4, 0), Vector3(0, 0.14, 0), R + 0.5, "stone", -1.0, 18, true)
	k.log_(Vector3(0, 0.14, 0), Vector3(0, 0.17, 0), R, "planks", -1.0, 18)
	for i in 16:  # the stem, with a doorway in front (+z)
		var a := TAU * i / 16.0
		var d := Vector3(sin(a), 0, cos(a))
		if i == 0:
			k.box(d * R + Vector3(0, 3.5, 0), Vector3(2.0, 1.8, 0.5), "stem", a, true)
			continue
		k.box(d * R + Vector3(0, 2.2, 0), Vector3(1.96, 4.4, 0.5), "stem", a, true)
		if i in [4, 12]:
			k.box(d * R + Vector3(0, 2.1, 0), Vector3(0.9, 0.9, 0.62), "warm", a)
			k.box(d * R + Vector3(0, 2.1, 0), Vector3(0.08, 0.9, 0.68), "dark", a)
			k.box(d * R + Vector3(0, 2.1, 0), Vector3(0.9, 0.08, 0.68), "dark", a)
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * 0.95, 0.1, R + 0.1), Vector3(s * 0.95, 2.65, R + 0.1), 0.13, "wood")
	k.log_(Vector3(-1.1, 2.65, R + 0.1), Vector3(1.1, 2.65, R + 0.1), 0.14, "wood")
	_cap(k, Vector3(0, 4.0, 0), 8.2, 4.4, "cap")
	k.solid_round(Vector3(0, 4.3, 0), 7.2, 1.2)
	# A crooked chimney.
	k.log_(Vector3(3.0, 6.5, -1.5), Vector3(3.2, 9.4, -1.5), 0.4, "stone", 0.36, 8)
	# Inside: a table with bottles and a shelf.
	k.box(Vector3(2.6, 0.95, -1.6), Vector3(1.6, 0.1, 1.0), "wood", -0.9)
	k.solid(Vector3(2.6, 0.6, -1.6), Vector3(1.5, 0.9, 0.9), -0.9)
	k.log_(Vector3(2.6, 0.15, -1.6), Vector3(2.6, 0.9, -1.6), 0.14, "dark")
	for i in 3:
		k.log_(Vector3(2.2 + i * 0.35, 1.0, -1.9 + i * 0.3), Vector3(2.2 + i * 0.35, 1.3, -1.9 + i * 0.3), 0.08, "mana", 0.05, 7)
	k.done({"stem": WorldLook.material("plaster", 2.2, Color(0.95, 0.88, 0.72), true), "cap": WorldLook.material("plaster", 3.0, Color(0.72, 0.16, 0.18), true), "spot": WorldLook.material("plaster", 1.6, Color(1.0, 0.95, 0.85), true),
		"planks": WorldLook.material("planks", 1.8, Color(0.8, 0.66, 0.5), true), "warm": OrcKit.glow(Color(1.0, 0.66, 0.3), 0.9), "mana": OrcKit.glow(CYAN, 1.2)})
	var bed := _bed(Vector3(-2.2, 0.18, -1.4), node, 0.5)
	bed.set("price", 0)
	look.smoke(node.transform * Vector3(3.2, 9.5, -1.5), 0.35)
	look.lamp(node.transform * Vector3(0, 3.0, 0), Color(1.0, 0.76, 0.46), 2.4, 8.0)
	_counter("res://data/shops/keepers_shelf.tres", Vector3(-4.4, 0.0, 6.0), Color(0.45, 0.33, 0.2), node, -0.35)


## A mushroom's cap: a dome with spots, and gills under it.
func _cap(k: OrcKit, at: Vector3, r: float, tall: float, kind: String, spots := true) -> void:
	var rows := 5
	var sides := 18 if r > 3.0 else 12
	var p := func(i: int, j: int) -> Vector3:
		var up := PI * 0.5 * j / rows
		return at + Vector3(sin(TAU * i / sides) * cos(up) * r, sin(up) * tall, cos(TAU * i / sides) * cos(up) * r)
	for j in rows:
		for i in sides:
			var mid: Vector3 = p.call(i, j) + p.call(i + 1, j + 1) - at * 2.0
			k.quad(k.at * p.call(i, j), k.at * p.call(i + 1, j), k.at * p.call(i + 1, j + 1), k.at * p.call(i, j + 1), k.at.basis * (mid + Vector3(0, 0.2, 0)), kind)
	for i in sides:  # under it
		k.quad(k.at * p.call(i, 0), k.at * p.call(i + 1, 0), k.at * (at + Vector3(0, tall * 0.16, 0)), k.at * (at + Vector3(0, tall * 0.16, 0)), -k.at.basis.y, "stem")
	if spots:
		for i in 11:
			var up := 0.35 + 0.95 * fposmod(i * 0.39, 1.0)
			var a := i * 2.4
			var d := Vector3(sin(a) * cos(up) * r, sin(up) * tall, cos(a) * cos(up) * r)
			var size := r * (0.09 + 0.05 * (i % 3))
			k.ball(at + d * 0.985, Vector3(size * 1.15, size * 0.16, size * 1.15), "spot", 9, 4, Vector3(PI * 0.5 - atan2(sin(up) / tall, cos(up) / r), a, 0))


func _cart() -> void:
	var node := Node3D.new()
	node.name = "BottleCart"
	node.position = land.local(CART)
	node.rotation.y = _yaw(CART, CART + Vector2(5, 8))
	add_child(node)
	var k := OrcKit.new(node, "Cart")
	k.box(Vector3(0, 0.8, 0), Vector3(3.6, 0.16, 1.7), "wood", 0.0, true)
	k.box(Vector3(0, 1.1, -0.78), Vector3(3.6, 0.5, 0.1), "purple")
	for s: float in [-1.0, 1.0]:
		k.wheel(Vector3(s * 1.95, 0.6, -0.2), 0.6, "dark")
		for z: float in [-0.75, 0.75]:
			k.log_(Vector3(s * 1.7, 0.1 if z > 0.0 else 0.8, z), Vector3(s * 1.7, 2.75, z), 0.06, "wood")
		k.log_(Vector3(s * 0.8, 0.8, -0.8), Vector3(s * 0.7, 0.55, -2.2), 0.06, "wood")
	for i in 6:  # a striped roof
		k.sheet(Vector3(-1.95 + i * 0.65, 3.05, -0.2), Vector3(-1.3 + i * 0.65, 3.05, -0.2), Vector3(-1.3 + i * 0.65, 2.6, 1.15), Vector3(-1.95 + i * 0.65, 2.6, 1.15), "purple" if i % 2 else "bone")
		k.sheet(Vector3(-1.95 + i * 0.65, 3.05, -0.2), Vector3(-1.3 + i * 0.65, 3.05, -0.2), Vector3(-1.3 + i * 0.65, 2.75, -1.0), Vector3(-1.95 + i * 0.65, 2.75, -1.0), "purple" if i % 2 else "bone")
	for i in 14:
		var at := Vector3(-1.5 + (i % 7) * 0.5, 0.88, -0.45 + 0.4 * (i / 7))
		k.log_(at, at + Vector3(0, 0.28, 0), 0.09, "mana", 0.085, 7)
		k.log_(at + Vector3(0, 0.28, 0), at + Vector3(0, 0.42, 0), 0.085, "mana", 0.035, 7)
		k.log_(at + Vector3(0, 0.42, 0), at + Vector3(0, 0.47, 0), 0.04, "wood", -1.0, 6)
	k.done({"mana": OrcKit.glow(CYAN, 1.1)})
	_counter("res://data/shops/bottle_cart.tres", Vector3(0, 0, 1.45), Color(0.4, 0.27, 0.45), node)
	look.lamp(node.transform * Vector3(0, 2.3, 0.6), Color(0.75, 0.85, 1.0), 1.6, 7.0)


## The planks in the lake.
func _pier() -> void:
	var k := OrcKit.new(self, "Pier")
	k.put(Vector3(206, 0, 0))
	var from := shore(206.0) + 8.0
	for i in 34:
		k.box(Vector3(0.04 * (i % 3 - 1), 0.02, from - 0.5 - i * 1.0), Vector3(3.4, 0.1, 0.9), "wood", 0.012 * (i % 3 - 1))
	for i in 10:
		k.box(Vector3(0, 0.03, from - 34.0 - i * 0.72), Vector3(9.0, 0.1, 0.64), "wood", 0.01 * (i % 3 - 1))
	k.solid(Vector3(0, -0.1, from - 17.0), Vector3(3.4, 0.34, 35.0))
	k.solid(Vector3(0, -0.1, from - 37.4), Vector3(9.0, 0.34, 7.4))
	for i in 5:
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * 1.75, -2.6, from - 5.0 - i * 6.5), Vector3(s * 1.75, 0.75, from - 5.0 - i * 6.5), 0.16, "dark", 0.14)
	for s: float in [-1.0, 1.0]:
		for z: float in [34.4, 40.6]:
			k.log_(Vector3(s * 4.4, -2.6, from - z), Vector3(s * 4.4, 0.9, from - z), 0.17, "dark", 0.15, 7, true)
	k.done()


## Where the giant boar will fight: seven big stones round an open meadow.
func _stone_meadow() -> void:
	for i in 7:
		var a := i * TAU / 7.0 + 0.2
		var node := Node3D.new()
		node.name = "MeadowStone"
		node.add_to_group("meadow_stones")
		node.position = land.local(STONES + Vector2(cos(a), sin(a)) * 21.0)
		node.rotation.y = a
		add_child(node)
		var k := OrcKit.new(node, "BigStone")
		var tall := 4.4 + 0.5 * (i % 3)
		k.stone(Vector3(0, tall * 0.24, 0), Vector3(3.2, tall * 1.5, 2.6), i * 0.9)
		k.solid_round(Vector3(0, -0.2, 0), 1.35, tall * 0.9)
		k.done()


# --- Everything that grew too big ------------------------------------------------------------------------------

func _big_plants() -> void:
	var k: OrcKit
	var petals := ["bone", "pink", "purple", "blue"]
	var n := 0
	for line: Array in [SPILL, SPILL2]:
		for i in 46:
			var leg := _rng.randi() % (line.size() - 1)
			var way: Vector2 = line[leg + 1] - line[leg]
			var p: Vector2 = line[leg] + way * _rng.randf() + way.orthogonal().normalized() * (1.0 if i % 2 else -1.0) * _rng.randf_range(4.6, 13.0)
			if not _room(p, 1.6):
				continue
			n += 1
			k = OrcKit.new(self, "Grown%d" % n)
			k.see = 190.0
			k.put(land.local(p), _rng.randf() * TAU)
			if i % 3 == 2:
				var r := _rng.randf_range(1.0, 2.7)
				var tall := r * _rng.randf_range(1.3, 2.0)
				k.bent([Vector3(0, -0.2, 0), Vector3(r * 0.12, tall * 0.5, 0), Vector3(0, tall + r * 0.15, 0)], [r * 0.34, r * 0.24, r * 0.22], "stem", 9)
				_cap(k, Vector3(0, tall, 0), r, r * 0.66, "cap%d" % (i % 4))
				k.solid_round(Vector3.ZERO, r * 0.3, tall)
			else:
				_flower(k, _rng.randf_range(2.2, 5.6), petals[_rng.randi() % 4])
			k.done(_grown_kinds())
	for s: Array in [[Vector2(136, 118), Vector2(150, 96)], [Vector2(236, 196), Vector2(262, 178)]]:
		var snail := GiantSnail.new()
		snail.land = land
		snail.from = s[0]
		snail.to = s[1]
		add_child(snail)


static func _grown_kinds() -> Dictionary:
	return {"stem": WorldLook.material("plaster", 1.2, Color(0.9, 0.86, 0.72), true), "spot": WorldLook.material("plaster", 1.0, Color(1.0, 0.96, 0.88), true), "green": WorldLook.material("moss", 0.9, Color(1.6, 2.1, 1.0), true),
		"cap0": WorldLook.material("plaster", 1.8, Color(0.2, 0.42, 0.78), true), "cap1": WorldLook.material("plaster", 1.8, Color(0.45, 0.25, 0.7), true), "cap2": WorldLook.material("plaster", 1.8, Color(0.75, 0.2, 0.22), true), "cap3": WorldLook.material("plaster", 1.8, Color(0.15, 0.55, 0.6), true)}


## Room for something this big: not on a road, in the water, or where people walk.
func _room(p: Vector2, r: float) -> bool:
	if land.value(land.track, p) < r + 1.0 or land.value(land.stream, p) < r + 2.6 or _in_water(p, r) or p.distance_to(WELL) < 36.0:
		return false
	for c: Array in [[HOUSE, 11.0], [CART, 7.0], [BOARD, 7.0], [FIRE, 8.0], [PARKING, 10.0], [POOL, 17.0], [Vector2(206, 56), 9.0]]:
		if p.distance_to(c[0]) < float(c[1]):
			return false
	return true


func _flower(k: OrcKit, tall: float, petal: String) -> void:
	var r := tall * 0.25
	var top := Vector3(tall * 0.1, tall, tall * 0.08)
	k.bent([Vector3(0, -0.2, 0), Vector3(-tall * 0.05, tall * 0.5, 0), top], [tall * 0.035, tall * 0.028, tall * 0.024], "green", 7)
	for i in 8:
		var a := TAU * i / 8.0
		k.ball(top + Vector3(cos(a) * r, 0.1 * r, sin(a) * r), Vector3(r * 0.62, r * 0.14, r * 0.34), petal, 8, 4, Vector3(0, -a, 0.25))
	k.ball(top + Vector3(0, r * 0.12, 0), Vector3(r * 0.45, r * 0.26, r * 0.45), "yellow", 9, 5)
	for i in 3:  # leaves
		var a := i * 2.1
		var y := tall * (0.12 + 0.16 * i)
		k.ball(Vector3(cos(a) * r * 1.1, y, sin(a) * r * 1.1), Vector3(r * 1.1, r * 0.08, r * 0.4), "green", 8, 4, Vector3(0, -a, 0.35))
	k.solid_round(Vector3.ZERO, maxf(tall * 0.05, 0.15), tall * 0.9)


# --- Gates, people, signs ----------------------------------------------------------------------------------------

## Two roads that aren't open yet.
func _gates() -> void:
	for g: Array in [[Vector2(350, 122.9), Vector2(340, 126), "Wizard Town: closed"], [Vector2(193.2, 290), Vector2(190, 268), "Tower of Bazel: closed"]]:
		var k := OrcKit.new(self, "Gate")
		k.put(land.local(g[0]), _yaw(g[0], g[1]))
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 5.0, 2.2, 0), Vector3(1.5, 5.2, 1.5), "stone", 0.0, true)
			k.box(Vector3(s * 5.0, 4.95, 0), Vector3(1.9, 0.35, 1.9), "rubble")
			k.ball(Vector3(s * 5.0, 5.75, 0), Vector3.ONE * 0.55, "orb", 10, 6)
			for i in 6:
				k.log_(Vector3(s * (0.4 + i * 0.75), 0.15, 0), Vector3(s * (0.4 + i * 0.75), 3.3 - 0.12 * i, 0), 0.07, "iron", 0.05, 6)
			for y: float in [0.5, 2.5]:
				k.box(Vector3(s * 2.2, y, 0), Vector3(4.2, 0.16, 0.12), "iron")
		k.solid(Vector3(0, 2.0, 0), Vector3(9.0, 4.4, 0.3))
		k.box(Vector3(0, 1.6, 0.16), Vector3(3.6, 0.7, 0.07), "bone")
		k.done({"orb": OrcKit.glow(Color(0.62, 0.35, 1.0), 1.6)})
		var words := ShopKit.letters(self, g[2], Vector3.ZERO, 60, Color(0.2, 0.1, 0.28))
		words.outline_size = 0
		words.transform = k.at * Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0.22))


func _folk() -> void:
	var house := find_child("KeepersHouse", false, false) as Node3D
	var shelf: Vector3 = house.transform * Vector3(-4.0, 0, 4.9)
	_person("well_keeper", "The Keeper", Vector2(shelf.x, shelf.z), Vector2(shelf.x, shelf.z) + Vector2(house.basis.z.x, house.basis.z.z) * 4.0, {"body": 0, "hair": 4, "hair_color": 4, "beard": 2, "beard_color": 4, "face": 2}, Color(0.2, 0.36, 0.5), Color(0.2, 0.2, 0.26), KEEPER)
	var cart := find_child("BottleCart", false, false) as Node3D
	var behind: Vector3 = cart.transform * Vector3(2.3, 0, 1.5)
	_person("well_bottles", "Bottle seller", Vector2(behind.x, behind.z), Vector2(behind.x, behind.z) + Vector2(5, 8), {"body": 1, "hair": 2, "hair_color": 1, "beard": 0, "beard_color": 0, "face": 1}, Color(0.42, 0.22, 0.5), Color(0.24, 0.2, 0.2), SELLER)


func _words() -> void:
	_post(BOARD + Vector2(7, 6), [["Drowned Meadow", MEADOW], ["The Shallows", SHALLOWS], ["Stone Meadow", STONES], ["The Spill", POOL]])
	_post(Vector2(222, 136), [["Wizard Town", Vector2(340, 126)], ["Mountain Drive", Vector2(134, 156)], ["Tower of Bazel", Vector2(190, 268)]])
	_markers([["Mana Well", Vector2(164, 152)], ["Well steps", WELL + Vector2(3, 14)], ["Keeper's house", HOUSE + Vector2(-9, 8)], ["Bottle cart", CART + Vector2(3, 5)], ["Planks in the lake", Vector2(206, 50)], ["Drowned Meadow", MEADOW + Vector2(16, 14)],
		["The Shallows", SHALLOWS + Vector2(-4, 20)], ["Stone Meadow", STONES + Vector2(13, -13)], ["The Spill", POOL + Vector2(-13, 16)], ["Wizard Town gate", Vector2(338, 127)], ["Tower of Bazel gate", Vector2(190.5, 272)]])


func _make(id: String, _i: int) -> NPC:
	match id:
		"small":
			return People.animal("puddle")
		"shallows":
			return People.animal("elemental")
		"spill":
			return People.animal("big_elemental")
	var n := People.animal("boar")
	n.team = "hostile"
	n.aggressive = true
	n.sight = 15.0
	return n


func _plant_trees(trees: Array) -> void:
	WorldLook.plant(self, trees, WorldLook.material("bark", 2.2), [WorldLook.leaf_material(Color(0.6, 1.0, 0.85)), WorldLook.leaf_material(Color(0.5, 0.9, 0.9)), WorldLook.leaf_material(Color(0.75, 1.05, 0.75))])


func _process(delta: float) -> void:
	_time += delta
	for s: Array in _stones:
		var a: float = float(s[1]) + _time * 0.09
		(s[0] as Node3D).position = Vector3(WELL.x + sin(a) * float(s[2]), float(s[3]) + 0.35 * sin(_time * 0.6 + float(s[1]) * 3.0), WELL.y + cos(a) * float(s[2]))
		(s[0] as Node3D).rotation.y = _time * 0.2 + float(s[1])
