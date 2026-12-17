class_name HuntersLodge
extends HubZone
## The Hunters Lodge (GDD §36.1), against the right-hand side of the Black Forest road: the log cabin with
## its yard in the middle and the hunting grounds round it. RegionStreamer loads it when you're near.

## Where its road leaves the Black Forest road (metres along it), and where that is on the map.
const ROAD_S := 900.0
const ROAD_Y := 222.0
const ENTRY := Vector2(14.0, 217.0)

const ROAD := [Vector2(-12, 222), Vector2(8, 220), Vector2(34, 210), Vector2(70, 196), Vector2(112, 182), Vector2(150, 174), Vector2(190, 170), Vector2(232, 160), Vector2(280, 144), Vector2(330, 130), Vector2(392, 124), Vector2(425, 120)]
const STREAM := [Vector2(134, -42), Vector2(128, -10), Vector2(120, 30), Vector2(100, 66), Vector2(72, 96), Vector2(56, 134), Vector2(54, 172), Vector2(60, 206), Vector2(50, 250), Vector2(58, 312), Vector2(60, 342)]
const LODGE := Vector2(190, 128)
const SHED := Vector2(224, 136)
const KENNEL := Vector2(155, 136)
const BOARD := Vector2(170, 153)
const FIRE := Vector2(191, 156)
const RANGE := Vector2(208, 180)
const PARKING := Vector2(162, 186)
const OAKS := Vector2(124, 250)
const WALLOW := Vector2(278, 238)
const BROKEN := Vector2(318, 56)
const WOLVES := Vector2(72, 54)
const DEER := Vector2(338, 176)
const BRIDGE := Vector2(59, 200.3)
const SEATS := [Vector2(146, 236), Vector2(256, 226), Vector2(290, 76), Vector2(98, 70)]

## The trophy wall: [animal, how many you must have beaten, its name].
const TROPHIES := [["deer", 3, "Deer"], ["wolf", 5, "Wolf"], ["boar", 10, "Boar"], ["giant_boar", 1, "Giant Boar"], ["tusker", 5, "Tusker"], ["crocodile", 1, "Crocodile"], ["snake", 5, "Swamp Snake"]]

## DRAFT lines: rewrite freely.
const HUNTERS := [
	[FIRE + Vector2(2.6, 0.6), {"body": 0, "hair": 1, "hair_color": 2, "beard": 2, "beard_color": 2, "face": 1}, Color(0.36, 0.24, 0.13), ["Take a quest from the board. We take the credit.", "Boars, wolves, deer. The wolves are the ones that don't run."]],
	[FIRE + Vector2(-2.2, 1.9), {"body": 1, "hair": 3, "hair_color": 1, "beard": 0, "beard_color": 0, "face": 2}, Color(0.26, 0.34, 0.2), ["Climb a high seat. Boars can't climb. I checked.", "Wolves just wait at the bottom. Bring a book."]],
	[FIRE + Vector2(-0.8, -2.8), {"body": 0, "hair": 4, "hair_color": 4, "beard": 1, "beard_color": 4, "face": 3}, Color(0.42, 0.16, 0.12), ["The big ones in the Broken Wood did that to the trees. With their faces."]],
]

static var _land_: HubLand
var _trophies: Array = []
var _look_timer := 0.0


static func get_land() -> HubLand:
	if _land_ == null:
		var east := RoadPath.right(ROAD_S)
		var south := -RoadPath.forward(ROAD_S)
		var l := HubLand.new(Transform3D(Basis(east, Vector3.UP, south), RoadPath.point(ROAD_S, RoadPath.HALF_WIDTH) - south * ROAD_Y))
		l.seed_ = 3636
		l.tracks = [[ROAD, 3.0]]
		l.streams = [[STREAM, 0.95]]
		l.clears = [[LODGE, 24.0], [SHED, 13.0], [KENNEL, 13.0], [Vector2(172, 156), 17.0], [FIRE, 17.0], [Vector2(212, 154), 16.0], [RANGE, 10.0], [Vector2(222, 186), 15.0], [PARKING, 13.0],
			[OAKS, 19.0], [WALLOW, 20.0], [BROKEN, 23.0], [WOLVES, 15.0], [DEER, 24.0], [Vector2(352, 190), 14.0], [BRIDGE, 8.0], [Vector2(372, 126), 8.0]]
		for s: Vector2 in SEATS:
			l.clears.append([s, 6.0])
		l.muds = [[FIRE, 13.0, 0.8], [BOARD + Vector2(0, 4), 9.0, 0.7], [Vector2(190, 144), 12.0, 0.75], [SHED + Vector2(-4, 5), 10.0, 0.7], [KENNEL, 10.0, 0.8], [PARKING, 14.0, 0.85], [RANGE, 7.0, 0.7],
			[OAKS, 11.0, 0.55], [WALLOW, 19.0, 1.0], [BROKEN, 16.0, 0.6], [WOLVES, 9.0, 0.5]]
		l.meadows = [[DEER, 26.0], [Vector2(352, 190), 16.0], [Vector2(212, 154), 14.0], [Vector2(222, 186), 14.0], [Vector2(172, 150), 16.0], [OAKS, 17.0]]
		l.blocked = func(p: Vector2, room: float) -> bool: return BoarTracks.is_on(BoarTracks.LODGE_WAY, p, room) or Rect2(174, 119, 34, 23).has_point(p) or p.distance_to(SHED) < 5.5 or p.distance_to(KENNEL + Vector2(-1.4, -4)) < 4.5
		_land_ = l
	return _land_


## How deep in the forest a point is, 0 to 1 (for the haze and the fireflies).
static func depth(world: Vector3) -> float:
	var l := get_land()
	var p := l.to_map(world)
	if not HubLand.BOUNDS.grow_side(SIDE_LEFT, 20.0).has_point(p):
		return 0.0
	var inside := minf(380.0 - p.x, minf(p.y, 300.0 - p.y))
	var open := maxf(1.0 - smoothstep(24.0, 52.0, p.distance_to(Vector2(190, 150))), 1.0 - smoothstep(16.0, 34.0, p.distance_to(DEER)))
	return smoothstep(0.0, 25.0, inside) * (1.0 - 0.5 * open)


static func entry() -> Vector3:
	return get_land().frame * Vector3(ENTRY.x, 1.2, ENTRY.y)


## Which way you look when you come in.
static func entry_yaw() -> float:
	return get_land().frame.basis.get_euler().y - PI * 0.5


func _init() -> void:
	hub = "lodge"
	land = get_land()
	groups = [["oaks", OAKS, 12.0, 6, false], ["wallow", WALLOW, 13.0, 6, false], ["broken", BROKEN, 14.0, 4, false], ["wolves", WOLVES, 9.0, 5, false], ["deer", DEER, 18.0, 4, false]]


func _all_places() -> Array:
	return [_bridge, _cabin, _inside, _trophy_wall, _yard, _shed, _kennel, _shooting, _seats, _oaks, _the_wallow, _broken_wood, _wolf_rocks, _gate, _hunters, _words]


static func _yaw(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


# --- The cabin --------------------------------------------------------------------------------------------

const FLOOR := 0.5
const WALL := 4.4  # where the roof starts over the walls
const RIDGE := 9.8
const SLOPE := 0.6
const HALF := Vector2(14.5, 7.5)


static func _shingles() -> Material:
	return WorldLook.material("shingles", 2.4, Color(0.62, 0.5, 0.42), true)


func _cabin() -> void:
	var k := OrcKit.new(self, "Cabin")
	k.put(land.local(LODGE))
	k.box(Vector3(0, FLOOR * 0.5 - 0.3, 0), Vector3(HALF.x * 2.0 + 0.9, FLOOR + 0.6, HALF.y * 2.0 + 0.9), "stone", 0.0, true)
	k.box(Vector3(0, FLOOR - 0.02, 0), Vector3(HALF.x * 2.0, 0.08, HALF.y * 2.0), "planks")
	k.box(Vector3(0, FLOOR * 0.5 - 0.3, 9.6), Vector3(HALF.x * 2.0 + 0.9, FLOOR + 0.54, 3.4), "dark", 0.0, true)  # the porch
	for i in 2:  # its steps
		k.box(Vector3(0, 0.09 + i * 0.17, 12.1 - i * 0.4), Vector3(5.0, 0.2 + i * 0.3, 0.8), "dark", 0.0, true)
	# The walls: logs on top of each other, sticking out at the corners.
	for i in 8:
		var y := FLOOR + 0.25 + i * 0.5
		var out := 0.55 if i % 2 else 0.3
		k.log_(Vector3(-HALF.x - out, y, -HALF.y), Vector3(HALF.x + out, y, -HALF.y), 0.28, "wood", -1.0, 8)
		if y < 3.2:
			for s: float in [-1.0, 1.0]:
				k.log_(Vector3(s * 1.35, y, HALF.y), Vector3(s * (HALF.x + out), y, HALF.y), 0.28, "wood", -1.0, 8)
		else:
			k.log_(Vector3(-HALF.x - out, y, HALF.y), Vector3(HALF.x + out, y, HALF.y), 0.28, "wood", -1.0, 8)
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * HALF.x, y + 0.02, -HALF.y - 0.85 + out), Vector3(s * HALF.x, y + 0.02, HALF.y + 0.85 - out), 0.28, "wood", -1.0, 8)
	var y := WALL + 0.15
	while y < RIDGE - 0.4:  # up to the ridge at both ends
		var half := minf((RIDGE - y) / SLOPE - 0.25, HALF.y)
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * HALF.x, y, -half), Vector3(s * HALF.x, y, half), 0.28, "wood", -1.0, 8)
		y += 0.5
	var tall := WALL - FLOOR
	k.solid(Vector3(0, FLOOR + tall * 0.5, -HALF.y), Vector3(HALF.x * 2.0, tall, 0.5))
	for s: float in [-1.0, 1.0]:
		k.solid(Vector3(s * HALF.x, 4.5, 0), Vector3(0.5, 9.0, HALF.y * 2.0))
		k.solid(Vector3(s * (HALF.x + 1.35) * 0.5, FLOOR + tall * 0.5, HALF.y), Vector3(HALF.x - 1.35, tall, 0.5))
		k.log_(Vector3(s * 1.35, FLOOR, HALF.y), Vector3(s * 1.35, 3.6, HALF.y), 0.2, "dark")
	k.solid(Vector3(0, 3.9, HALF.y), Vector3(2.8, 1.2, 0.5))
	k.log_(Vector3(-1.7, 3.45, HALF.y + 0.1), Vector3(1.7, 3.45, HALF.y + 0.1), 0.22, "dark")
	# The roof, all the way over the porch.
	for side: Array in [[1.0, 11.9], [-1.0, 9.3]]:
		var s: float = side[0]
		var far: float = side[1]
		var long := far / cos(atan(SLOPE))
		var mid := Vector3(0, RIDGE - far * SLOPE * 0.5 + 0.2, s * far * 0.5)
		k.box(mid, Vector3(HALF.x * 2.0 + 2.6, 0.2, long), "roof", Vector3(s * atan(SLOPE), 0, 0), true)
		for x: float in [-1.0, 1.0]:  # the boards along its sides
			k.box(mid + Vector3(x * (HALF.x + 1.35), 0, 0), Vector3(0.16, 0.5, long + 0.1), "dark", Vector3(s * atan(SLOPE), 0, 0))
	k.log_(Vector3(-HALF.x - 1.5, RIDGE + 0.2, 0), Vector3(HALF.x + 1.5, RIDGE + 0.2, 0), 0.26, "dark")
	for x: float in [-9.0, -3.0, 3.0, 9.0]:  # beams inside
		k.log_(Vector3(x, WALL, -HALF.y), Vector3(x, WALL, HALF.y), 0.2, "dark")
		k.log_(Vector3(x, WALL, 0), Vector3(x, RIDGE, 0), 0.17, "dark")
	# Porch posts and railing.
	for x: float in [-14.4, -8.4, -2.6, 2.6, 8.4, 14.4]:
		k.log_(Vector3(x, 0, 10.9), Vector3(x, 3.35, 10.9), 0.2, "wood", 0.17, 7, true)
	for s: float in [-1.0, 1.0]:
		for h: float in [0.95, 1.4]:
			k.log_(Vector3(s * 2.6, h, 10.9), Vector3(s * 14.4, h, 10.9), 0.07, "wood", -1.0, 5)
		k.solid(Vector3(s * 8.5, 1.0, 10.9), Vector3(11.8, 1.1, 0.15))
	# A gable over the steps, with the giant antlers.
	k.log_(Vector3(-2.9, 3.35, 11.5), Vector3(2.9, 3.35, 11.5), 0.2, "dark")
	k.skull(Vector3(0, 4.1, 11.75), 1.5)
	for s: float in [-1.0, 1.0]:
		k.bent([Vector3(s * 0.35, 4.45, 11.7), Vector3(s * 1.3, 4.9, 11.7), Vector3(s * 2.5, 5.7, 11.8), Vector3(s * 3.0, 7.0, 11.9), Vector3(s * 2.8, 8.2, 12.0)], [0.2, 0.17, 0.14, 0.1, 0.0], "bone", 7)
		for t: Array in [[Vector3(1.3, 4.9, 11.7), Vector3(1.2, 6.1, 11.9)], [Vector3(2.0, 5.35, 11.75), Vector3(2.0, 6.9, 11.95)], [Vector3(2.5, 5.7, 11.8), Vector3(3.7, 6.3, 11.9)], [Vector3(2.95, 6.8, 11.9), Vector3(4.0, 7.7, 12.0)]]:
			k.log_((t[0] as Vector3) * Vector3(s, 1, 1), (t[1] as Vector3) * Vector3(s, 1, 1), 0.12, "bone", 0.0, 6)
	# Windows, warm from inside.
	for w: Vector3 in [Vector3(-10.5, 2.2, HALF.y), Vector3(-5.5, 2.2, HALF.y), Vector3(5.5, 2.2, HALF.y), Vector3(10.5, 2.2, HALF.y), Vector3(-HALF.x, 2.2, 3.6), Vector3(-HALF.x, 2.2, -3.6)]:
		var side_on := absf(w.x) == HALF.x
		var size := Vector3(0.74, 1.15, 1.5) if side_on else Vector3(1.5, 1.15, 0.74)
		k.box(w, size, "warm")
		for s: float in [-0.5, 0.5]:
			k.box(w + Vector3(0, s * 1.2, 0), size * Vector3(1, 0, 1) + Vector3(0.14, 0.14, 0.14), "dark")
			k.box(w + (Vector3(0, 0, s * 1.55) if side_on else Vector3(s * 1.55, 0, 0)), Vector3(0.82, 1.3, 0.13) if side_on else Vector3(0.13, 1.3, 0.82), "dark")
		k.box(w, Vector3(0.8, 1.15, 0.09) if side_on else Vector3(0.09, 1.15, 0.8), "dark")
	# The chimney.
	k.box(Vector3(HALF.x + 1.1, 5.4, 0), Vector3(1.9, 11.6, 3.0), "stone", 0.0, true)
	k.box(Vector3(HALF.x + 1.1, 11.3, 0), Vector3(2.3, 0.4, 3.4), "stone")
	look.smoke(k.at * Vector3(HALF.x + 1.1, 11.6, 0), 0.55)
	k.done({"planks": WorldLook.material("planks", 2.2, Color(0.75, 0.6, 0.48), true), "roof": _shingles(), "warm": OrcKit.glow(Color(1.0, 0.66, 0.3), 0.9)})
	for x: float in [-7.0, 7.0]:
		look.lamp(k.at * Vector3(x, 3.0, 9.6), Color(1.0, 0.72, 0.4), 1.3, 8.0)


func _inside() -> void:
	var at := land.local(LODGE, FLOOR)
	var k := OrcKit.new(self, "LodgeInside")
	k.put(at)
	k.see = 70.0
	# The fireplace at the east end.
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(13.5, 1.1, s * 1.75), Vector3(1.6, 2.2, 1.1), "stone", 0.0, true)
	k.box(Vector3(13.5, 2.6, 0), Vector3(1.7, 0.9, 4.8), "stone", 0.0, true)
	k.box(Vector3(13.8, 5.3, 0), Vector3(1.0, 4.6, 3.0), "stone")
	k.box(Vector3(14.15, 1.1, 0), Vector3(0.2, 2.2, 2.5), "burnt")
	k.box(Vector3(12.9, 0.06, 0), Vector3(2.6, 0.14, 4.6), "rubble")
	k.box(Vector3(12.6, 3.1, 0), Vector3(0.5, 0.14, 5.2), "dark")
	look.fire(at + Vector3(13.4, 0.12, 0), 0.75)
	# The long table and its benches.
	k.box(Vector3(1.5, 0.86, 1.2), Vector3(10.0, 0.14, 1.5), "wood")
	k.solid(Vector3(1.5, 0.46, 1.2), Vector3(10.0, 0.92, 1.4))
	for x: float in [-2.8, 1.5, 5.8]:
		k.box(Vector3(x, 0.4, 1.2), Vector3(0.25, 0.8, 1.1), "dark")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(1.5, 0.46, 1.2 + s * 1.35), Vector3(9.4, 0.1, 0.42), "wood")
		k.solid(Vector3(1.5, 0.25, 1.2 + s * 1.35), Vector3(9.4, 0.5, 0.42))
		for x: float in [-2.6, 1.5, 5.6]:
			k.box(Vector3(x, 0.22, 1.2 + s * 1.35), Vector3(0.14, 0.44, 0.36), "dark")
	for i in 7:
		var x := -2.6 + i * 1.35
		k.log_(Vector3(x, 0.93, 1.6 - (i % 2) * 0.85), Vector3(x, 1.14, 1.6 - (i % 2) * 0.85), 0.075, "wood", -1.0, 8)
		k.log_(Vector3(x + 0.4, 0.93, 0.95 + (i % 3) * 0.3), Vector3(x + 0.4, 0.95, 0.95 + (i % 3) * 0.3), 0.16, "bone", -1.0, 10)
	k.ball(Vector3(1.5, 1.08, 1.2), Vector3(0.34, 0.17, 0.2), "rust", 9, 6)  # the roast
	k.sheet(Vector3(8.4, 0.02, -1.6), Vector3(11.4, 0.02, -1.6), Vector3(11.4, 0.02, 1.8), Vector3(8.4, 0.02, 1.8), "hide")
	# Barrels, a gun rack by the door.
	for p: Vector2 in [Vector2(-5.2, 6.5), Vector2(-6.2, 6.4), Vector2(11.5, 6.4)]:
		k.log_(Vector3(p.x, 0, p.y), Vector3(p.x, 0.95, p.y), 0.4, "wood", 0.4, 10, true)
		for h: float in [0.2, 0.75]:
			k.log_(Vector3(p.x, h, p.y), Vector3(p.x, h + 0.07, p.y), 0.43, "iron", -1.0, 10)
	k.box(Vector3(4.2, 1.5, 7.0), Vector3(2.8, 1.5, 0.12), "dark")
	for i in 4:
		var y := 1.0 + i * 0.32
		k.log_(Vector3(3.2, y, 6.88), Vector3(5.2, y + 0.05, 6.88), 0.035, "iron", -1.0, 6)
		k.box(Vector3(3.1, y - 0.05, 6.88), Vector3(0.65, 0.14, 0.06), "wood")
	# A low wall before the beds.
	k.box(Vector3(-8.6, 0.8, -2.8), Vector3(0.16, 1.6, 8.4), "wood", 0.0, true)
	k.done()
	for i in 3:
		var bed := _bed(at + Vector3(-12.8, 0.02, -5.2 + i * 2.9), null, PI * 0.5)
		bed.set("price", 0)
	# Lanterns on the beams; the ones at the back light the trophies.
	for p: Vector3 in [Vector3(-9, 3.3, 3.0), Vector3(-3, 3.3, -3.6), Vector3(3, 3.3, 3.0), Vector3(3, 3.3, -3.6), Vector3(9, 3.3, -3.6), Vector3(-9, 3.3, -3.6)]:
		k = OrcKit.new(self, "Lantern")
		k.see = 70.0
		k.put(at + p)
		k.log_(Vector3(0, 0.2, 0), Vector3(0, 0.6, 0), 0.02, "iron", -1.0, 4)
		k.box(Vector3.ZERO, Vector3(0.2, 0.28, 0.2), "lit")
		for h: float in [-0.17, 0.17]:
			k.box(Vector3(0, h, 0), Vector3(0.3, 0.06, 0.3), "iron")
		k.done({"lit": OrcKit.glow(Color(1.0, 0.72, 0.35), 2.2)})
		look.lamp(at + p - Vector3(0, 0.35, 0), Color(1.0, 0.8, 0.55), 3.2, 8.5)


## The trophy wall: empty plaques, until you've beaten enough of something.
func _trophy_wall() -> void:
	var at := land.local(LODGE, FLOOR)
	for i in TROPHIES.size():
		var t: Array = TROPHIES[i]
		var big: bool = t[0] == "giant_boar"
		var spot := at + Vector3(-7.2 + i * 2.5 + (0.6 if i > 3 else (-0.6 if i < 3 else 0.0)) + 2.0, 2.45 if not big else 2.75, -HALF.y + 0.34)
		var k := OrcKit.new(self, "Plaque")
		k.see = 60.0
		k.put(spot)
		var r := 1.25 if big else 0.72
		k.ball(Vector3(0, 0, 0), Vector3(r * 0.85, r, 0.09), "dark", 12, 6)
		k.ball(Vector3(0, 0, 0.04), Vector3(r * 0.72, r * 0.86, 0.09), "wood", 12, 6)
		k.done()
		var head := Node3D.new()
		head.name = "Trophy" + (t[0] as String).capitalize().replace(" ", "")
		head.position = spot + Vector3(0, 0, 0.1)
		add_child(head)
		_head(head, t[0])
		var words := ShopKit.letters(head, t[2], Vector3(0, -0.98 if not big else -1.52, 0.02), 34, Color(0.95, 0.88, 0.7))
		words.visibility_range_end = 18.0
		_trophies.append([head, t[0], t[1]])
	_show_trophies()


func _show_trophies() -> void:
	for t: Array in _trophies:
		(t[0] as Node3D).visible = HubQuests.beaten_count(t[1]) >= int(t[2])


## An animal's head looking into the room (+z).
func _head(to: Node3D, kind: String) -> void:
	var k := OrcKit.new(to, "Head")
	k.see = 60.0
	var fur := {"deer": Color(1.5, 1.0, 0.62), "wolf": Color(0.85, 0.85, 0.95), "boar": Color(0.85, 0.62, 0.45), "tusker": Color(0.5, 0.4, 0.34), "crocodile": Color(0.95, 1.0, 0.6), "snake": Color(1.5, 1.35, 0.5), "giant_boar": Color(0.88, 0.87, 0.84)}
	match kind:
		"deer":
			k.log_(Vector3(0, -0.4, 0), Vector3(0, 0.12, 0.35), 0.24, "fur", 0.15, 8)
			k.ball(Vector3(0, 0.2, 0.45), Vector3(0.15, 0.16, 0.24), "fur", 9, 6)
			k.box(Vector3(0, 0.12, 0.7), Vector3(0.13, 0.12, 0.2), "fur")
			k.ball(Vector3(0, 0.15, 0.81), Vector3(0.05, 0.04, 0.03), "black", 6, 4)
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.24, 0.3, 0.36), Vector3(0.12, 0.05, 0.05), "fur", 6, 4)
				k.bent([Vector3(s * 0.07, 0.34, 0.36), Vector3(s * 0.3, 0.62, 0.3), Vector3(s * 0.36, 1.0, 0.4)], [0.035, 0.028, 0.0], "bone", 6)
				k.log_(Vector3(s * 0.24, 0.55, 0.31), Vector3(s * 0.5, 0.82, 0.42), 0.025, "bone", 0.0, 5)
				k.ball(Vector3(s * 0.12, 0.25, 0.56), Vector3.ONE * 0.03, "black", 5, 4)
		"crocodile", "snake":
			var r := 1.0 if kind == "crocodile" else 0.6
			k.ball(Vector3(0, 0, 0.15), Vector3(0.3, 0.22, 0.34) * r, "fur", 9, 6)
			k.box(Vector3(0, 0.04, 0.7) * r, Vector3(0.34, 0.12, 0.95) * r, "fur", Vector3(-0.1, 0, 0))
			k.box(Vector3(0, -0.14, 0.62) * r, Vector3(0.3, 0.08, 0.85) * r, "fur", Vector3(0.12, 0, 0))
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.17, 0.2, 0.28) * r, Vector3.ONE * 0.07 * r, "yellow", 6, 4)
				for i in 4:
					k.log_(Vector3(s * 0.15, 0.0, 0.45 + i * 0.18) * r, Vector3(s * 0.15, -0.1, 0.45 + i * 0.18) * r, 0.03 * r, "bone", 0.0, 4)
		_:
			var wolf := kind == "wolf"
			var r := 1.25 if kind == "tusker" else 2.3 if kind == "giant_boar" else 1.0
			k.ball(Vector3(0, 0, 0.18) * r, Vector3(0.28, 0.3, 0.32) * r, "fur", 9, 6)
			k.log_(Vector3(0, -0.06, 0.35) * r, Vector3(0, -0.1, 0.72) * r, 0.15 * r, "fur", (0.08 if wolf else 0.11) * r, 8)
			k.ball(Vector3(0, -0.09, 0.73) * r, Vector3(0.06 if wolf else 0.1, 0.05 if wolf else 0.08, 0.03) * r, "black" if wolf else "pink", 8, 4)
			for s: float in [-1.0, 1.0]:
				k.log_(Vector3(s * 0.16, 0.2, 0.16) * r, Vector3(s * 0.22, 0.46, 0.14) * r, 0.08 * r, "fur", 0.0, 5)
				k.ball(Vector3(s * 0.13, 0.08, 0.43) * r, Vector3.ONE * 0.035 * r, "yellow" if wolf else "mana" if kind == "giant_boar" else "black", 5, 4)
				if not wolf:
					var long := 2.0 if kind in ["tusker", "giant_boar"] else 1.0
					k.bent([Vector3(s * 0.1, -0.16, 0.62) * r, Vector3(s * 0.2, -0.1, 0.72) * r, Vector3(s * (0.2 + 0.04 * long), -0.1 + 0.14 * long, 0.76) * r], [0.035 * r, 0.03 * r, 0.0], "bone", 6)
	k.done({"mana": OrcKit.glow(ManaWell.CYAN, 1.6), "fur": WorldLook.material("moss" if kind in ["crocodile", "snake"] else "plaster" if kind == "giant_boar" else "mud", 0.8, fur[kind], true)})


# --- The yard ---------------------------------------------------------------------------------------------

func _bridge() -> void:
	var k := OrcKit.new(self, "LodgeBridge")
	k.put(Vector3(BRIDGE.x, 0, BRIDGE.y), atan2(36.0, -14.0))
	k.box(Vector3(0, -0.12, 0), Vector3(7.4, 0.3, 13.0), "dark", 0.0, true)
	for i in 21:
		k.box(Vector3(0.05 * (i % 3 - 1), 0.04, -6.2 + i * 0.62), Vector3(7.6, 0.06, 0.54), "wood", 0.01 * (i % 3 - 1))
	for s: float in [-1.0, 1.0]:
		for z: float in [-6.0, -2.0, 2.0, 6.0]:
			k.log_(Vector3(s * 3.7, -1.2, z), Vector3(s * 3.7, 1.15, z), 0.14, "wood", 0.12)
		for h: float in [0.6, 1.05]:
			k.log_(Vector3(s * 3.7, h, -6.2), Vector3(s * 3.7, h, 6.2), 0.08, "wood", -1.0, 6)
		k.solid(Vector3(s * 3.7, 0.6, 0), Vector3(0.25, 1.2, 12.6))
	k.done()


func _yard() -> void:
	_board(BOARD, BOARD + Vector2(0.15, 1))
	look.fire(land.local(FIRE), 1.15)
	var k := OrcKit.new(self, "Yard")
	for i in 5:
		var a := TAU * i / 5.0 + 0.5
		k.put(land.local(FIRE + Vector2(cos(a), sin(a)) * 3.9), -a)
		k.log_(Vector3(0, 0.28, -1.1), Vector3(0, 0.28, 1.1), 0.3, "wood", -1.0, 8, true)
	# A pile of firewood and a chopping block by the cabin.
	k.put(land.local(Vector2(171.5, 127)))
	for row in 4:
		for i in 6 - row:
			k.log_(Vector3(-0.75, 0.2 + row * 0.33, -1.0 + i * 0.4 + row * 0.2), Vector3(0.75, 0.2 + row * 0.33, -1.0 + i * 0.4 + row * 0.2), 0.19, "wood", -1.0, 7)
	k.solid(Vector3(0, 0.7, 0), Vector3(1.5, 1.4, 2.5))
	k.put(land.local(Vector2(171, 133)))
	k.log_(Vector3.ZERO, Vector3(0, 0.55, 0), 0.36, "wood", 0.34, 9, true)
	k.log_(Vector3(0.05, 0.6, 0), Vector3(0.6, 1.15, 0.15), 0.03, "dark", -1.0, 5)
	k.box(Vector3(0.0, 0.62, 0), Vector3(0.26, 0.2, 0.06), "iron", Vector3(0, 0.25, 0.75))
	# Parking: a rail with lanterns.
	k.put(land.local(PARKING + Vector2(-1, 7)))
	for x: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		k.log_(Vector3(x, -0.3, 0), Vector3(x, 0.95, 0), 0.12, "wood", 0.1, 7, true)
	k.log_(Vector3(-8.3, 0.72, 0), Vector3(8.3, 0.72, 0), 0.09, "wood", -1.0, 6)
	k.solid(Vector3(0, 0.5, 0), Vector3(16.4, 1.0, 0.2))
	k.done()
	for p: Vector2 in [Vector2(153, 180), Vector2(181, 163), Vector2(212, 160)]:
		var lamp := StreetLamp.new()
		lamp.style = StreetLamp.Style.LANTERN
		lamp.position = land.local(p)
		add_child(lamp)


func _shed() -> void:
	var yaw := _yaw(SHED, Vector2(206, 160))
	var node := Node3D.new()
	node.name = "PeltShed"
	node.position = land.local(SHED)
	node.rotation.y = yaw
	add_child(node)
	var k := OrcKit.new(node, "Shed")
	k.box(Vector3(0, 0.02, 0), Vector3(9.0, 0.24, 6.0), "dark", 0.0, true)
	for x: float in [-4.3, 0.0, 4.3]:
		k.log_(Vector3(x, 0, 2.8), Vector3(x, 3.5, 2.8), 0.16, "wood", 0.14, 7, x != 0.0)
		k.log_(Vector3(x, 0, -2.8), Vector3(x, 2.7, -2.8), 0.16, "wood", 0.14)
	for i in 6:
		k.log_(Vector3(-4.5, 0.4 + i * 0.44, -2.8), Vector3(4.5, 0.4 + i * 0.44, -2.8), 0.23, "wood", -1.0, 7)
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * 4.3, 0.42 + i * 0.44, -3.0), Vector3(s * 4.3, 0.42 + i * 0.44, 1.0), 0.23, "wood", -1.0, 7)
	k.solid(Vector3(0, 1.5, -2.8), Vector3(9.0, 3.0, 0.4))
	for s: float in [-1.0, 1.0]:
		k.solid(Vector3(s * 4.3, 1.5, -1.0), Vector3(0.4, 3.0, 4.0))
	k.box(Vector3(0, 3.35, 0.1), Vector3(10.2, 0.18, 7.4), "roof", Vector3(-0.14, 0, 0))
	# Pelts: on the wall, hanging from the roof, and drying on frames outside.
	for i in 4:
		var x := -3.2 + i * 2.1
		k.sheet(Vector3(x - 0.7, 2.6, -2.52), Vector3(x + 0.7, 2.55, -2.52), Vector3(x + 0.55, 0.95, -2.5), Vector3(x - 0.6, 1.0, -2.5), ["fur", "hide", "grey", "fur"][i])
	for f: Array in [[Vector3(-6.6, 0, 1.6), 0.5, "fur"], [Vector3(-6.9, 0, 4.4), 0.9, "grey"], [Vector3(6.6, 0, 2.0), -0.6, "hide"]]:
		k.put(f[0], f[1])
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * 0.95, -0.2, 0), Vector3(s * 0.95, 2.1, 0), 0.06, "wood")
		for h: float in [0.35, 1.95]:
			k.log_(Vector3(-1.1, h, 0), Vector3(1.1, h, 0), 0.05, "wood")
		k.sheet(Vector3(-0.75, 1.8, 0), Vector3(0.75, 1.8, 0), Vector3(0.6, 0.5, 0), Vector3(-0.65, 0.5, 0), f[2])
		k.solid(Vector3(0, 1.0, 0), Vector3(2.2, 2.0, 0.15))
	k.done({"roof": _shingles(), "fur": WorldLook.material("mud", 0.6, Color(0.95, 0.66, 0.46), true), "grey": WorldLook.material("mud", 0.6, Color(0.95, 0.95, 1.05), true)})
	_counter("res://data/shops/hunters_shed.tres", Vector3(0, 0.14, 1.5), Color(0.42, 0.28, 0.17), node)
	look.lamp(node.transform * Vector3(0, 2.6, 0.6), Color(1.0, 0.78, 0.5), 3.0, 8.0)


func _kennel() -> void:
	var k := OrcKit.new(self, "Kennel")
	for i in 3:
		k.put(land.local(KENNEL + Vector2(-5.0 + i * 3.6, -4.0)), 0.12 * (i - 1))
		k.box(Vector3(0, 0.65, 0), Vector3(1.7, 1.3, 1.8), "wood", 0.0, true)
		k.box(Vector3(0, 0.5, 0.91), Vector3(0.75, 0.9, 0.04), "black")
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 0.5, 1.55, 0.05), Vector3(1.35, 0.1, 2.2), "roof", Vector3(0, 0, -s * 0.62))
		k.box(Vector3(0, 1.24, 0.95), Vector3(0.8, 0.22, 0.05), "dark")
	for i in 3:  # bowls and a bone
		k.put(land.local(KENNEL + Vector2(-3.4 + i * 3.4, -1.6)))
		k.log_(Vector3.ZERO, Vector3(0, 0.12, 0), 0.22, "iron", 0.26, 9)
	k.put(land.local(KENNEL + Vector2(1.0, 1.2)), 0.6)
	k.log_(Vector3(-0.22, 0.06, 0), Vector3(0.22, 0.06, 0), 0.045, "bone", -1.0, 6)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.05, 0.05]:
			k.ball(Vector3(s * 0.24, 0.06, z), Vector3.ONE * 0.06, "bone", 6, 4)
	# The fence, open towards the yard.
	var corners := [Vector2(-8.0, 5.0), Vector2(-8.0, -6.5), Vector2(6.5, -6.5), Vector2(6.5, -1.0)]
	for i in 3:
		var a: Vector2 = KENNEL + corners[i]
		var b: Vector2 = KENNEL + corners[i + 1]
		k.put(land.local((a + b) * 0.5), atan2(b.x - a.x, b.y - a.y))
		var h := a.distance_to(b) * 0.5
		for n in 5:
			k.log_(Vector3(0, -0.3, -h + n * h * 0.5), Vector3(0, 1.15, -h + n * h * 0.5), 0.08, "wood", -1.0, 6)
		for y: float in [0.45, 0.95]:
			k.log_(Vector3(0, y, -h), Vector3(0, y, h), 0.06, "wood", -1.0, 5)
		k.solid(Vector3(0, 0.6, 0), Vector3(0.15, 1.2, h * 2.0))
	k.done({"roof": _shingles()})
	for d: Array in [[Vector2(-4.2, 0.6), 2.6, Color(1.3, 0.85, 0.5), Color(0.5, 0.36, 0.28)], [Vector2(-0.5, 2.4), 3.4, Color(1.9, 1.75, 1.6), Color(0.7, 0.42, 0.26)], [Vector2(3.0, 0.4), 4.0, Color(0.42, 0.36, 0.33), Color(1.2, 0.8, 0.45)]]:
		var dog := Dog.make(d[2], d[3])
		add_child(dog)
		dog.position = land.local(KENNEL + d[0])
		dog.rotation.y = d[1]


## The shooting range: a rail to stand at, three targets and straw behind them.
func _shooting() -> void:
	var k := OrcKit.new(self, "Range")
	var mid := Vector2(228, 188)
	k.put(land.local(RANGE), _yaw(RANGE, mid))
	k.box(Vector3(0, 0.98, 0), Vector3(4.6, 0.1, 0.5), "wood")
	for x: float in [-2.1, 0.0, 2.1]:
		k.log_(Vector3(x, -0.3, 0), Vector3(x, 0.95, 0), 0.09, "dark")
	k.solid(Vector3(0, 0.5, 0), Vector3(4.6, 1.05, 0.5))
	k.put(land.local(mid + (mid - RANGE).normalized() * 6.0), _yaw(RANGE, mid))
	for row in 3:
		for i in 6 - row:
			k.box(Vector3(-4.6 + i * 1.75 + row * 0.85, 0.42 + row * 0.8, 0), Vector3(1.68, 0.8, 0.95), "straw", 0.03 * ((i + row) % 3 - 1))
	k.solid(Vector3(0, 1.2, 0), Vector3(10.6, 2.4, 1.0))
	k.done()
	for p: Vector2 in [Vector2(228, 182.5), Vector2(230, 188), Vector2(226, 192.5)]:
		var t := RangeTarget.new()
		t.name = "RangeTarget"
		add_child(t)
		t.position = land.local(p, 0.5)
		var d := (RANGE - p).normalized()
		t.rotation.y = atan2(d.y, -d.x)


func _seats() -> void:
	for p: Vector2 in SEATS:
		var node := Node3D.new()
		node.name = "HighSeat"
		node.position = land.local(p)
		node.rotation.y = _yaw(p, Vector2(190, 150))
		add_child(node, true)
		var k := OrcKit.new(node, "Seat")
		const UP := 4.6
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				k.log_(Vector3(x * 1.75, -0.8, z * 1.75), Vector3(x * 1.35, UP + 2.1, z * 1.35), 0.15, "wood", 0.12, 7, true)
			k.log_(Vector3(x * 1.7, 0.6, -1.6), Vector3(x * 1.45, 3.6, 1.45), 0.07, "dark", -1.0, 5)
		k.log_(Vector3(-1.7, 0.6, -1.65), Vector3(1.45, 3.6, -1.45), 0.07, "dark", -1.0, 5)
		k.box(Vector3(0, UP - 0.08, 0), Vector3(3.1, 0.16, 3.1), "wood", 0.0, true)
		for w: Array in [[Vector3(0, 0, -1.42), Vector3(2.9, 0, 0)], [Vector3(-1.42, 0, 0), Vector3(0, 0, 2.9)], [Vector3(1.42, 0, 0), Vector3(0, 0, 2.9)]]:
			for h: float in [0.35, 0.65, 0.95]:
				k.box((w[0] as Vector3) + Vector3(0, UP + h, 0), (w[1] as Vector3) + Vector3(0.08, 0.2, 0.08), "wood")
			k.solid((w[0] as Vector3) + Vector3(0, UP + 0.5, 0), (w[1] as Vector3) + Vector3(0.1, 1.0, 0.1))
		k.box(Vector3(0, UP + 2.25, 0), Vector3(3.6, 0.12, 3.7), "roof", Vector3(0.12, 0, 0))
		k.box(Vector3(0, UP + 0.42, -1.0), Vector3(2.2, 0.08, 0.4), "dark")
		k.done({"roof": _shingles()})
		var ladder := Ladder.new()
		ladder.name = "Ladder"
		ladder.bottom = Vector3(0, 0.15, 2.6)
		ladder.top = Vector3(0, UP + 0.05, 0.5)
		node.add_child(ladder)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.9, UP + 1.0, 0.14)
		col.shape = shape
		col.position = Vector3(0, (UP + 1.0) * 0.5, 1.66)
		ladder.add_child(col)
		var l := OrcKit.new(ladder, "LadderWood")
		for x: float in [-0.4, 0.4]:
			l.log_(Vector3(x, -0.4, 1.7), Vector3(x, UP + 1.0, 1.62), 0.055, "wood", -1.0, 6)
		for i in 13:
			l.log_(Vector3(-0.42, 0.3 + i * 0.38, 1.67), Vector3(0.42, 0.3 + i * 0.38, 1.67), 0.04, "dark", -1.0, 5)
		l.done()


# --- The hunting grounds ------------------------------------------------------------------------------------

func _oaks() -> void:
	var big: Array = []
	for p: Vector2 in [Vector2(-8, -6), Vector2(7, -9), Vector2(10, 7), Vector2(-5, 10)]:
		big.append(_at(OAKS + p, 1.75, 0.3))
	forest.plant(big)
	var k := OrcKit.new(self, "Acorns")
	k.see = 45.0
	for i in 90:
		var p := OAKS + Vector2.from_angle(_rng.randf() * TAU) * 13.0 * sqrt(_rng.randf())
		k.put(land.local(p, 0.03), _rng.randf() * TAU)
		k.ball(Vector3.ZERO, Vector3(0.05, 0.05, 0.075), "yellow", 6, 4)
		k.ball(Vector3(0, 0.005, -0.045), Vector3(0.06, 0.06, 0.04), "dark", 6, 4)
	k.done()
	forest.shaft(land.local(OAKS), 1.8)


func _the_wallow() -> void:
	var mud := OrcLook.water_material(Color(0.3, 0.19, 0.1), 1.0)
	for w: Array in [[Vector2(-3, 2), 6.5], [Vector2(8, -4), 4.2], [Vector2(5, 9), 3.4]]:
		look.water(land.local(WALLOW + w[0], 0.12), w[1], mud)
	for i in 9:
		var a := TAU * i / 9.0
		forest.boulder(land.local(WALLOW + Vector2.from_angle(a) * 18.0, 0.1), Vector3(1.3, 1.0, 1.5) * _rng.randf_range(0.7, 1.4), a, i)
	forest.fallen(land.local(WALLOW + Vector2(-15, -8), 0.5), land.local(WALLOW + Vector2(-6, -15), 0.6), 0.6)
	_root_end(WALLOW + Vector2(-15, -8), WALLOW + Vector2(-6, -15), 0.6)


## The torn-off underside of a fallen tree.
func _root_end(a: Vector2, b: Vector2, r: float) -> void:
	var k := OrcKit.new(self, "RootEnd")
	k.see = 120.0
	k.put(land.local(a, r * 0.8), _yaw(a, b))
	k.ball(Vector3(0, 0, 0.1), Vector3(r * 1.4, r * 1.4, r * 0.5), "mud", 10, 6)
	k.done()


## The tuskers knocked these over.
func _broken_wood() -> void:
	for f: Array in [[Vector2(-16, -8), Vector2(-3, -13), 0.8], [Vector2(6, -16), Vector2(17, -7), 0.95], [Vector2(-18, 6), Vector2(-8, 15), 0.7], [Vector2(2, 14), Vector2(16, 10), 0.85], [Vector2(-5, 1), Vector2(6, -3), 0.75]]:
		forest.fallen(land.local(BROKEN + f[0], float(f[2]) * 0.8), land.local(BROKEN + f[1], float(f[2]) * 0.7), f[2])
		_root_end(BROKEN + f[0], BROKEN + f[1], f[2])
	for p: Vector2 in [Vector2(-12, -2), Vector2(10, 3), Vector2(-2, 8), Vector2(1, -18), Vector2(19, 2)]:
		forest.stump(land.local(BROKEN + p), _rng.randf_range(0.7, 1.1), _rng.randf() * TAU)
	var k := OrcKit.new(self, "Splinters")
	k.see = 120.0
	for i in 7:  # trees snapped halfway
		var p := BROKEN + Vector2.from_angle(i * 0.95 + 0.3) * (18.0 + 3.0 * (i % 2))
		k.put(land.local(p), i)
		var tall := 1.8 + (i % 3) * 0.9
		k.log_(Vector3(0, -0.5, 0), Vector3(0.1, tall, 0), 0.42, "bark", 0.36, 9, true)
		for n in 6:
			var d := Vector3(cos(n * TAU / 6.0), 0, sin(n * TAU / 6.0)) * 0.24
			k.log_(Vector3(0.1, tall - 0.1, 0) + d, Vector3(0.1, tall + 0.4 + 0.25 * (n % 3), 0) + d * 1.2, 0.11, "wood", 0.0, 5)
	k.done({"bark": WorldLook.material("redwood", 1.7, Color(1.1, 1.0, 0.85), true)})


func _wolf_rocks() -> void:
	for b: Array in [[Vector2(-6, -6), Vector3(7, 8, 6)], [Vector2(2, -9), Vector3(6, 10, 6)], [Vector2(8, -5), Vector3(6, 6.5, 5)], [Vector2(-10, 1), Vector3(5, 4.5, 4.5)], [Vector2(11, 3), Vector3(3.5, 3, 4)], [Vector2(-7, 8), Vector3(2.5, 2, 2.2)], [Vector2(6, 10), Vector3(2, 1.6, 2.4)]]:
		var size: Vector3 = b[1]
		forest.boulder(land.local(WOLVES + b[0], size.y * 0.22), size, (b[0] as Vector2).x, int(size.x))
	var k := OrcKit.new(self, "Den")
	k.put(land.local(WOLVES + Vector2(0.5, -4.6)))
	k.ball(Vector3(0, 0.3, -0.7), Vector3(1.6, 1.7, 1.2), "black", 10, 6)
	for s: float in [-1.0, 1.0]:
		k.stone(Vector3(s * 1.9, 0.7, 0.0), Vector3(1.5, 2.6, 1.6), s)
	k.stone(Vector3(0, 2.2, -0.1), Vector3(4.4, 1.3, 1.9), 0.4)
	for i in 8:  # what's left of dinner
		k.put(land.local(WOLVES + Vector2.from_angle(i * 1.7) * (2.5 + i * 0.5)), i)
		k.log_(Vector3(-0.3, 0.05, 0), Vector3(0.3, 0.07, 0.1), 0.04, "bone", -1.0, 5)
	k.put(land.local(WOLVES + Vector2(3, 1)), 0.4)
	k.skull(Vector3(0, 0.25, 0), 0.7, Vector3(0.2, 0, 0.2), true)
	k.done()


## The road to the Gnomes: shut for now.
func _gate() -> void:
	var k := OrcKit.new(self, "GnomeGate")
	k.put(land.local(Vector2(372, 125.4)), PI * 0.5)
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * 4.2, -0.4, 0), Vector3(s * 4.2, 2.6, 0), 0.22, "wood", 0.18, 7, true)
	for i in 3:
		k.log_(Vector3(-4.4, 0.5 + i * 0.55, 0.05), Vector3(4.4, 0.6 + i * 0.5, 0.05), 0.12, "wood", -1.0, 6)
	k.solid(Vector3(0, 1.2, 0), Vector3(8.4, 2.4, 0.4))
	k.box(Vector3(0, 2.15, -0.25), Vector3(3.0, 0.7, 0.08), "bone")
	k.done()
	var words := ShopKit.letters(self, "Gnomes: closed", Vector3.ZERO, 64, Color(0.16, 0.08, 0.05))
	words.outline_size = 0
	words.transform = k.at * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.15, -0.31))


# --- People, signs and animals ------------------------------------------------------------------------------

func _hunters() -> void:
	for i in HUNTERS.size():
		var h: Array = HUNTERS[i]
		_person("hunter_%d" % (i + 1), "Hunter", h[0], FIRE, h[1], h[2], Color(0.24, 0.19, 0.14), h[3])
	var behind := SHED + (SHED - Vector2(206, 160)).normalized() * 0.4
	var seller := _person("hunter_shed", "Hunter", behind, Vector2(206, 160), {"body": 1, "hair": 2, "hair_color": 3, "beard": 0, "beard_color": 0, "face": 1}, Color(0.45, 0.33, 0.2), Color(0.2, 0.17, 0.14),
		["I buy pelts and tusks. I don't ask whose.", "Finish some quests and I'll show you the good coats."])
	seller.position.y += 0.15
	seller.place_at(seller.global_position, seller.global_rotation.y)


func _words() -> void:
	_post(BOARD + Vector2(5.5, 4.5), [["Acorn Oaks", OAKS], ["The Wallow", WALLOW], ["Wolf Rocks", WOLVES], ["Broken Wood", BROKEN]])
	_post(Vector2(24, 209), [["Hunters Lodge", Vector2(70, 196)]])
	_markers([["Hunters Lodge yard", Vector2(180, 163)], ["Lodge cabin", Vector2(190, 143)], ["Pelt shed", Vector2(214, 147)], ["Kennel", KENNEL + Vector2(1, 5)], ["Shooting range", RANGE + Vector2(-2.5, -1.5)],
		["Acorn Oaks", OAKS + Vector2(0, -15)], ["The Wallow", WALLOW + Vector2(-17, 0)], ["Broken Wood", BROKEN + Vector2(-9, 18)], ["Wolf Rocks", WOLVES + Vector2(6, 14)], ["Deer meadow", DEER + Vector2(-18, 0)], ["Way to the Gnomes", Vector2(362, 127)]])


func _make(id: String, _i: int) -> NPC:
	match id:
		"wolves":
			return People.animal("wolf")
		"deer":
			return People.animal("deer")
		"broken":
			return People.animal("tusker")
	var n := People.animal("boar")
	if id == "wallow":  # these come for you
		n.team = "hostile"
		n.aggressive = true
		n.sight = 15.0
	return n


func _process(delta: float) -> void:
	_look_timer -= delta
	if _look_timer <= 0.0:
		_look_timer = 1.0
		_show_trophies()
