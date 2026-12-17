extends Node
## Automated test for the Orc Camps (GDD §33.1): they load when you come near, every road and trail can
## be walked (over all three crossings), you can get out of the ditch and the trenches, and the orcs,
## goblins, catapults, chief and Party Orcs behave.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/orc_test.tscn

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _streamer: RegionStreamer


func _ready() -> void:
	Wildlife.enabled = false
	Traffic.enabled = false
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	await _frames(5)
	await _loading()
	await _paths()
	await _holes()
	await _borders()
	await _people()
	_player.global_position = RoadPath.point(20.0, 0.0) + Vector3.UP
	_streamer.update_now()
	await _frames(10)
	_check("back in town, the camps are gone again", _streamer.orcs == null)
	_check("...and the sky is normal again", DayNight.ash < 0.01)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _loading() -> void:
	_check("in town they aren't loaded", _streamer.orcs == null)
	# As if you came from the Goblin Forest.
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = OrcLand.ORIGIN + Vector3(460 + 180, 20, 0)
	_streamer.update_now()
	for i in 2500:
		if _streamer.orcs and _streamer.orcs.ready_to_use:
			break
		await get_tree().process_frame
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_check("nearby they load in the background", _streamer.orcs != null and _streamer.orcs.ready_to_use)
	_check("three catapults stand on the hill", _streamer.orcs.catapults.size() == 3)
	var names: Array = []
	for m: Node in get_tree().get_nodes_in_group("places"):
		names.append(m.get_meta("label", ""))
	for n: String in ["Orc Camps", "No man's land", "Catapult hill", "Orc drawbridge", "Orc Fort", "The Big Orc", "Burnt village", "Black altar", "War beasts", "Prison cages", "Mud wrestling", "Skull Hill", "Party Orcs"]:
		_check("there's a place marker: " + n, n in names)
	var own := get_tree().get_nodes_in_group("places").filter(func(m: Node) -> bool: return _streamer.orcs.is_ancestor_of(m))
	for m: Node3D in own:
		var p := OrcLand.to_map(m.global_position)
		_player.global_position = m.global_position + Vector3(0, 0.4, 0)
		_player.velocity = Vector3.ZERO
		await _frames(50)
		var now := OrcLand.to_map(_player.global_position)
		_check("you can stand at %s" % m.get_meta("label", ""), now.distance_to(p) < 1.0 and _player.is_on_floor())
	_player.global_position = OrcLand.level(Vector2(200, 100), -40.0)
	await _frames(90)
	_check("you're rescued from under the land (%.1f m)" % _player.global_position.y, _player.global_position.y > OrcLand.ORIGIN.y - 12.0)
	_check("the sky is ash grey", DayNight.ash > 0.9)


func _paths() -> void:
	var names := ["main road", "north loop", "south loop", "altar trail", "breach trail", "prison trail", "drain trail"]
	for i in OrcLand.TRACKS.size():
		var stops: Array = []
		for p: Vector2 in OrcLand.TRACKS[i][0]:
			if p.x < 441.0:
				stops.append(OrcLand.spot(p, 0.0))
		_check("the %s can be walked" % names[i], await _walk(stops))
		stops.reverse()
		_check("...and back", await _walk(stops))


func _holes() -> void:
	for p: Array in [[Vector2(262, 105), Vector2(306, 100)], [Vector2(240, 285), Vector2(275, 292)]]:
		var a := OrcLand.spot(p[0])
		var b := OrcLand.spot(p[1])
		_check("you can wade through the ditch at %s" % p[0], await _walk([a, b]))
		_check("...and back", await _walk([b, a]))
	for t: Array in OrcLand.TRENCHES:
		var stops: Array = []
		for p: Vector2 in OrcLand.zigzag(t):
			stops.append(OrcLand.spot(p))
		_check("a trench can be walked", await _walk(stops))
	for c: Array in OrcLand.craters:
		if OrcLand.trench_distance(c[0]) < 8.0:
			continue
		var out := false
		for way in 4:  # (there may be a rock in one direction)
			var d: Vector2 = (Vector2(230, 190) - c[0]).normalized().rotated(way * PI * 0.5)
			out = out or await _walk([OrcLand.spot(c[0]), OrcLand.spot(c[0] + d * (c[1] + 3.0))], 400, false)
		if not out:
			_check("you can climb out of crater %s" % c[0], false)


func _borders() -> void:
	var open: Array = []
	var b := OrcLand.BOUNDS
	var space := _town.get_world_3d().direct_space_state
	for i in 420:
		var d := i * 4.0
		var p: Vector2
		var out: Vector2
		if d < b.size.x:
			p = Vector2(d, 0); out = Vector2(0, -1)
		elif d < b.size.x * 2.0:
			p = Vector2(d - b.size.x, b.size.y); out = Vector2(0, 1)
		elif d < b.size.x * 2.0 + b.size.y:
			p = Vector2(0, d - b.size.x * 2.0); out = Vector2(-1, 0)
		else:
			p = Vector2(b.size.x, d - b.size.x * 2.0 - b.size.y); out = Vector2(1, 0)
		if p.distance_to(Vector2(460, 38)) < 7.0:
			continue  # the road to the Goblin Forest
		var up := maxf(OrcLand.height(p), 0.0) + 3.0
		var q := PhysicsRayQueryParameters3D.create(OrcLand.level(p - out * 6.0, up), OrcLand.level(p + out * 6.0, up))
		q.hit_from_inside = true
		if space.intersect_ray(q).is_empty():
			open.append(p)
	_check("the border is shut all round %s" % str(open.slice(0, 5)), open.is_empty())


func _people() -> void:
	var camp := _streamer.orcs
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	# The Party Orcs are always there.
	_put(OrcLand.PARTY + Vector2(10, 5), 0.5)
	await _frames(150)
	var party: Array = camp.people.get("party", [])
	_check("6 Party Orcs (%d)" % party.size(), party.size() == 6)
	_check("...who are friendly and have something to say", party.all(func(n: NPC) -> bool: return n.team == "town" and n.state != NPC.State.FIGHT and not n.one_liners.is_empty()))
	_check("nobody else is here with wildlife off", camp.people.size() == 1)
	var free := camp.find_children("*", "", true, false).filter(func(n: Node) -> bool: return "price" in n and n.get("price") == 0)
	_check("there's one free bed (%d)" % free.size(), free.size() == 1)
	# The orcs and the goblins fight each other; from up here they don't see you.
	Wildlife.enabled = true
	_put(OrcLand.BATTLE, 60.0)
	await _frames(120)
	_check("orcs and goblins in no man's land", (camp.people.get("front_orcs", []) as Array).size() == 6 and (camp.people.get("front_goblins", []) as Array).size() == 5)
	var fought := false
	for i in 60:
		await _frames(30)
		for id: String in ["front_orcs", "front_goblins"]:
			for n: Variant in camp.people.get(id, []):
				if is_instance_valid(n) and (n as NPC).health < (n as NPC).max_health:
					fought = true
		if fought:
			break
	_check("...who fight each other", fought)
	for g: Array in OrcCamp.GROUPS:
		if String(g[0]).begins_with("front") or g[0] == "party":
			continue
		var many := 0
		for k: String in g[3]:
			many += int(g[3][k])
		_put(g[1], 60.0)
		await _frames(170)
		var list: Array = camp.people.get(g[0], [])
		_check("%s: %d (%d)" % [g[0], many, list.size()], list.size() == many)
		_check("...on the ground", list.all(func(n: Variant) -> bool: return is_instance_valid(n) and absf((n as NPC).global_position.y - OrcLand.spot(OrcLand.to_map((n as NPC).global_position)).y) < 2.4))
	# The chief comes for you.
	_put(OrcLand.SKULLS, 60.0)
	await _frames(120)
	var chief: NPC = (camp.people.chief as Array)[0]
	_check("the War Chief is tough", chief.max_health >= 480.0 and chief.display_name == "War Chief")
	_put(OrcLand.SKULLS + Vector2(6, -6), 0.3)
	await _frames(120)
	_check("...and comes for you up close", chief.state == NPC.State.FIGHT)
	# Catapults: while somebody is left on the hill.
	_put(OrcLand.CATAPULTS, 60.0)
	await _frames(150)
	_check("the hill isn't beaten yet", not camp.beaten("catapults"))
	_put(Vector2(308, 144), 0.3)
	var threw := false
	for i in 120:
		await _frames(10)
		for c: Node in camp.get_children():
			threw = threw or c is OrcCatapult.Rock
		if threw:
			break
	_check("the catapults throw at you on the road", threw)
	for n: NPC in camp.people.get("catapults", []):
		n.health = 0.0
		n.queue_free()
	await _frames(70)
	_check("...until the hill is beaten", camp.beaten("catapults"))
	Wildlife.enabled = false
	await _frames(90)
	_check("the fighters go when wildlife is off", camp.people.keys().all(func(k: String) -> bool: return k == "party"))
	_player.process_mode = Node.PROCESS_MODE_INHERIT


func _put(p: Vector2, up: float) -> void:
	_player.global_position = OrcLand.spot(p, up)
	_streamer.update_now()


## Walks between points (world). False if you get stuck.
func _walk(stops: Array, most: int = 1800, tell: bool = true) -> bool:
	_player.global_position = (stops[0] as Vector3) + Vector3(0, 0.9, 0)
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(20)
	for i in range(1, stops.size()):
		var to: Vector3 = stops[i]
		var there := false
		Input.action_press("move_forward")
		for f in most:
			var d := to - _player.global_position
			if Vector2(d.x, d.z).length() < 1.2:
				there = true
				break
			_player.rotation.y = atan2(-d.x, -d.z)
			await get_tree().physics_frame
		Input.action_release("move_forward")
		if not there:
			if tell:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = SphereShape3D.new()
				q.shape.radius = 1.0
				q.exclude = [_player.get_rid()]
				for up: float in [0.6, 1.6]:
					q.transform.origin = _player.global_position + Vector3(0, up, 0)
					for hit: Dictionary in _town.get_world_3d().direct_space_state.intersect_shape(q, 6):
						print("    by ", hit.collider.name, " ", hit.collider.get_parent().name)
				print("  stuck at ", OrcLand.to_map(_player.global_position).snapped(Vector2.ONE * 0.1), " on the way to ", OrcLand.to_map(to).snapped(Vector2.ONE * 0.1))
			return false
	return true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
