extends Node
## Automated test for the Mud Swamps (GDD §33.2): you can walk in from the Goblin Forest, reach every
## landmark and the hut without sinking, mud slows you down, deep water puts you back, and the animals
## do what they should.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/swamp_test.tscn

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _streamer: RegionStreamer
var _swamps: MudSwamps


func _ready() -> void:
	Wildlife.enabled = false
	Traffic.enabled = false
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.day = 1
	Clock.set_stage(Clock.Stage.MIDDAY)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	await _frames(5)
	await _loading()
	await _ways()
	await _rules()
	await _crossings()
	await _things()
	await _animals()
	await _gate()
	_player.global_position = RoadPath.point(330.0, 0.0) + Vector3.UP
	_streamer.update_now()
	await _frames(10)
	_check("far away, the swamps are gone again", _streamer.swamps == null)
	_check("...and so is their mist", DayNight.swamp == 0.0)
	_check("...and nothing slows you down", _player.get("wading") == 0)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _loading() -> void:
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = GoblinLand.spot(Vector2(252, 255), 1.0)
	_streamer.update_now()
	for i in 2500:
		if _streamer.swamps and _streamer.swamps.ready_to_use:
			break
		await get_tree().process_frame
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_swamps = _streamer.swamps
	_check("near the gate the swamps load in the background", _swamps != null and _swamps.ready_to_use)
	var names: Array = []
	for m: Node3D in get_tree().get_nodes_in_group("places"):
		names.append(m.get_meta("label", ""))
		if not _swamps.is_ancestor_of(m):
			continue
		_player.global_position = m.global_position + Vector3(0, 0.4, 0)
		_player.velocity = Vector3.ZERO
		await _frames(50)
		_check("you can stand at %s" % m.get_meta("label", ""), SwampLand.to_map(_player.global_position).distance_to(SwampLand.to_map(m.global_position)) < 1.0 and _player.is_on_floor())
	for n: String in ["Mud Swamps", "Leaning Tree", "The Ribs", "Split Rock", "Purple Hollow", "Witch's hut", "Frog choir", "Boar wallow", "Beaver dam", "Old Turtle", "Leech mire", "Magpies' nest", "Snakes"]:
		_check("there's a place marker: " + n, n in names)
	_check("the mist is there", DayNight.swamp > 0.8)
	_player.global_position = SwampLand.level(Vector2(206, 122), -40.0)
	await _frames(60)
	_check("you're rescued from under the land", _player.global_position.y > SwampLand.ORIGIN.y - 4.0)


## Finds a way over the land (like you would: round the deep water) and really walks it.
func _ways() -> void:
	for w: Array in [["the Leaning Tree", Vector2(183, 132)], ["the Ribs", Vector2(80, 164)], ["the Split Rock", Vector2(384, 172)], ["the frog choir", Vector2(68, 74)], ["the boar wallow", Vector2(380, 58)], ["the Purple Hollow", Vector2(234, 303)],
			["the witch's hut", Vector2(235, 368)], ["the leech mire", Vector2(116, 356)], ["the magpies' nest", Vector2(384, 377)]]:
		var line := _find(Vector2(230, 6), w[1])
		_check("there's a way to %s (%d m)" % [w[0], line.size() * 2], not line.is_empty())
		if not line.is_empty():
			_check("...and you can walk it", await _walk(line))


func _rules() -> void:
	var p := SwampLand.spot(Vector2(206, 138))
	_player.global_position = p + Vector3.UP * 0.5
	await _frames(40)
	_check("firm ground doesn't slow you down", _player.get("wading") == 0)
	var mud := Vector2.ZERO
	for i in 4000:
		var q := Vector2(40 + (i % 80) * 4.5, 60 + floorf(i / 80.0) * 6.5)
		if SwampLand.water_depth(q) > 0.05 and SwampLand.water_depth(q) < 0.4 and SwampLand.is_free(q, 2.0) and SwampLand._at(SwampLand.deep, q) > 6.0:
			mud = q
			break
	_player.global_position = SwampLand.spot(mud, 0.5)
	await _frames(40)
	_check("mud does", _player.get("wading") == 1)
	_player.global_position = p + Vector3.UP * 0.5
	await _frames(40)
	_check("...until you're out of it", _player.get("wading") == 0)
	var stood := _player.global_position
	for spot: Vector2 in [Vector2(150, 98), Vector2(338, 238), Vector2(84, 240)]:
		PlayerStats.health = 60.0
		_player.global_position = SwampLand.level(spot, -0.5)
		await _frames(110)
		_check("you sink at %s" % spot, _player.global_position.distance_to(stood) < 2.0)
		_check("...it costs 10 Health (%.1f)" % PlayerStats.health, PlayerStats.health < 52.0 and PlayerStats.health > 48.0)
	PlayerStats.health = 5.0
	_player.global_position = SwampLand.level(Vector2(150, 98), -0.5)
	await _frames(110)
	_check("...but it doesn't kill you", PlayerStats.health >= 1.0 and not _player.get("is_dead"))
	PlayerStats.health = PlayerStats.max_health
	await _frames(60)


func _crossings() -> void:
	for f: Array in SwampLand.FORDS:
		_check("the heron at %s is right: you can stand there" % Vector2(f[0], f[1]), SwampLand.water_depth(Vector2(f[0], f[1])) < 0.6)
	var d := SwampLand.DAM_WAY
	_check("you can cross the beavers' dam", await _walk([SwampLand.spot(SwampLand.DAM - d * 8.0), SwampLand.spot(SwampLand.DAM), SwampLand.spot(SwampLand.DAM + d * 9.0)]))
	_check("the Old Turtle lies in the stream", SwampLand.to_map(_swamps.turtle.global_position).distance_to(SwampLand.TURTLE) < 1.0)
	_check("...and you can walk over its back", await _walk([SwampLand.spot(Vector2(243, 260)), _swamps.turtle.global_position, SwampLand.spot(Vector2(249, 230))]))
	Clock.day = 3
	await _frames(10)
	_check("every third day it lies somewhere else", SwampLand.to_map(_swamps.turtle.global_position).distance_to(SwampLand.TURTLE) < 1.0)
	_player.global_position = SwampLand.spot(Vector2(60, 70), 0.5)
	await _frames(10)
	_check("...but it only moves when you're away", SwampLand.to_map(_swamps.turtle.global_position).distance_to(SwampLand.TURTLE_AWAY) < 1.0)
	Clock.day = 1
	await _frames(10)
	var a := SwampLand.spot(Vector2(187, 130))
	var b := SwampLand.spot(Vector2(228, 110), 15.0)
	_check("you can walk up the Leaning Tree", await _walk([a, a.lerp(b, 0.5), b]))
	_check("...high up (%.1f m)" % (_player.global_position.y - a.y), _player.global_position.y - a.y > 11.0)
	await _frames(60)
	_check("...and stand there", _player.is_on_floor() and _player.global_position.y - a.y > 11.0)
	_check("you can walk through the Split Rock", await _walk([SwampLand.spot(Vector2(384, 172)), SwampLand.spot(Vector2(384, 130))]))


func _things() -> void:
	var nest := _swamps.find_child("MagpieNest", true, false) as MagpieNest
	_player.global_position = nest.global_position + Vector3(2.4, 0.2, 1.2)
	await _frames(40)
	_check("you can reach the magpies' nest", _player.global_position.distance_to(nest.global_position) < 4.0)
	var had := PlayerStats.money
	nest.interact(_player)
	nest.interact(_player)
	_check("it has 120 silver in it, once", PlayerStats.money == had + 120 and not nest.can_interact(_player))
	var door := _swamps.find_child("HutDoor", true, false) as HutDoor
	_check("the hut has a door you can walk up to", await _walk([SwampLand.spot(Vector2(234, 364)), door.global_position + (SwampLand.spot(Vector2(234, 364)) - door.global_position).normalized() * 1.4]))
	door.interact(_player)
	_check("...and nobody's home", (_player.get_node("HUD").get("_notice") as Label).text == "Nobody's home.")


func _animals() -> void:
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_check("no animals with wildlife off", _swamps.crowd.people.is_empty())
	_check("8 herons", _swamps.get_node("CalmAnimals").get_children().filter(func(n: Node) -> bool: return n is SwampBird and n.kind == "heron").size() == 8)
	_check("14 frogs", _swamps.frogs.size() == 14)
	Wildlife.enabled = true
	for g: Array in MudSwamps.GROUPS:
		_player.global_position = SwampLand.spot(g[1], 60.0)
		await _frames(200)
		var list: Array = _swamps.crowd.people.get(g[0], [])
		_check("%s: %d (%d)" % [g[0], g[3], list.size()], list.size() == g[3])
		var off: Array = list.filter(func(n: Variant) -> bool: return not is_instance_valid(n) or absf((n as NPC).global_position.y - SwampLand.afloat(SwampLand.to_map((n as NPC).global_position)).y) > 1.2)
		_check("...on the ground or afloat", off.is_empty())
	# Crocodiles: they come when you're in the water, and not when you're on land.
	var croc := _swamps.crowd.people.crocs[0] as NPC if not (_swamps.crowd.people.get("crocs", []) as Array).is_empty() else null
	if croc == null:
		_player.global_position = SwampLand.level(SwampLand.CROCS, 60.0)
		await _frames(200)
		croc = _swamps.crowd.people.crocs[0]
	croc.global_position = SwampLand.afloat(Vector2(337, 198), 0.1)
	_player.global_position = SwampLand.spot(Vector2(336, 184), 0.1)
	await _frames(60)
	_check("a crocodile comes for you at the water", croc.state == NPC.State.FIGHT)
	_player.global_position = SwampLand.spot(Vector2(292, 190), 0.1)
	croc.global_position = SwampLand.afloat(Vector2(305, 222), 0.1)
	await _frames(90)
	_check("...and leaves you alone on land", croc.state != NPC.State.FIGHT)
	_player.global_position = SwampLand.spot(Vector2(336, 182), 0.1)
	await _frames(400)
	_check("...and never leaves its water", SwampLand.water_depth(SwampLand.to_map(croc.global_position)) > 0.1)
	# Frogs: quiet near the snakes, singing far from danger.
	_player.global_position = SwampLand.spot(SwampLand.SNAKES, 50.0)
	await _frames(200)
	_check("the frogs by the snakes are silent", (_swamps.frogs[8] as SwampCritter).silent)
	_check("...and the choir isn't", not (_swamps.frogs[0] as SwampCritter).silent)
	Wildlife.enabled = false
	await _frames(90)
	_check("they go when wildlife is off", _swamps.crowd.people.is_empty())
	_player.process_mode = Node.PROCESS_MODE_INHERIT


func _gate() -> void:
	var forest := GoblinLand.spot(Vector2(258, 284))
	var swamp := SwampLand.spot(Vector2(230, 14))
	_player.global_position = forest + Vector3.UP
	_streamer.update_now()
	for i in 2500:
		if _streamer.goblins and _streamer.goblins.ready_to_use:
			break
		await get_tree().process_frame
	_check("you can walk in from the Goblin Forest", await _walk([forest, GoblinLand.spot(Vector2(261, 318)), GoblinLand.spot(Vector2(260, 338)), swamp]))
	_check("...and back out", await _walk([swamp, GoblinLand.spot(Vector2(260, 338)), GoblinLand.spot(Vector2(261, 318)), forest]))
	var worst := 0.0
	for x in range(2, 408, 2):
		worst = maxf(worst, absf(SwampLand.height(Vector2(x, 0)) - GoblinLand.height(Vector2(x + 30, 340))))
	_check("the two lands meet without a step (%.2f m)" % worst, worst < 0.05)


# --- Helpers ------------------------------------------------------------------------------------------------

## The shortest way over a grid of 2 m, not through deep water or solid things. World points.
func _find(from: Vector2, to: Vector2) -> Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 231, 211)
	grid.cell_size = Vector2.ONE * 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = CylinderShape3D.new()
	(q.shape as CylinderShape3D).radius = 0.75
	(q.shape as CylinderShape3D).height = 1.4
	q.exclude = [_player.get_rid()]
	q.collision_mask = 1
	var space := _town.get_world_3d().direct_space_state
	for y in 211:
		for x in 231:
			var p := Vector2(x, y) * 2.0
			var bad := SwampLand.water_depth(p) > SwampLand.SINK - 0.35
			if not bad:
				q.transform.origin = SwampLand.spot(p, 1.2)
				bad = not space.intersect_shape(q, 1).is_empty()
			grid.set_point_solid(Vector2i(x, y), bad)
	var out: Array = []
	for p: Vector2 in grid.get_point_path(Vector2i((from / 2.0).round()), Vector2i((to / 2.0).round())):
		out.append(SwampLand.spot(p))
	return out


func _walk(stops: Array, most: int = 1500) -> bool:
	_player.global_position = (stops[0] as Vector3) + Vector3(0, 0.9, 0)
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(20)
	PlayerStats.health = PlayerStats.max_health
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
			if _swamps.life.sinking:
				break
			await get_tree().physics_frame
		Input.action_release("move_forward")
		if not there:
			print("  stuck at ", SwampLand.to_map(_player.global_position).snapped(Vector2.ONE * 0.1), " y ", snappedf(_player.global_position.y, 0.1), " sinking ", _swamps.life.sinking, " on the way to ", SwampLand.to_map(to).snapped(Vector2.ONE * 0.1))
			return false
	return true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
