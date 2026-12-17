extends Node
## Automated test for Smalltowne: places, buildings and shops, walking in, the Tavern stairs,
## the Job Center door, clear routes to every exit, people, lamps and trees.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/town_test.tscn
## Prints PASS/FAIL per check and exits with the number of failures.

const PLACES := ["Roundabout", "MagicBurger", "MysticalEast", "Tavern", "Tavern room", "Job Center", "Park",
	"Gas station", "Globby's", "Horse breeder", "Starting hill", "Job goblin camp", "Job mushrooms",
	"Gas station drop-off", "Breeder drop-off"]

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _exclude: Array[RID] = []


func _ready() -> void:
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.day = 1
	_stage(Clock.Stage.MORNING)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	await _frames(90)
	for n in get_tree().get_nodes_in_group("npcs"):
		_exclude.append((n as CollisionObject3D).get_rid())
	_exclude.append(_player.get_rid())
	_places()
	_buildings()
	_new_places()
	_people()
	Clock.day = 2
	_refresh_doors()
	await _frames(2)
	_routes()
	_lamps_and_trees()
	await _walking()
	await _job_center_door()
	await _debug_places()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _places() -> void:
	var markers := {}
	for m: Node3D in get_tree().get_nodes_in_group("places"):
		markers[m.get_meta("label", m.name)] = m
	for p: String in PLACES:
		var m: Node3D = markers.get(p)
		_check("place: %s" % p, m != null)
		if m:
			var hit := _ray(m.global_position + Vector3.UP * 0.5, m.global_position + Vector3.DOWN * 1.5)
			_check("  %s stands on the ground" % p, not hit.is_empty())
	_check("player starts on the ground at the south of town", _player.is_on_floor() and _player.global_position.z > 18.0)
	_check("road closed: only the east path (the others go on to the City and the Goblin Forest)", _town.find_children("RoadClosed*", "", false, false).size() == 1)
	_check("the map edge is walled", _town.find_children("MapEdge*", "", false, false).size() == 5)


func _buildings() -> void:
	var shops := {"MagicBurger": "magicburger", "MysticalEast": "mysticaleast", "Tavern": "tavern"}
	for b: String in shops:
		var node := _town.get_node_or_null(b)
		_check("building: %s" % b, node != null)
		if node == null:
			continue
		var counters := node.find_children("*", "ShopCounter", true, false)
		_check("  %s has its shop counter" % b, counters.size() == 1 and (counters[0] as ShopCounter).shop.venue == shops[b])
	_check("Job Center has the job desk", _town.get_node("JobCenter").find_children("*", "JobDesk", true, false).size() == 1)
	_check("Globby's workshop is off the north-west road", _town.get_node_or_null("NorthWestRoad/Globbys") != null)
	_check("the gas station is off the north-west road", _town.get_node_or_null("NorthWestRoad/GasStation") != null)
	var bed := _town.get_node_or_null("Tavern/TavernBed") as Node3D
	_check("a bed upstairs in the Tavern (10 silver)", bed != null and bed.global_position.y > 3.4 and bed.get("price") == 10)
	var respawn := get_tree().get_first_node_in_group("respawn") as Node3D
	var tavern: Node3D = _town.get_node("Tavern")
	var l := tavern.to_local(respawn.global_position)
	_check("you respawn in the Tavern room", absf(l.x) < 8.0 and absf(l.z) < 7.0 and respawn.global_position.y > 3.4)
	_check("MagicBurger has a drive-through window", _town.get_node_or_null("DriveThroughWindow") != null)
	# The new MagicBurger (GDD §30.4): glass and the hatch stop you, the giant burgers are there.
	var mb: Node3D = _town.get_node("MagicBurger")
	for w: Array in [["front window", Vector3(4, 2.4, 8), Vector3(4, 2.4, 3)], ["side window", Vector3(9, 2.4, 1), Vector3(5, 2.4, 1)], ["drive-through hatch", Vector3(-9, 1.8, 0), Vector3(-5, 1.8, 0)]]:
		_check("  you can't go through the %s" % w[0], not _ray(mb.to_global(w[1]), mb.to_global(w[2])).is_empty())
	_check("  giant burgers: 2 in the windows, 1 on the roof", mb.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is BurgerBar.Turntable).size() == 3)
	# The new MysticalEast.
	var ns: Node3D = _town.get_node("MysticalEast")
	for w: Array in [["left window", Vector3(-2.5, 1.8, 7), Vector3(-2.5, 1.8, 2)], ["right window", Vector3(2.2, 1.8, 7), Vector3(2.2, 1.8, 3.5)], ["shelves", Vector3(0, 1.0, 1), Vector3(2, 1.0, 1)]]:
		_check("  you can't go through the night shop's %s" % w[0], not _ray(ns.to_global(w[1]), ns.to_global(w[2])).is_empty())
	for x: float in [-2.9, 2.9]:
		_check("  you can walk down the side aisle", _ray(ns.to_global(Vector3(x, 1.0, 3.3)), ns.to_global(Vector3(x, 1.0, -1.5))).is_empty())
	# The new gas station.
	var gas: Node3D = _town.get_node("NorthWestRoad/GasStation")
	var gs: Node3D = gas.get_node("GasShop")
	for x: float in [-1.5, 5.0]:
		_check("  you can't go through the gas station's window", not _ray(gs.to_global(Vector3(x, 1.8, 6)), gs.to_global(Vector3(x, 1.8, 2.8))).is_empty())
	_check("  you can walk in by the red door", _ray(gs.to_global(Vector3(2.6, 1.0, 6)), gs.to_global(Vector3(2.6, 1.0, -1.0))).is_empty())
	_check("  two pumps", gas.find_children("Pump*", "FuelPump", false, false).size() == 2)
	var light: Node3D = gas.get_node("DoubleLamp").find_children("*", "SpotLight3D", true, false)[0]
	var was := Clock.stage
	var seen: Array = []
	for s: int in [Clock.Stage.AFTERNOON, Clock.Stage.NIGHT]:
		Clock.set_stage(s)
		light.get_parent().refresh()
		seen.append(light.is_visible_in_tree())
	_check("  the tall lamp is off by day and on at night", seen == [false, true])
	Clock.set_stage(was)
	_check("the wizard statue stands in the roundabout", (_town.get_node("WizardStatue") as Node3D).global_position.length() < 8.0)


## The parts of GDD §34: homes, stalls, gate, field, warning post, chickens.
func _new_places() -> void:
	for h: Array in TownPlaces.HOMES:
		var b: Node3D = _town.get_node_or_null(NodePath(h[0]))
		_check("home: %s" % h[0], b != null)
		if b:
			var z: float = h[2].y * 0.5
			_check("  its door is shut", not _ray(b.to_global(Vector3(0, 1.4, z + 2.0)), b.to_global(Vector3(0, 1.4, z - 1.0))).is_empty())
			_check("  nothing stands in front of it", _ray(b.to_global(Vector3(0, 1.4, z + 3.5)), b.to_global(Vector3(0, 1.4, z + 0.3))).is_empty())
	for n: String in ["Stall0", "Stall1", "Stall2", "NoticeBoard", "TownGate", "GoblinPost", "ChickenCoop"]:
		_check("new: %s" % n, _town.has_node(n))
	_check("4 chickens on Back Lane, near home", range(4).all(func(i: int) -> bool:
		var c: Chicken = _town.get_node("LaneChicken%d" % i)
		return c.global_position.distance_to(c.home) < 6.0 and c.global_position.y > -0.2))
	var crow: Node3D = _town.get_node("Scarecrow")
	var spots := {}
	for d in 5:
		Clock.day = d + 1
		Clock.day_started.emit(Clock.day)
		spots[crow.position] = true
	_check("the scarecrow stands somewhere else every day", spots.size() == 5)
	Clock.day = 1
	_check("all roads fit on the drawn ground (%d)" % _town._drawn.size(), _town._drawn.size() <= WorldLook.MAX_LINES)
	_check("the goblin camp is far from Back Lane", (_town.get_node("JobGoblinCamp") as Node3D).global_position.distance_to((_town.get_node("HomeGerald") as Node3D).global_position) > 40.0)


func _people() -> void:
	var npcs := get_tree().get_nodes_in_group("npcs")
	var ids := npcs.map(func(n: NPC) -> String: return n.npc_id)
	for id: String in ["rosie", "gerald", "vex", "daisy"]:
		_check("person: %s" % id, id in ids)
	for id: String in ["tessa", "pym"]:
		_check("%s isn't in town (Knight hall, in the City)" % id, not id in ids)
	var flirty := npcs.filter(func(n: NPC) -> bool: return n.girl_type != null)
	_check("3 girls to flirt with (got %d)" % flirty.size(), flirty.size() == 3)
	var folk := npcs.filter(func(n: NPC) -> bool: return n.npc_id.begins_with("townsperson"))
	var women := folk.filter(func(n: NPC) -> bool: return n.model.body == "female")
	_check("7 townsfolk (the farmer is now the horse breeder), 3 women (got %d, %d)" % [folk.size(), women.size()], folk.size() == 7 and women.size() == 3)
	var fallen := npcs.filter(func(n: NPC) -> bool: return n.global_position.y < -0.5 or not n.is_on_floor())
	_check("everyone stands on the ground (%s)" % ", ".join(fallen.map(func(n: NPC) -> String: return n.npc_id)), fallen.is_empty())


func _routes() -> void:
	var nw := func(r: float) -> Vector3: return Smalltowne_dir(315) * r
	var site: Node3D = _town.get_node("NorthWestRoad")
	var routes := {
		"to MagicBurger": [Vector3(0, 0, -12), Vector3(2.75, 0, -18), Vector3(2.75, 0, -23.5), Vector3(0.3, 0, -23.5), Vector3(0.3, 0, -31)],
		"through the drive-through": [Vector3(-10.25, 0, -14), Vector3(-10.25, 0, -39.25), Vector3(10.25, 0, -39.25), Vector3(10.25, 0, -14)],
		"to MysticalEast": [Vector3(-12, 0, 0), Vector3(-29, 0, 0)],
		"to the Tavern": [Vector3(12, 0, 0), Vector3(20, 0, 4), Vector3(29, 0, 4)],
		"to the Job Center": [Smalltowne_dir(45) * 12, Vector3(30, 0, -30), Vector3(30, 0, -45)],
		"to the horse breeder": [Vector3(30, 0, -30), Vector3(100, 0, -30)],
		"east path to its end": [Vector3(37, 0, -30), Vector3(131, 0, -30)],
		"to the park": [Vector3(-2, 0, 18.5), Vector3(-9, 0, 20), Vector3(-9, 0, 39)],
		"round Back Lane": TownPlaces.LANE.map(func(p: Vector2) -> Vector3: return Vector3(p.x, 0, p.y)),
		"south path to the starting hill": [Vector3(0, 0, 20), Vector3(0, 0, 88)],
		"north-west road to its end": [nw.call(12), nw.call(102)],
		"to the gas station": [nw.call(55), site.to_global(Vector3(-5, 0, 0))],
		"to Globby's": [nw.call(55), site.to_global(Vector3(14, 0, 0))],
		"south-west road to its end": [Smalltowne_dir(225) * 12, Smalltowne_dir(225) * 138],
	}
	for r: String in routes:
		var pts: Array = routes[r]
		var blocked := ""
		for i in pts.size() - 1:
			for h: float in [0.8, 1.6]:
				var a: Vector3 = pts[i] + Vector3.UP * h
				var b: Vector3 = pts[i + 1] + Vector3.UP * h
				var hit := _ray(a, b)
				if not hit.is_empty():
					blocked = "%s at %s" % [(hit.collider as Node).get_parent().name + "/" + (hit.collider as Node).name, hit.position.snapped(Vector3.ONE * 0.1)]
		_check("clear way %s%s" % [r, "" if blocked == "" else " (blocked by " + blocked + ")"], blocked == "")
	var hit := _ray(Vector3(-97, 1.5, 97), Vector3(-103, 1.5, 103))
	_check("the main road goes on into the Goblin Forest", hit.is_empty())
	hit = _ray(Vector3(-97, 1.5, 88), Vector3(-103, 1.5, 88))
	_check("...but beside it the edge stops you", not hit.is_empty())


func _lamps_and_trees() -> void:
	var lamps := _town.find_children("*", "StreetLamp", true, false)
	_check("street lamps (%d)" % lamps.size(), lamps.size() >= 20)
	_stage(Clock.Stage.MIDDAY)
	for l: StreetLamp in lamps:
		l.refresh()
	_check("lamps are off at Midday", lamps.all(func(l: StreetLamp) -> bool: return not l._light.visible))
	_stage(Clock.Stage.NIGHT)
	for l: StreetLamp in lamps:
		l.refresh()
	_check("lamps are on at Night", lamps.all(func(l: StreetLamp) -> bool: return l._light.visible))
	_stage(Clock.Stage.MORNING)
	var trunks: Array = []
	for body: StaticBody3D in (_town as Smalltowne).look.find_children("*", "StaticBody3D", true, false):
		if "Trunks" in body.name:
			trunks += body.get_children()
	_check("a forest around town (%d trees)" % trunks.size(), trunks.size() > 300)
	var on_road := 0
	for c: CollisionShape3D in trunks:
		var p := Vector2(c.position.x, c.position.z)
		for a: float in [315.0, 225.0]:
			var d := Smalltowne_dir(a)
			if Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, Vector2(d.x, d.z) * 104.0).distance_to(p) < 5.0:
				on_road += 1
		if absf(p.x) < 3.0 and p.y > 15.0 and p.y < 92.0:
			on_road += 1
	_check("no trees on the roads or the forest path (%d)" % on_road, on_road == 0)


func _walking() -> void:
	_stage(Clock.Stage.MORNING)
	Clock.day = 2
	_refresh_doors()
	# Walk in through each front door.
	for b: String in ["MagicBurger", "MysticalEast", "Tavern", "JobCenter"]:
		var node: Node3D = _town.get_node(b)
		var inside := await _walk_in(node, 2.5)
		_check("walks into %s" % b, inside)
	var g: Node3D = _town.get_node("NorthWestRoad/Globbys")
	_check("walks into Globby's", await _walk_in(g, 2.5))
	# Up the Tavern stairs, then into Room 1.
	var tavern: Node3D = _town.get_node("Tavern")
	await _place(tavern.to_global(Vector3(-6.95, 0.3, 6.0)), tavern.rotation.y)
	await _hold(["move_forward"], 3.0)
	_check("climbs the Tavern stairs (y %.2f)" % _player.global_position.y, _player.global_position.y > 3.5)
	await _place(tavern.to_global(Vector3(-4.85, 3.8, 0.0)), tavern.rotation.y)
	await _hold(["move_forward"], 1.6)
	var l := tavern.to_local(_player.global_position)
	_check("walks into Room 1 (z %.2f)" % l.z, l.z < -3.4 and _player.global_position.y > 3.5)
	# Up the starting hill.
	await _place(Vector3(0, 0.3, 86), 0.0)
	_player.rotation.y = PI  # face south
	await _hold(["move_forward"], 5.0)
	_check("walks up the starting hill (y %.2f)" % _player.global_position.y, _player.global_position.y > 4.5)


func _job_center_door() -> void:
	var jc: Node3D = _town.get_node("JobCenter")
	var door: VenueDoor = jc.get_node("Door")
	await _place(Vector3(30, 0.3, -30), 0.0)
	Clock.day = 1
	_stage(Clock.Stage.MORNING)
	door.refresh()
	_check("Job Center: shut on day 1", door.is_shut)
	_check("  it says Closed", door.can_interact(_player))
	var out := await _walk_in(jc, 2.5)
	_check("  you can't walk in", not out)
	Clock.day = 2
	door.refresh()
	_check("Job Center: open on day 2 in the Morning", not door.is_shut)
	# You're inside when it closes for the night: it stays open until you leave.
	await _walk_in(jc, 2.5)
	_stage(Clock.Stage.NIGHT)
	door.refresh()
	_check("  doesn't shut with you inside", not door.is_shut)
	await _place(Vector3(30, 0.3, -30), 0.0)
	await _frames(2)
	door.refresh()
	_check("  shut at Night once you're out", door.is_shut)
	_stage(Clock.Stage.MORNING)


func _debug_places() -> void:
	var menu := _player.get_node("DebugMenu")
	menu._fill_places()
	await _frames(1)
	var buttons: Array = menu._places.get_children()
	_check("debug menu: a button per town place, plus the road's loaded places (%d)" % buttons.size(), buttons.size() >= PLACES.size())
	for b: Button in buttons:
		if b.text == "Horse breeder":
			b.pressed.emit()
	await _frames(5)
	_check("  teleports you to the horse breeder", _player.global_position.distance_to(Vector3(100, 0, -30)) < 2.0)


## Puts the player 5 m in front of the building's door, facing in, and walks forward.
func _walk_in(b: Node3D, seconds: float) -> bool:
	var front := b.to_global(Vector3(0, 0, 0)) + b.global_basis.z * (_half(b).y + 5.0)
	await _place(front + Vector3.UP * 0.3, b.global_rotation.y)
	await _hold(["move_forward"], seconds)
	var l := b.to_local(_player.global_position)
	var h := _half(b)
	return absf(l.x) < h.x and absf(l.z) < h.y


func _half(b: Node3D) -> Vector2:
	var door := b.get_node_or_null("Door") as VenueDoor
	if door:
		return door.building_size * 0.5
	return {"MagicBurger": Vector2(7, 5), "MysticalEast": Vector2(5, 4), "Tavern": Vector2(8, 7)}[b.name]


func _refresh_doors() -> void:
	for d: VenueDoor in _town.find_children("*", "VenueDoor", true, false):
		d.refresh()


static func Smalltowne_dir(a: float) -> Vector3:
	var r := deg_to_rad(a)
	return Vector3(sin(r), 0, -cos(r))


func _stage(s: Clock.Stage) -> void:
	Clock.stage = s
	Clock.stage_time = Clock.STAGE_LENGTH * 0.5


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.exclude = _exclude
	return _town.get_world_3d().direct_space_state.intersect_ray(q)


func _place(pos: Vector3, rot_y: float) -> void:
	for a: String in ["move_forward", "sprint", "crouch", "jump"]:
		Input.action_release(a)
	_player.global_position = pos
	_player.rotation = Vector3(0, rot_y, 0)
	_player.velocity = Vector3.ZERO
	await _frames(3)


func _hold(actions: Array, seconds: float) -> void:
	for a: String in actions:
		Input.action_press(a)
	for i in int(seconds * 60.0):
		await get_tree().physics_frame
	for a: String in actions:
		Input.action_release(a)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
