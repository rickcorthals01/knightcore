extends Node
## Automated test for the Mana Well (GDD §36.2): the road down from Mountain Drive, walking to every ground,
## drinking once per part of the day, the elementals, the Keeper's quests and shops, and the light at Night.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/well_test.tscn

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _streamer: RegionStreamer
var _well: ManaWell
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
	_land = ManaWell.get_land()
	await _frames(5)
	await _road()
	await _loading()
	await _ways()
	await _drinking()
	await _quests()
	await _elementals()
	_player.global_position = RoadPath.point(330.0, 0.0) + Vector3.UP
	_streamer.update_now()
	await _frames(10)
	_check("far away, the well and its road are gone again", _streamer.well == null and _streamer.mana_road == null)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _road() -> void:
	var long := ManaRoad.length()
	_check("the road is about 850 m (%d m)" % long, long > 720.0 and long < 950.0)
	var steep := 0.0
	var tight := INF
	for t in range(5, int(long) - 5, 5):
		steep = maxf(steep, absf(ManaRoad.centre(t + 2.5).y - ManaRoad.centre(t - 2.5).y) / 5.0)
		tight = minf(tight, 5.0 / maxf(ManaRoad.forward(t - 2.5).angle_to(ManaRoad.forward(t + 2.5)), 0.0001))
	_check("...never steep (%.1f%%)" % (steep * 100.0), steep < 0.1)
	_check("...and its bends are wide (%d m)" % tight, tight > 75.0)
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = RoadPath.point(ManaRoad.FROM_S, 0.0) + Vector3.UP
	_streamer.update_now()
	for i in 2500:
		if _streamer.mana_road and _streamer.mana_road.ready_to_use and _streamer.regions.has("mountain_drive") and _streamer.regions["mountain_drive"].ready_to_use:
			break
		await get_tree().process_frame
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_check("from Mountain Drive, the road loads in the background", _streamer.mana_road != null and _streamer.mana_road.ready_to_use)
	var worst := 0.0
	for v in range(-32, 33, 4):
		for t: float in range(-60, 120).map(func(i: int) -> float: return i * 0.1):  # the first point past Mountain Drive's land
			var p := ManaRoad.spot(t, v)
			var l := RoadPath.local_of(p)
			if l.y > RoadPath.HALF_WIDTH:
				worst = maxf(worst, absf(p.y - RoadRegion.height(l.x, RoadPath.HALF_WIDTH)))
				break
	_check("its land meets Mountain Drive's (%.2f m)" % worst, worst < 1.0)
	var line: Array = [RoadPath.point(ManaRoad.FROM_S, 2.0)]
	for u in range(10, 60, 10):
		var p := RoadPath.point(ManaRoad.FROM_S, u)
		p.y = RoadRegion.height(ManaRoad.FROM_S, u)
		line.append(p)
	for t in range(10, 150, 20):
		line.append(ManaRoad.spot(t, 0.0))
	_check("you can walk off Mountain Drive onto it", await _walk(line))
	# A car's way: nothing in the way and no bumps on the whole road.
	var bump := 0.0
	var clear := true
	var space := _player.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 1.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.exclude = [_player.get_rid()]
	for t in range(4, int(long) - 6, 2):
		for u: float in [-2.0, 0.0, 2.0]:
			q.transform = Transform3D(Basis.IDENTITY, ManaRoad.spot(t, u, 1.5))
			for hit: Dictionary in space.intersect_shape(q, 1):
				clear = false
				print("in the way at ", t, " ", u, ": ", hit.collider.name, " of ", hit.collider.get_parent().name)
			bump = maxf(bump, absf(ManaRoad.height(t + 2.0, u) - 2.0 * ManaRoad.height(t, u) + ManaRoad.height(t - 2.0, u)))
	_check("the whole road is free, without bumps (%.2f m)" % bump, clear and bump < 0.35)


func _loading() -> void:
	_player.global_position = ManaRoad.spot(ManaRoad.length() - 200.0, 0.0, 1.0)
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_streamer.update_now()
	for i in 3000:
		if _streamer.well and _streamer.well.ready_to_use:
			break
		await get_tree().process_frame
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_well = _streamer.well
	_check("further down, the well loads in the background", _well != null and _well.ready_to_use)
	var line: Array = []
	for t in range(int(ManaRoad.length()) - 60, int(ManaRoad.length()), 12):
		line.append(ManaRoad.spot(t, 0.0))
	for p: Vector2 in ManaWell.WEST.slice(0, 6):
		line.append(_land.spot(p))
	_check("the road goes over into the well's land", await _walk(line))
	for m: Node3D in get_tree().get_nodes_in_group("places"):
		if not _well.is_ancestor_of(m):
			continue
		_player.global_position = m.global_position + Vector3(0, 0.6, 0)
		_player.velocity = Vector3.ZERO
		await _frames(50)
		_check("you can stand at %s" % m.get_meta("label", ""), _flat(_player.global_position, m.global_position) < 1.0 and _player.is_on_floor())
	_player.global_position = _land.spot(Vector2(150, 160), -30.0)
	await _frames(60)
	_check("you're rescued from under the land", _player.global_position.y > _land.frame.origin.y - 4.0)


func _ways() -> void:
	var yard := Vector2(168, 158)
	_check("up the steps to the well", await _walk([_land.spot(Vector2(184.3, 165.5)), _land.spot(Vector2(186.6, 153.7)), _land.spot(Vector2(185.8, 150.8))]))
	_check("...and you're on top of them", _player.global_position.y - _land.frame.origin.y > 1.0)
	var house := _well.get_node("KeepersHouse") as Node3D
	_check("into the Keeper's house", await _walk([house.to_global(Vector3(0, 0, 10)), house.to_global(Vector3(0, 0, 5.5)), house.to_global(Vector3(0.6, 0, 1.0))]))
	var beds := house.find_children("*", "StaticBody3D", true, false).filter(func(b: Node) -> bool: return "price" in b)
	_check("his spare bed is free", beds.size() == 1 and beds[0].get("price") == 0)
	_check("onto the planks in the lake", await _walk([_land.spot(Vector2(206, 70)), _land.spot(Vector2(206, 60)), _land.frame * Vector3(206, 0.2, 40), _land.frame * Vector3(206, 0.2, 26)]))
	_check("...and they're dry", _player.global_position.y > _land.frame.origin.y - 0.2 and _player.wading == 0)
	for w: Array in [["the Drowned Meadow", ManaWell.MEADOW + Vector2(16, 14)], ["the Shallows", ManaWell.SHALLOWS + Vector2(-4, 18)], ["the Stone Meadow", ManaWell.STONES + Vector2(10, -10)], ["the Spill", ManaWell.POOL + Vector2(-13, 16)], ["the bottle cart", ManaWell.CART + Vector2(3, 5)]]:
		var line := _find(yard, w[1])
		_check("there's a way to %s (%d m)" % [w[0], line.size() * 2], not line.is_empty() and line.size() * 2 < 260)
		if not line.is_empty():
			_check("...and you can walk it", await _walk(line))
	_player.global_position = _land.spot(Vector2(150, 40), 0.5)
	await _frames(60)
	_check("you can wade in the lake", _player.wading > 0 and _player.global_position.y > _land.frame.origin.y - 3.0)
	_check("the road to Wizard Town is shut", not await _walk([_land.spot(Vector2(336, 127.5)), _land.spot(Vector2(364, 119))]))
	_check("the road to the Tower of Bazel is shut", not await _walk([_land.spot(Vector2(190.5, 274)), _land.spot(Vector2(196, 306))]))


func _drinking() -> void:
	var drink := _well.get_node("WellDrink") as WellDrink
	PlayerStats.mana = 3.0
	drink.interact(_player)
	_check("a sip fills your Mana", PlayerStats.mana == PlayerStats.max_mana)
	PlayerStats.mana = 3.0
	drink.interact(_player)
	_check("...one sip each", PlayerStats.mana < 20.0)
	Clock.set_stage(Clock.Stage.AFTERNOON)
	drink.interact(_player)
	_check("...and another one in the next part of the day", PlayerStats.mana == PlayerStats.max_mana)
	var beam := _town.get_node("ManaBeam") as ManaBeam
	await _frames(5)
	_check("by day there's no light over the well", not beam.visible)
	Clock.set_stage(Clock.Stage.NIGHT)
	await _frames(30)
	_check("at Night there is", beam.visible)
	Clock.set_stage(Clock.Stage.MIDDAY)


func _quests() -> void:
	var board := _well.find_child("QuestBoard", true, false) as QuestBoard
	board.interact(_player)
	var ui := _player.get_node("BoardUI") as BoardUI
	_check("the board has 3 quests of its own", ui.buttons().size() == 3 and HubQuests.offers("well") != HubQuests.offers("lodge"))
	ui.close()
	await _frames(3)
	HubQuests.take("well", "elementals_12")
	HubQuests.take("lodge", "boars_8")
	for kind: String in ["puddle", "elemental", "big_elemental", "boar"]:
		HubQuests.beaten(kind, _player)
	_check("every size counts", HubQuests.progress("well") == 3)
	_check("...and the lodge's quest runs beside it", HubQuests.progress("lodge") == 1 and QuestManager.side_lines.size() == 2)
	HubQuests.quit("lodge")
	HubQuests._state("well").n = 12
	HubQuests.show_all()
	_check("the marker points at this board", _flat(QuestManager.side_targets[0], board.global_position) < 1.0)
	_check("it pays 110 silver", HubQuests.hand_in("well") == 110)
	_check("you got mana drops", Inventory.count("mana_drop") == 5 and Inventory.count("big_mana_drop") == 1)
	var shelf := _well.find_children("*", "StaticBody3D", true, false).filter(func(n: Node) -> bool: return n is ShopCounter and n.shop.id == "keepers_shelf")[0] as ShopCounter
	_check("you can walk to the Keeper", await _walk([_land.spot(Vector2(222, 136)), shelf.to_global(Vector3(0, 0, 1.6))]))
	shelf.interact(_player)
	var shop: Node = _player.get_node("ShopUI")
	_check("who buys them for 35 silver", shop.sell("mana_drop") == 35)
	shop.close()
	var cart := _well.find_children("*", "StaticBody3D", true, false).filter(func(n: Node) -> bool: return n is ShopCounter and n.shop.id == "bottle_cart")[0] as ShopCounter
	_check("the cart sells well water and potions", cart.shop.for_sale() == (["well_water", "mana_potion"] as Array[String]))
	_check("...with a buff that exists", Database.get_buff("well_water") != null)
	Buffs.clear()
	var most := PlayerStats.max_mana
	var regen := PlayerStats.mana_regen
	Buffs.add("well_water")
	_check("well water: +50% max Mana, and it comes back as fast as before", is_equal_approx(PlayerStats.max_mana, most * 1.5) and is_equal_approx(PlayerStats.mana_regen, regen))
	Buffs.clear()
	Buffs.add("mana_potion")
	_check("a Mana Potion: Mana comes back faster, the same max", is_equal_approx(PlayerStats.max_mana, most) and PlayerStats.mana_regen > regen)
	Buffs.clear()
	GameState.set_flag("well_regular")
	_check("...and later more", "rain_boots" in cart.shop.for_sale())


func _elementals() -> void:
	PlayerStats.health = PlayerStats.max_health
	Wildlife.enabled = true
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	for g: Array in [["small", 6], ["shallows", 6], ["boars", 8], ["spill", 3]]:
		var middle: Vector2 = _well.groups.filter(func(x: Array) -> bool: return x[0] == g[0])[0][1]
		_player.global_position = _land.spot(middle, 45.0)
		await _frames(180)
		var them: Array = _well.crowd.people.get(g[0], [])
		_check("%d at %s" % [g[1], g[0]], them.size() == g[1])
		_check("...on the ground", them.all(func(n: NPC) -> bool: return absf(n.global_position.y - _land.spot(_land.to_map(n.global_position)).y) < 2.0))
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_player.global_position = _land.spot(ManaWell.POOL + Vector2(-9, 17), 0.5)
	_player.velocity = Vector3.ZERO
	var from := _player.global_position
	var pushed := 0.0
	var hurt := false
	for i in 700:
		await get_tree().physics_frame
		pushed = maxf(pushed, _flat(_player.global_position, from))
		hurt = hurt or PlayerStats.health < PlayerStats.max_health - 10.0
		PlayerStats.health = maxf(PlayerStats.health, 60.0)
	_check("a big elemental hits you from a distance", hurt)
	_check("...and its water pushes you back (%.1f m)" % pushed, pushed > 1.0)
	var one: NPC = _well.crowd.people["spill"][0]
	var had := Inventory.count("big_mana_drop")
	one.take_hit(Hit.make(999.0, Vector3.ZERO, _player, "gun"))
	await _frames(40)
	_check("beaten, it falls apart into a puddle", one.state == NPC.State.DEAD and one._form_node.scale.y < 0.3)
	_check("...and leaves a big mana drop", Inventory.count("big_mana_drop") == had + 1)
	Wildlife.enabled = false
	await _frames(60)


# --- Helpers ----------------------------------------------------------------------------------------------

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
	_player.global_position = points[0] + Vector3.UP * 0.6
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(20)
	for p: Vector3 in points.slice(1):
		var left := int(_flat(_player.global_position, p) / 2.0 * 60.0) + 90
		while _flat(_player.global_position, p) > 0.8:
			var d := p - _player.global_position
			_player.global_rotation.y = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
			await get_tree().physics_frame
			left -= 1
			if left < 0:
				Input.action_release("move_forward")
				print("stuck at ", _land.to_map(_player.global_position), " y ", _player.global_position.y, " going to ", _land.to_map(p))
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
