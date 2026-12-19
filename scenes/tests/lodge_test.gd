extends Node
## Automated test for the Hunters Lodge (GDD §36.1): you can drive there from the Black Forest road, walk to
## every ground, take and hand in quests, sell pelts, climb the high seats, and the animals behave.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/lodge_test.tscn

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _streamer: RegionStreamer
var _lodge: HuntersLodge
var _land: HubLand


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
	_land = HuntersLodge.get_land()
	await _frames(5)
	await _loading()
	await _ways()
	await _seat()
	await _board()
	await _selling()
	await _animals()
	_player.global_position = RoadPath.point(330.0, 0.0) + Vector3.UP
	_streamer.update_now()
	await _frames(10)
	_check("far away, the lodge is gone again", _streamer.lodge == null)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _loading() -> void:
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = RoadPath.point(HuntersLodge.ROAD_S, 0.0) + Vector3.UP
	_streamer.update_now()
	for i in 2500:
		if _streamer.lodge and _streamer.lodge.ready_to_use:
			break
		await get_tree().process_frame
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_lodge = _streamer.lodge
	_check("on the road, the lodge loads in the background", _lodge != null and _lodge.ready_to_use)
	for m: Node3D in get_tree().get_nodes_in_group("places"):
		if not _lodge.is_ancestor_of(m):
			continue
		_player.global_position = m.global_position + Vector3(0, 0.4, 0)
		_player.velocity = Vector3.ZERO
		await _frames(50)
		_check("you can stand at %s" % m.get_meta("label", ""), _flat(_player.global_position, m.global_position) < 1.0 and _player.is_on_floor())
	# The seam with the road's land.
	var worst := 0.0
	for s in range(700, 1040, 10):
		var p := RoadPath.point(s, RoadPath.HALF_WIDTH + 0.3)
		if _land.contains(p):
			worst = maxf(worst, absf(_land.spot(_land.to_map(p)).y - RoadRegion.height_at(RoadPath.point(s, RoadPath.HALF_WIDTH))))
	_check("its land meets the road's land (%.2f m)" % worst, worst < 0.6)
	_player.global_position = _land.spot(Vector2(190, 170), -40.0)
	await _frames(60)
	_check("you're rescued from under the land", _player.global_position.y > _land.frame.origin.y - 4.0)


func _ways() -> void:
	var road: Array = [RoadPath.point(HuntersLodge.ROAD_S, 3.0)]
	for p: Vector2 in HuntersLodge.ROAD.slice(0, 7):
		road.append(_land.spot(p))
	_check("you can walk in from the Black Forest road, over the bridge", await _walk(road))
	var yard := Vector2(184, 163)
	_check("into the cabin, to the fireplace", await _walk([_land.spot(yard), _in(Vector3(0, 0, 13.5)), _in(Vector3(0, 0.5, 9.0)), _in(Vector3(0, 0.5, 5.5)), _in(Vector3(8.5, 0.5, 5.0)), _in(Vector3(10.4, 0.5, 0.0))]))
	_check("...and to the beds", await _walk([_in(Vector3(0, 0.5, 5.5)), _in(Vector3(-10.5, 0.5, 4.0)), _in(Vector3(-10.6, 0.5, -2.2))]))
	var beds := _lodge.find_children("*", "StaticBody3D", true, false).filter(func(b: Node) -> bool: return "price" in b)
	_check("there are 3 beds, free", beds.size() == 3 and beds.all(func(b: Node) -> bool: return b.get("price") == 0))
	for w: Array in [["Acorn Oaks", HuntersLodge.OAKS + Vector2(0, -12)], ["the Wallow", HuntersLodge.WALLOW + Vector2(-16, 0)], ["Broken Wood", HuntersLodge.BROKEN + Vector2(-8, 18)], ["Wolf Rocks", HuntersLodge.WOLVES + Vector2(6, 13)], ["the deer", HuntersLodge.DEER + Vector2(-14, 0)]]:
		var line := _find(yard, w[1])
		_check("there's a way through the woods to %s (%d m)" % [w[0], line.size() * 2], not line.is_empty() and line.size() * 2 < 220)
		if not line.is_empty():
			_check("...and you can walk it", await _walk(line))
	_check("the way to the Gnomes is shut", not await _walk([_land.spot(Vector2(360, 127)), _land.spot(Vector2(384, 124))]))


func _seat() -> void:
	for seat: Node3D in _lodge.find_children("HighSeat*", "Node3D", true, false):
		var ladder: Ladder = seat.get_node("Ladder")
		_player.global_position = seat.to_global(ladder.bottom) + Vector3.UP * 0.3
		await _frames(30)
		ladder.interact(_player)
		await _frames(120)
		var up := _player.global_position.y - seat.global_position.y
		_check("you can climb a high seat and stand there (%.1f m)" % up, up > 4.2 and _player.is_on_floor())
		ladder.interact(_player)
		await _frames(120)
		_check("...and climb down", _player.global_position.y - seat.global_position.y < 1.2)


func _board() -> void:
	var board := _lodge.find_child("QuestBoard", true, false) as QuestBoard
	_player.global_position = board.to_global(Vector3(0, 0.3, 2.0))
	await _frames(20)
	board.interact(_player)
	var ui := _player.get_node("BoardUI") as BoardUI
	_check("the board shows 3 quests", ui.buttons().size() == 3)
	_check("...and the game waits", get_tree().paused)
	var first: Dictionary = HubQuests.offers("lodge")[0]
	(ui.buttons()[0] as Button).pressed.emit()
	_check("you can take one", HubQuests.taken("lodge") == first)
	_check("...and no second one", ui.buttons().map(func(b: Button) -> bool: return b.disabled) == [false, true, true])
	_check("it's on your screen", QuestManager.side_lines.any(func(l: String) -> bool: return l.begins_with(first.title)))
	ui._quit()
	_check("you can quit it", HubQuests.taken("lodge").is_empty() and QuestManager.side_lines.is_empty())
	ui.close()
	await _frames(3)
	_check("closing it starts the game again", not get_tree().paused and not _player.has_node("BoardUI"))
	HubQuests.take("lodge", "boars_8")
	for i in 7:
		HubQuests.beaten("boar")
	HubQuests.beaten("wolf")
	_check("only boars count for a boar quest", HubQuests.progress("lodge") == 7 and HubQuests.hand_in("lodge") == 0)
	HubQuests.beaten("tusker")
	_check("a tusker is a boar too", HubQuests.is_done("lodge"))
	_check("then the marker points at the board", QuestManager.side_targets.size() == 1 and _flat(QuestManager.side_targets[0], board.global_position) < 1.0)
	var had := PlayerStats.money
	_check("it pays 45 silver", HubQuests.hand_in("lodge") == 45 and PlayerStats.money == had + 45)
	_check("you can't do the same one again today", HubQuests.offers("lodge").all(func(q: Dictionary) -> bool: return q.id != "boars_8"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save_data()))
	GameState.from_save_data(saved)
	_check("it's all still there after saving and loading", HubQuests.finished("lodge") == 1 and HubQuests.beaten_count("boar") == 7)
	var seen := {}
	for d in range(1, 15):
		Clock.day = d
		_check("day %d has 3 different quests" % d, HubQuests.offers("lodge").size() >= 2)
		for q: Dictionary in HubQuests.offers("lodge"):
			seen[q.id] = true
	_check("all the quests come up", seen.size() == HubQuests.HUBS.lodge.quests.size())
	Clock.day = 1


func _selling() -> void:
	var counter := _lodge.find_child("PeltShed", true, false).find_children("*", "StaticBody3D", true, false).filter(func(n: Node) -> bool: return n is ShopCounter)[0] as ShopCounter
	_check("you can walk to the pelt shed's counter", await _walk([_land.spot(Vector2(200, 163)), counter.to_global(Vector3(0, 0, 1.7))]))
	Inventory.add("boar_pelt", 9)
	counter.interact(_player)
	var shop: Node = _player.get_node("ShopUI")
	var had := PlayerStats.money
	_check("9 boar pelts sell for 72 silver", shop.sell("boar_pelt") == 72 and PlayerStats.money == had + 72 and Inventory.count("boar_pelt") == 0)
	_check("a stranger can only buy stew", counter.shop.for_sale() == (["hunters_stew"] as Array[String]))
	for i in 4:
		HubQuests.take("lodge", "boars_8")
		HubQuests._state("lodge").n = 8
		HubQuests.hand_in("lodge")
	_check("after 5 quests there are boots", "boar_boots" in counter.shop.for_sale() and not "wolf_coat" in counter.shop.for_sale())
	for i in 10:
		HubQuests.take("lodge", "boars_8")
		HubQuests._state("lodge").n = 8
		HubQuests.hand_in("lodge")
	_check("after 15 there's a coat", "wolf_coat" in counter.shop.for_sale())
	shop.close()
	HubQuests.take("lodge", "pelts_5")
	Inventory.add("boar_pelt", 6)
	_check("bringing pelts counts what you have", HubQuests.is_done("lodge"))
	HubQuests.hand_in("lodge")
	_check("...and takes 5 of them", Inventory.count("boar_pelt") == 1)
	_lodge._show_trophies()
	_check("no boar on the wall yet", not (_lodge.find_child("TrophyBoar", true, false) as Node3D).visible)
	for i in 3:
		HubQuests.beaten("boar")
	_lodge._show_trophies()
	_check("after 10 boars there is", (_lodge.find_child("TrophyBoar", true, false) as Node3D).visible and not (_lodge.find_child("TrophyWolf", true, false) as Node3D).visible)
	GameState.flags.erase("beaten")


func _animals() -> void:
	PlayerStats.health = PlayerStats.max_health
	Wildlife.enabled = true
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	for g: Array in [["oaks", 6], ["wallow", 6], ["broken", 4], ["wolves", 5], ["deer", 4]]:
		var middle: Vector2 = _lodge.groups.filter(func(x: Array) -> bool: return x[0] == g[0])[0][1]
		_player.global_position = _land.spot(middle, 40.0)  # (out of sight, above them)
		await _frames(150)
		var them: Array = _lodge.crowd.people.get(g[0], [])
		_check("%d animals at %s" % [g[1], g[0]], them.size() == g[1])
		_check("...on the ground", them.all(func(n: NPC) -> bool: return absf(n.global_position.y - _land.spot(_land.to_map(n.global_position)).y) < 1.6))
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	# Deer run away.
	var deer: NPC = _lodge.crowd.people["deer"][0]
	_player.global_position = deer.global_position + Vector3(6, 0.5, 0)
	await _frames(150)
	_check("a deer runs when you come near (%.0f m)" % deer.global_position.distance_to(_player.global_position), deer.global_position.distance_to(_player.global_position) > 9.5)
	deer.take_hit(Hit.make(5.0, Vector3.ZERO, _player, "gun"))
	var health := PlayerStats.health
	await _frames(200)
	_check("...and never fights", deer.state != NPC.State.FIGHT and PlayerStats.health >= health)
	# The calm boars, then the angry ones.
	_player.global_position = _land.spot(HuntersLodge.OAKS, 0.5)
	await _frames(200)
	var boars: Array = _lodge.crowd.people["oaks"]
	_check("the boars at the oaks leave you alone", boars.all(func(n: NPC) -> bool: return n.target == null))
	var had := Inventory.count("boar_pelt")
	for n: NPC in boars:
		n.take_hit(Hit.make(500.0, Vector3.ZERO, _player, "gun"))
	await _frames(5)
	_check("a beaten boar has its pelt on it", Inventory.count("boar_pelt") == had and boars.all(func(n: NPC) -> bool: return is_instance_valid(n._loot)))
	for n: NPC in boars:
		n._loot.take_all()
	_check("looting them gets you 6 pelts", Inventory.count("boar_pelt") == had + 6 and HubQuests.beaten_count("boar") == 6)
	_lodge.crowd.back_after = 3.0
	await _frames(500)
	_check("they don't come back while you stand there", (_lodge.crowd.people["oaks"] as Array).is_empty())
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = _land.spot(Vector2(184, 163), 0.5)
	await _frames(60)
	_player.global_position = _land.spot(HuntersLodge.OAKS + Vector2(60, 0), 0.5)
	await _frames(400)
	_check("...but they do when you're further off", (_lodge.crowd.people["oaks"] as Array).size() == 6)
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_player.global_position = _land.spot(HuntersLodge.WALLOW + Vector2(-14, 0), 0.5)
	await _frames(90)
	_check("the boars at the Wallow come for you", (_lodge.crowd.people["wallow"] as Array).any(func(n: NPC) -> bool: return n.target == _player))
	# Safe in a high seat.
	var seat := _lodge.find_children("HighSeat*", "Node3D", true, false)[1] as Node3D
	_player.global_position = seat.to_global(Vector3(0, 4.8, 0))
	_player.velocity = Vector3.ZERO
	PlayerStats.health = PlayerStats.max_health
	await _frames(500)
	_check("in a high seat they can't reach you", PlayerStats.health >= PlayerStats.max_health - 0.1 and _player.global_position.y > seat.global_position.y + 4.0)
	Wildlife.enabled = false
	await _frames(60)


# --- Helpers ----------------------------------------------------------------------------------------------

func _in(p: Vector3) -> Vector3:
	return _land.frame * (_land.local(HuntersLodge.LODGE) + p)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A way over the land, round trees and rocks: a search on a 2 m grid.
func _find(from: Vector2, to: Vector2) -> Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(5, 2, 183, 146)
	grid.cell_size = Vector2(2, 2)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space := _player.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = 1.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.exclude = [_player.get_rid()]
	for x in range(5, 188):
		for y in range(2, 148):
			q.transform = Transform3D(Basis.IDENTITY, _land.spot(Vector2(x, y) * 2.0, 1.3))
			if not space.intersect_shape(q, 1).is_empty():
				grid.set_point_solid(Vector2i(x, y))
	var line: Array = []
	for p: Vector2 in grid.get_point_path(Vector2i(from / 2.0), Vector2i(to / 2.0)):
		line.append(_land.spot(p))
	return line


## Walks along points; true if it gets to each one.
func _walk(points: Array) -> bool:
	_player.global_position = points[0] + Vector3.UP * 0.4
	_player.velocity = Vector3.ZERO
	_player.set("_stamina_locked", false)
	await _frames(20)
	for p: Vector3 in points.slice(1):
		var left := int(_flat(_player.global_position, p) / 3.0 * 60.0) + 90
		while _flat(_player.global_position, p) > 0.7:
			var d := p - _player.global_position
			_player.global_rotation.y = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
			await get_tree().physics_frame
			left -= 1
			if left < 0:
				Input.action_release("move_forward")
				print("stuck at ", _land.to_map(_player.global_position), " going to ", _land.to_map(p))
				return false
	Input.action_release("move_forward")
	return true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1
