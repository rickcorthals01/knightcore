extends Node
## Automated test for the Deep Black Forest (GDD §30.2): it loads when you come near, every path can
## be walked, you can wade through the pond, and the wolves, goblins and druids behave.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/deep_test.tscn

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
	await _druids()
	await _wild()
	_player.global_position = RoadPath.point(20.0, 0.0) + Vector3.UP
	_streamer.update_now()
	await _frames(10)
	_check("back in town, the forest is gone again", _streamer.deep == null)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _loading() -> void:
	_check("in town it isn't loaded", _streamer.deep == null)
	_player.global_position = RoadPath.point(DeepForest.entry_s() - 120.0, 0.0) + Vector3.UP
	_streamer.update_now()
	for i in 1500:
		if _streamer.deep and _streamer.deep.ready_to_use:
			break
		await get_tree().process_frame
	_check("on the road nearby it loads in the background", _streamer.deep != null and _streamer.deep.ready_to_use)
	var names: Array = []
	for m: Node in get_tree().get_nodes_in_group("places"):
		names.append(m.get_meta("label", ""))
	for n: String in ["Deep Black Forest", "Great Oak", "Glowing Pond", "Wolf den", "Druid Rave", "Goblin camp", "Bodies on sticks"]:
		_check("there's a place marker: " + n, n in names)
	# Under the ground: put back on top.
	_player.global_position = DeepForest.spot(Vector2(0, 200), -40.0)
	await _frames(90)
	_check("you're rescued from under the forest (%.1f m)" % _player.global_position.y, _player.global_position.y > DeepForest.frame().origin.y - 12.0)


func _paths() -> void:
	# From the road itself.
	var s := DeepForest.entry_s()
	var from := RoadPath.point(s, -8.0)
	var i := 0
	for t: Array in DeepForest.TRACKS:
		var stops: Array = []
		if i == 0:
			stops.append(from)
		for p: Vector2 in t:
			stops.append(DeepForest.spot(p))
		i += 1
		_check("path %d can be walked" % i, await _walk(stops))
		stops.reverse()
		_check("...and back", await _walk(stops))
	for a: float in [0.2, 1.8]:
		var d := Vector2(cos(a), sin(a)) * (DeepForest.POND_R + 5.0)
		_check("you can wade through the pond", await _walk([DeepForest.spot(DeepForest.POND + d), DeepForest.spot(DeepForest.POND), DeepForest.spot(DeepForest.POND - d)]))
	# The oak is solid.
	_check("you can't walk through the oak", not await _walk([DeepForest.spot(DeepForest.OAK + Vector2(0, -20)), DeepForest.spot(DeepForest.OAK)], 420, false))


func _druids() -> void:
	_player.global_position = DeepForest.spot(DeepForest.RAVE + Vector2(16, 0), 0.5)
	_streamer.update_now()
	await _frames(150)
	var deep := _streamer.deep
	_check("by day %d druids (%d)" % [DeepForest.DRUIDS_BY_DAY, deep.druids.size()], deep.druids.size() == DeepForest.DRUIDS_BY_DAY)
	_check("...and no light show", not deep._rave_lights[0].visible)
	Clock.set_stage(Clock.Stage.EVENING)
	await _frames(150)
	_check("in the evening %d druids (%d)" % [DeepForest.DRUIDS, deep.druids.size()], deep.druids.size() == DeepForest.DRUIDS)
	_check("...with lights", deep._rave_lights[0].visible)
	var dancing := 0
	var standing := 0
	for d: NPC in deep.druids:
		if d.model.current_clip in ["flirt", "chat"]:
			dancing += 1
		if absf(d.global_position.y - DeepForest.spot(DeepForest.RAVE).y) < 0.6:
			standing += 1
	_check("...who dance (%d)" % dancing, dancing >= DeepForest.DRUIDS - 2)
	_check("...the men too", deep.druids.any(func(d: NPC) -> bool: return d.idle_clip == "chat" and absf(d.model.rotation.y) > 0.05))
	_check("...on the ground (%d)" % standing, standing == DeepForest.DRUIDS)
	_check("...and don't attack you", deep.druids.all(func(d: NPC) -> bool: return d.state != NPC.State.FIGHT))
	Clock.set_stage(Clock.Stage.MIDDAY)


func _wild() -> void:
	var deep := _streamer.deep
	Wildlife.enabled = true
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	for kind: String in ["wolves", "goblins"]:
		var home := DeepForest.DEN if kind == "wolves" else DeepForest.GOBLINS
		var count := DeepForest.WOLVES if kind == "wolves" else DeepForest.GOBLIN_COUNT
		var list: Array = deep.wolves if kind == "wolves" else deep.goblins
		_player.global_position = DeepForest.spot(home + Vector2(-45, -20), 0.5)
		_streamer.update_now()
		await _frames(200)
		_check("%d %s (%d)" % [count, kind, list.size()], list.size() == count)
		_check("...who leave you alone from far away", list.all(func(n: NPC) -> bool: return n.state != NPC.State.FIGHT))
		_player.global_position = DeepForest.spot(home + Vector2(-9, -4), 0.5)
		await _frames(150)
		_check("...and come for you up close", list.any(func(n: Variant) -> bool: return is_instance_valid(n) and (n as NPC).state == NPC.State.FIGHT))
	Wildlife.enabled = false
	await _frames(90)
	_check("...and go when wildlife is off", deep.wolves.is_empty() and deep.goblins.is_empty())
	_player.process_mode = Node.PROCESS_MODE_INHERIT


## Walks between points (world). False if you get stuck.
func _walk(stops: Array, most: int = 1800, tell: bool = true) -> bool:
	_player.global_position = (stops[0] as Vector3) + Vector3(0, 0.6, 0)
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(20)
	for i in range(1, stops.size()):
		var to: Vector3 = stops[i]
		var there := false
		Input.action_press("move_forward")
		for f in most:
			var d := to - _player.global_position
			if Vector2(d.x, d.z).length() < 1.0:
				there = true
				break
			_player.rotation.y = atan2(-d.x, -d.z)
			await get_tree().physics_frame
		Input.action_release("move_forward")
		if not there:
			if tell:
				print("  stuck at ", DeepForest.to_local_xz(_player.global_position).snapped(Vector2.ONE * 0.1), " on the way to ", DeepForest.to_local_xz(to).snapped(Vector2.ONE * 0.1))
			return false
	return true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
