extends RefCounted
## What you walk on: "step_wood", "step_pavement" (stone), "step_ground" (dirt and mud) or "step_grass".
## Floors carry their material; for the land, the places know where their roads and paths run.
## (Used with preload, so it has no class_name.)

const PAVEMENT := "step_pavement"
const GROUND := "step_ground"
const GRASS := "step_grass"
const WOOD := "step_wood"
## Pictures (WorldLook.TEX) that aren't stone.
const PICTURES := {"planks": WOOD, "dead_wood": WOOD, "bark": WOOD, "redwood": WOOD, "dirt": GROUND, "mud": GROUND,
	"forest_path": GROUND, "ash": GROUND, "cracked": GROUND, "grass": GRASS, "moss": GRASS, "hedge": GRASS}
## Out in the wild, things you can stand on are wood (bridges, huts, decks), but for these.
const STONE_THINGS := ["TollBridge", "Stone", "Slab", "RoundTower", "Keep", "Cave", "Trench"]
## Floors and kerbs lie higher than this above a town's grass.
const RAISED := 0.06


## feet: where you stand (world). floor_body: what you stand on.
static func under(feet: Vector3, floor_body: Node) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var streamer := tree.get_first_node_in_group("region_streamer") as RegionStreamer
	if streamer == null:
		return PAVEMENT  # the test rooms
	var made := made_of(floor_body)
	if made != "" and made != GRASS:
		return made
	if RoadRegion.in_town(feet):
		return _town(feet, streamer.get_parent() as Smalltowne)
	if City.contains(feet):
		return _city(City.to_city(feet))
	if Coven.contains(feet):
		return _coven(Coven.frame().affine_inverse() * feet)
	if floor_body and not String(floor_body.name).begins_with("LandCollision"):
		return PAVEMENT if STONE_THINGS.any(func(n: String) -> bool: return String(floor_body.name).contains(n)) else WOOD
	if DeepForest.contains(feet):
		return GROUND if DeepForest.track_distance(DeepForest.to_local_xz(feet)) < 1.8 else GRASS
	for hub: HubLand in [HuntersLodge.get_land(), ManaWell.get_land()]:
		if hub.contains(feet):
			var h := hub.to_map(feet)
			return GROUND if hub.ready and (hub.value(hub.track, h) < 0.0 or hub.value(hub.mud, h) > 0.5) else GRASS
	if OrcLand.contains(feet):
		var o := OrcLand.to_map(feet)
		return GRASS if OrcLand.greenness(o) > 0.5 and OrcLand.track_distance(o) > 0.0 else GROUND
	if GoblinLand.contains(feet):
		return GROUND if GoblinLand.track_distance(GoblinLand.to_map(feet)) < 0.0 else GRASS
	if SwampLand.contains(feet):
		return GROUND if SwampLand.water_depth(SwampLand.to_map(feet)) > -0.25 else GRASS
	var l := RoadPath.local_of(feet)
	if absf(l.y) < RoadPath.HALF_WIDTH:
		return _road(feet, l, streamer)
	if ManaRoad.contains(feet):
		return GROUND if absf(ManaRoad.local_of(feet).y) < ManaRoad.ROAD_HALF else GRASS
	return GRASS


## From the picture on its material ("" if it doesn't have one).
static func made_of(floor_body: Node) -> String:
	if floor_body == null or not floor_body.has_meta("mat"):
		return ""
	var mat := floor_body.get_meta("mat") as BaseMaterial3D
	if mat == null or mat.albedo_texture == null:
		return PAVEMENT
	return PICTURES.get(mat.albedo_texture.resource_path.get_file().get_basename(), PAVEMENT)


static func _town(feet: Vector3, town: Smalltowne) -> String:
	var p := Vector2(feet.x, feet.z)
	if p.length() < Smalltowne.ISLAND_R:
		return GRASS
	if p.length() < Smalltowne.WALK_R:
		return PAVEMENT
	if feet.y > RAISED:
		return PAVEMENT
	var on := GRASS
	for r: Array in town._drawn:
		if _near(p, r[0], r[1]) < float(r[2]) * 0.5:
			if not r[3]:
				return PAVEMENT
			on = GROUND
	return on


static func _city(at: Vector3) -> String:
	var p := Vector2(at.x, at.z)
	var on := PAVEMENT if at.y > RAISED else GRASS
	for r: Array in City.roads():
		var line: Array = r[1]
		for i in line.size() - 1:
			if _near(p, line[i], line[i + 1]) < float(r[2]) * 0.5:
				if r[3] != City.DIRT:
					return PAVEMENT
				on = GROUND
	return on


static func _coven(at: Vector3) -> String:
	var p := Vector2(at.x, at.z)
	if at.y < -5.0:
		return PAVEMENT  # the basement and the cave
	if Rect2(Vector2(0, Coven.COTTAGE_Z) - Coven.COTTAGE * 0.5, Coven.COTTAGE).has_point(p) \
			or Rect2(Vector2(Coven.HOUSE.x, Coven.HOUSE.z) - Coven.HOUSE_SIZE * 0.5, Coven.HOUSE_SIZE).has_point(p):
		return PAVEMENT
	for l: Vector4 in CreepyScenery.path_lines():
		if _near(p, Vector2(l.x, l.y), Vector2(l.z, l.w)) < Coven.PATH_W * 0.5:
			return PAVEMENT
	for s: Array in Coven._back_paths():
		if _near(p, s[0], s[1]) < Coven.PATH_W * 0.5:
			return GROUND
	return GRASS


static func _road(feet: Vector3, l: Vector2, streamer: RegionStreamer) -> String:
	if absf(l.y) < RoadPath.ROAD_HALF:
		return PAVEMENT
	if l.x > RoadPath.mountain_start_end():
		return GROUND  # bare rock
	for region: Variant in streamer.regions.values():
		if is_instance_valid(region) and l.x >= region.s_from and l.x <= region.s_to:
			for path: Array in region._paths:
				if _near(Vector2(feet.x, feet.z), path[0], path[1]) < 1.5:
					return GROUND
	return GRASS


static func _near(p: Vector2, a: Vector2, b: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
