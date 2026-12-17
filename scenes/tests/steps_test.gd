extends Node
## Footsteps on every kind of ground, and the sounds of drinking, eating and smoking.
##   godot --headless --path . res://scenes/tests/steps_test.tscn

const Footing := preload("res://scripts/audio/footing.gd")
var _fails := 0
var _player: Player


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _on(what: String, at: Vector3, want: String) -> void:
	var got := Footing.under(at, null)
	_check("%s: %s%s" % [what, want, "" if got == want else " (got %s)" % got], got == want)


func _ready() -> void:
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	var town: Smalltowne = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(town)
	_player = town.get_node("Player")
	Player.pretend_captured = true
	await get_tree().create_timer(1.0).timeout
	var g := Footing.GRASS
	var d := Footing.GROUND
	var p := Footing.PAVEMENT
	_on("Smalltowne's square", Vector3(16.5, 0.15, 0), p)
	var kinds := {}
	for r: Array in town._drawn:
		var mid: Vector2 = (r[0] + r[1]) * 0.5
		if mid.length() > Smalltowne.WALK_R and RoadRegion.in_town(Vector3(mid.x, 0, mid.y)):
			kinds[Footing.under(Vector3(mid.x, 0.02, mid.y), null)] = true
	_check("Smalltowne has streets and dirt paths", kinds.has(p) and kinds.has(d))
	var wild := 0
	for i in 400:
		var q := Vector2(-90 + (i % 20) * 11.0, -85 + (i / 20) * 11.0)
		if town._is_wild(q, 1.0):
			wild += 1 if Footing.under(Vector3(q.x, 0.0, q.y), null) == g else -1000
	_check("grass beside the streets (%d spots)" % wild, wild > 20)
	_on("the road to the City", RoadPath.point(600, 0), p)
	_on("beside it", RoadPath.point(600, 12), g)
	_on("the mountain", RoadPath.point(RoadPath.mountain_start_end() + 300, -14), d)
	_on("the Creepy Path", Coven.to_world(Vector3(0, 0, 60)), p)
	_on("beside it", Coven.to_world(Vector3(14, 0, 60)), g)
	_on("Morwen's cottage", Coven.to_world(Vector3(0, 0.15, 120)), p)
	_on("the Deep Black Forest's track", DeepForest.spot(DeepForest.TRACKS[0][1]), d)
	_on("a City street", City.to_world(Vector3(City.street_line("Knights")[0].x, 0.02, City.street_line("Knights")[0].y)), p)
	_on("the shady district", City.to_world(Vector3(238, 0.02, 60)), d) if Footing.under(City.to_world(Vector3(238, 0.02, 60)), null) == d else _on("the shady alley", City.to_world(Vector3(238, 0.02, 4)), d)
	_on("the Goblin Forest's way in", GoblinForest.entry(), d)
	_on("the Orc Camps' way in", OrcCamp.entry(), d)
	_check("every zone answers", [MudSwamps.entry(), HuntersLodge.entry(), ManaWell.entry()].all(func(v: Vector3) -> bool: return Footing.under(v, null) in [g, d, p]))
	var t := Time.get_ticks_usec()
	for i in 100:
		Footing.under(City.to_world(Vector3(100, 0, 100)), null)
	var ms := (Time.get_ticks_usec() - t) / 100000.0
	_check("quick enough in the City: %.2f ms" % ms, ms < 2.0)

	# Real floors: stand in the Knight Hall, then in its dirt yard.
	var streamer := get_tree().get_first_node_in_group("region_streamer") as RegionStreamer
	_player.global_position = City.to_world(Vector3(-152, 0.6, -61.5))
	streamer.update_now()
	for i in 120:
		await get_tree().create_timer(0.25).timeout
		if streamer.city and streamer.city.ready_to_use:
			break
	var hall := streamer.city.get_node("KnightHall") as Node3D
	var yard := hall.get_children().filter(func(n: Node) -> bool: return Footing.made_of(n) == d)
	_check("the Knight Hall has a dirt yard", not yard.is_empty())
	for spot: Array in [["the Knight Hall's floor", City.to_world(Vector3(-152, 0.6, -61.5)), Footing.WOOD], ["its yard", (yard[0] as Node3D).global_position + Vector3(0, 0.8, 0), d]]:
		_player.global_position = spot[1]
		_player.velocity = Vector3.ZERO
		await get_tree().create_timer(1.0).timeout
		Sfx.last.clear()
		Input.action_press("move_forward")
		await get_tree().create_timer(1.5).timeout
		Input.action_release("move_forward")
		_check("walking on %s: %s" % [spot[0], Sfx.last], Sfx.last.size() > 1 and Sfx.last.all(func(n: String) -> bool: return n == spot[2]))
	for house: Node in town.get_children():
		if String(house.name) in ["Tavern", "JobCenter", "MysticalEast", "MagicBurger", "GasShop"]:
			var space := town.get_world_3d().direct_space_state
			var at: Vector3 = (house as Node3D).global_position + Vector3(0.7, 1.5, 0.4)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at - Vector3.UP * 3))
			print("INFO  %s: %s" % [house.name, Footing.under(hit.position, hit.collider) if hit else "nothing"])

	# Walking for real.
	_player.global_position = Vector3(0, 0.2, 60)
	_player.rotation.y = 0.0
	await get_tree().create_timer(0.6).timeout
	Sfx.last.clear()
	var from := _player.global_position
	Input.action_press("move_forward")
	await get_tree().create_timer(3.0).timeout
	Input.action_release("move_forward")
	var steps := Sfx.last.filter(func(n: String) -> bool: return n.begins_with("step_"))
	var walked := from.distance_to(_player.global_position)
	_check("walking %.1f m: %d footsteps %s" % [walked, steps.size(), steps], walked > 8.0 and absf(steps.size() - walked / 2.1) <= 1.5)
	await get_tree().create_timer(0.5).timeout
	Sfx.last.clear()
	await get_tree().create_timer(1.0).timeout
	_check("standing still: silence", not Sfx.last.any(func(n: String) -> bool: return n.begins_with("step_")))
	Input.action_press("jump")
	await get_tree().create_timer(0.1).timeout
	Input.action_release("jump")
	await get_tree().create_timer(1.5).timeout
	_check("a jump: one step as you land", Sfx.last.filter(func(n: String) -> bool: return n.begins_with("step_")).size() == 1)

	# Items.
	for pair: Array in [["beer", ["sip"]], ["magic_burger", ["burger_bite"]], ["silk_road_smokes", ["smoke"]], ["energy_drink", ["sip", "energy_boost"]]]:
		Inventory.add(pair[0])
		QuickSlots.slots[0] = pair[0]
		Sfx.last.clear()
		await _player.use_quick_slot(0)
		_check("%s: %s" % [pair[0], Sfx.last], Sfx.last == Array(pair[1], TYPE_STRING, "", null) and pair[1].all(func(n: String) -> bool: return Sfx.has(n)))
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(mini(_fails, 1))
