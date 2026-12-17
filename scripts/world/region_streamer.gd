class_name RegionStreamer
extends Node
## Loads the road regions near you and frees the far ones, so the world feels like one piece.
## Smalltowne (the running scene) adds this; the regions become children of the town, in world
## space. A region you're standing in is built at once; one you're heading towards is built in
## the background over a few frames. The City at the end of the road works the same way. Parked
## cars where nothing is loaded are frozen so they don't fall, and if you ever end up under the
## land or below the world you're put back on the road.

const LOAD_AHEAD := 450.0  # start building a region when you're this far (along the road) from it
const FREE_BEYOND := 800.0  # free it again past this
const CITY_LOAD := 500.0  # start building the City this far from its edge
const CITY_FREE := 900.0
const CHECK_EVERY := 0.25
const FALL_LIMIT := -40.0

## [id, from s, to s] along RoadPath.
var _specs: Array = []
## id -> RoadRegion (loaded or still building).
var regions: Dictionary = {}
## The City, while it's loaded or being built (null when you're far away).
var city: City
## The Coven's area off the Creepy Path (Phase 27), while you're near it.
var coven: Coven
const COVEN_LOAD := 300.0
const COVEN_FREE := 500.0
## The Deep Black Forest (GDD §30.2), while you're near it.
var deep: DeepForest
const DEEP_LOAD := 260.0
const DEEP_FREE := 420.0
## The Orc Camps (GDD §33.1), while you're near them.
var orcs: OrcCamp
const ORCS_LOAD := 260.0
const ORCS_FREE := 420.0
## The Goblin Forest (GDD §33), right behind Smalltowne's west side.
var goblins: GoblinForest
const GOBLINS_LOAD := 95.0
const GOBLINS_FREE := 220.0
## The Mud Swamps (GDD §33.2), south of the Goblin Forest.
var swamps: MudSwamps
const SWAMPS_LOAD := 110.0
const SWAMPS_FREE := 220.0
## The Hunters Lodge (GDD §36.1), on the right of the Black Forest road.
var lodge: HuntersLodge
const LODGE_LOAD := 240.0
const LODGE_FREE := 400.0
## The Mana Well (GDD §36.2) and the road to it from Mountain Drive.
var well: ManaWell
var mana_road: ManaRoad
const WELL_LOAD := 280.0
const WELL_FREE := 440.0
const MANA_ROAD_LOAD := 360.0
const MANA_ROAD_FREE := 560.0
var _timer := 0.0


func _ready() -> void:
	add_to_group("region_streamer")
	# So the debug menu can get you in while they aren't loaded.
	for w: Array in [["Goblin Forest", GoblinForest.entry(), GoblinForest.ENTRY_YAW], ["Orc Camps", OrcCamp.entry(), OrcCamp.ENTRY_YAW], ["Mud Swamps", MudSwamps.entry(), MudSwamps.ENTRY_YAW],
			["Hunters Lodge", HuntersLodge.entry(), HuntersLodge.entry_yaw()], ["Mana Well road", ManaWell.entry(), ManaWell.entry_yaw()]]:
		var way_in := Marker3D.new()
		way_in.name = (w[0] as String).replace(" ", "")
		way_in.set_meta("label", w[0])
		way_in.position = w[1]
		way_in.rotation.y = w[2]
		way_in.add_to_group("places")
		get_parent().add_child.call_deferred(way_in)
	get_parent().add_child.call_deferred(ManaBeam.new())
	var fe := RoadPath.forest_end()
	var me := RoadPath.mountain_start_end()
	_specs = [
		["black_forest", 0.0, fe],
		["mountain_start", fe, me],
		["mountain_drive", me, RoadPath.length()],
	]


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = CHECK_EVERY
	update_now()


## Checks what should be loaded right now (also called after teleports and loading a save).
func update_now() -> void:
	var player := _player()
	if player == null:
		return
	var at := player.global_position
	var here := RoadPath.local_of(at)
	var in_town := RoadRegion.in_town(at)
	var in_city := City.contains(at)
	for spec: Array in _specs:
		var id: String = spec[0]
		var from: float = spec[1]
		var to: float = spec[2]
		var gap := 0.0 if here.x >= from and here.x <= to else minf(absf(here.x - from), absf(here.x - to))
		var inside := gap == 0.0 and not in_town and not in_city and absf(here.y) < RoadPath.HALF_WIDTH + 5.0
		var region: RoadRegion = regions.get(id)
		if inside and (region == null or not region.ready_to_use):
			if region:
				region.queue_free()
			_load(id, from, to, false)
		elif region == null and gap < LOAD_AHEAD:
			_load(id, from, to, true)
		elif region and gap > FREE_BEYOND:
			regions.erase(id)
			region.queue_free()
	_update_city(at, in_city)
	_update_coven(at)
	_update_deep(at)
	_update_orcs(at)
	_update_goblins(at)
	_update_swamps(at)
	_update_lodge(at)
	_update_well(at)
	HubQuests.show_all()
	_hold_cars()
	if in_city:
		if city and city.ready_to_use and at.y < City.frame().origin.y - 10.0:
			_rescue_in_city(player)
	elif Coven.contains(at, 2.0):
		pass  # its basement is deep underground on purpose
	elif DeepForest.contains(at):
		if deep and deep.ready_to_use and at.y < DeepForest.frame().origin.y - 12.0:
			_rescue(player)
	elif HuntersLodge.get_land().contains(at):
		if lodge and lodge.ready_to_use and at.y < HuntersLodge.get_land().frame.origin.y - 14.0:
			_put(player, HuntersLodge.entry(), HuntersLodge.entry_yaw() + PI)
	elif ManaWell.get_land().contains(at):
		if well and well.ready_to_use and at.y < ManaWell.get_land().frame.origin.y - 9.0:
			_put(player, ManaWell.entry(), ManaWell.entry_yaw() + PI)
	elif ManaRoad.contains(at):
		var l := ManaRoad.local_of(at)
		if mana_road and mana_road.ready_to_use and at.y < ManaRoad.height(l.x, l.y) - 8.0:
			var f := ManaRoad.forward(l.x)
			_put(player, ManaRoad.spot(l.x, 1.5, 1.0), atan2(f.x, f.z))
	elif OrcLand.contains(at):
		if orcs and orcs.ready_to_use and at.y < OrcLand.ORIGIN.y - 14.0:
			_put(player, OrcCamp.entry(), OrcCamp.ENTRY_YAW + PI)
	elif GoblinLand.contains(at) and not in_town:
		if goblins and goblins.ready_to_use and at.y < GoblinLand.ORIGIN.y - 14.0:
			_put(player, GoblinForest.entry(), GoblinForest.ENTRY_YAW + PI)
	elif SwampLand.contains(at):
		if swamps and swamps.ready_to_use and at.y < SwampLand.ORIGIN.y - 14.0:
			_put(player, MudSwamps.entry(), MudSwamps.ENTRY_YAW + PI)
	elif at.y < FALL_LIMIT or (not in_town and absf(here.y) < RoadPath.HALF_WIDTH and ground_ready_at(at) and at.y < RoadRegion.height_at(at) - 8.0):
		_rescue(player)


func _load(id: String, from: float, to: float, background: bool) -> void:
	var region := RoadRegion.make(id, from, to)
	regions[id] = region
	get_parent().add_child(region)
	if background:
		region.build(true)
	else:
		await region.build(false)


func _update_city(at: Vector3, in_city: bool) -> void:
	var gap := City.distance_to(at)
	if in_city and (city == null or not city.ready_to_use):
		if city:
			city.queue_free()
		city = _new_city()
		await city.build(false)
	elif city == null and gap < CITY_LOAD:
		city = _new_city()
		city.build(true)
	elif city and gap > CITY_FREE:
		city.queue_free()
		city = null


func _update_coven(at: Vector3) -> void:
	var gap := Coven.distance_to(at)
	if coven == null and gap < COVEN_LOAD:
		coven = Coven.new()
		coven.name = "Coven"
		get_parent().add_child(coven)
		coven.build()
	elif coven and gap > COVEN_FREE:
		coven.queue_free()
		coven = null


func _update_deep(at: Vector3) -> void:
	var gap := DeepForest.distance_to(at)
	var inside := DeepForest.contains(at, 1.0)
	if inside and (deep == null or not deep.ready_to_use):
		if deep:
			deep.queue_free()
		deep = _new_deep()
		await deep.build(false)
	elif deep == null and gap < DEEP_LOAD:
		deep = _new_deep()
		deep.build(true)
	elif deep and gap > DEEP_FREE:
		deep.queue_free()
		deep = null


func _update_orcs(at: Vector3) -> void:
	var gap := OrcLand.distance_to(at)
	if OrcLand.contains(at, 1.0) and (orcs == null or not orcs.ready_to_use):
		if orcs:
			orcs.queue_free()
		orcs = _new_orcs()
		await orcs.build(false)
	elif orcs == null and gap < ORCS_LOAD:
		orcs = _new_orcs()
		orcs.build(true)
	elif orcs and gap > ORCS_FREE:
		orcs.queue_free()
		orcs = null


func _update_goblins(at: Vector3) -> void:
	var gap := GoblinLand.distance_to(at)
	if GoblinLand.contains(at, 1.0) and (goblins == null or not goblins.ready_to_use):
		if goblins:
			goblins.queue_free()
		goblins = _new_goblins()
		await goblins.build(false)
	elif goblins == null and gap < GOBLINS_LOAD:
		goblins = _new_goblins()
		goblins.build(true)
	elif goblins and gap > GOBLINS_FREE:
		goblins.queue_free()
		goblins = null


func _update_swamps(at: Vector3) -> void:
	var gap := SwampLand.distance_to(at)
	if SwampLand.contains(at, 1.0) and (swamps == null or not swamps.ready_to_use):
		if swamps:
			swamps.queue_free()
		swamps = _new_swamps()
		await swamps.build(false)
	elif swamps == null and gap < SWAMPS_LOAD:
		swamps = _new_swamps()
		swamps.build(true)
	elif swamps and gap > SWAMPS_FREE:
		swamps.queue_free()
		swamps = null


func _update_lodge(at: Vector3) -> void:
	var land := HuntersLodge.get_land()
	var gap := land.distance_to(at)
	if gap < 25.0 and land.contains(at, 1.0) and (lodge == null or not lodge.ready_to_use):
		if lodge:
			lodge.queue_free()
		lodge = _new_lodge()
		await lodge.build(false)
	elif lodge == null and gap < LODGE_LOAD:
		lodge = _new_lodge()
		lodge.build(true)
	elif lodge and gap > LODGE_FREE:
		lodge.queue_free()
		lodge = null


func _update_well(at: Vector3) -> void:
	var land := ManaWell.get_land()
	var road_gap := ManaRoad.distance_to(at)
	if road_gap < ManaRoad.HALF + 2.0 and ManaRoad.contains(at, 1.0) and (mana_road == null or not mana_road.ready_to_use):
		if mana_road:
			mana_road.queue_free()
		mana_road = _new_mana_road()
		await mana_road.build(false)
	elif mana_road == null and road_gap < MANA_ROAD_LOAD:
		mana_road = _new_mana_road()
		mana_road.build(true)
	elif mana_road and road_gap > MANA_ROAD_FREE:
		mana_road.queue_free()
		mana_road = null
	var gap := land.distance_to(at)
	if land.contains(at, 1.0) and (well == null or not well.ready_to_use):
		if well:
			well.queue_free()
		well = _new_well()
		await well.build(false)
	elif well == null and gap < WELL_LOAD:
		well = _new_well()
		well.build(true)
	elif well and gap > WELL_FREE:
		well.queue_free()
		well = null


func _new_mana_road() -> ManaRoad:
	var r := ManaRoad.new()
	r.name = "ManaRoad"
	get_parent().add_child(r)
	return r


func _new_well() -> ManaWell:
	var w := ManaWell.new()
	w.name = "ManaWell"
	get_parent().add_child(w)
	return w


func _new_lodge() -> HuntersLodge:
	var l := HuntersLodge.new()
	l.name = "HuntersLodge"
	get_parent().add_child(l)
	return l


func _new_swamps() -> MudSwamps:
	var m := MudSwamps.new()
	m.name = "MudSwamps"
	get_parent().add_child(m)
	return m


func _new_goblins() -> GoblinForest:
	var g := GoblinForest.new()
	g.name = "GoblinForest"
	get_parent().add_child(g)
	return g


func _new_orcs() -> OrcCamp:
	var o := OrcCamp.new()
	o.name = "OrcCamp"
	get_parent().add_child(o)
	return o


func _new_deep() -> DeepForest:
	var d := DeepForest.new()
	d.name = "DeepForest"
	get_parent().add_child(d)
	return d


func _new_city() -> City:
	var c := City.new()
	c.name = "City"
	get_parent().add_child(c)
	return c


## True when the ground at a world point is built (or the point isn't on the road or in the City).
func ground_ready_at(p: Vector3) -> bool:
	if RoadRegion.in_town(p):
		return true
	if Coven.contains(p, 1.0):
		return coven != null and coven.ready_to_use
	if DeepForest.contains(p, 1.0):
		return deep != null and deep.ready_to_use
	if HuntersLodge.get_land().contains(p):
		return lodge != null and lodge.ready_to_use
	if ManaWell.get_land().contains(p):
		return well != null and well.ready_to_use
	if ManaRoad.contains(p):
		return mana_road != null and mana_road.ready_to_use
	if OrcLand.contains(p, 1.0):
		return orcs != null and orcs.ready_to_use
	if GoblinLand.contains(p, 1.0):
		return goblins != null and goblins.ready_to_use
	if SwampLand.contains(p, 1.0):
		return swamps != null and swamps.ready_to_use
	if City.contains(p, 2.0):
		return city != null and city.ready_to_use
	var l := RoadPath.local_of(p)
	if absf(l.y) > RoadPath.HALF_WIDTH + 5.0:
		return true
	for spec: Array in _specs:
		if l.x >= spec[1] and l.x <= spec[2]:
			var r: RoadRegion = regions.get(spec[0])
			return r != null and r.ready_to_use
	return true


## Parked cars wait, frozen, until the ground under them is there.
func _hold_cars() -> void:
	for c in get_tree().get_nodes_in_group("cars"):
		var car := c as Car
		if car == null or car.driver != null:
			continue
		var hold := not ground_ready_at(car.global_position)
		if car.freeze != hold:
			car.freeze = hold


## Puts you (and your car) back on the road, near where you fell.
func _rescue(player: Node3D) -> void:
	var s := RoadPath.s_at(player.global_position)
	var f := RoadPath.forward(s)
	_put(player, RoadPath.point(s, 2.0) + Vector3(0, 1.0, 0), atan2(f.x, f.z))


## Back to the City's west gate.
func _rescue_in_city(player: Node3D) -> void:
	_put(player, City.to_world(Vector3(City.ENTRY.x + 30.0, 1.0, City.ENTRY.z + 2.5)), City.yaw() + PI * 0.5)


## car_yaw: which way a car faces (its front is +Z).
func _put(player: Node3D, spot: Vector3, car_yaw: float) -> void:
	var car: Car = player.get("car")
	if car:
		car.global_position = spot
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.rotation = Vector3(0, car_yaw, 0)
	else:
		player.global_position = spot
		player.set("velocity", Vector3.ZERO)


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D
