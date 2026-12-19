extends Node
## Automated test for the changes after the Milestone 3 playtest (GDD §23): stealing moving cars, your
## own car at a workshop, driving into Globby's, the City's girls, Witches and flirting, forest
## animals, Frenzy on them, and the Wizard's side quests with their spells.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/feedback_test.tscn
## Windowed with "-- <folder>" it takes pictures too.

var _fails := 0
var _town: Node3D
var _player: Player
var _streamer: RegionStreamer
var _car: Car
var _talk: TalkUI
var _dir := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	for f: String in StoryDirector.STORY_FLAGS:
		GameState.flags.erase(f)
	GameState.set_flag("made_character", true)
	GameState.set_flag("has_car_keys", true)
	GameState.set_flag("beat", 16)
	GameState.player_class = GameState.PlayerClass.WIZARD
	Relationships.from_save_data({})
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Wildlife.enabled = false
	add_child(preload("res://scenes/tests/auto_talk.gd").new())
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	_car = _town.get_node("StarterCar")
	_talk = _player.get_node("TalkUI")
	Player.pretend_captured = true
	await _frames(30)
	await _garage()
	await _hijack()
	await _animals()
	await _tower()
	await _monks()
	await _nedward()
	await _city_people()
	_becoming_a_woman()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


# --- Cars ------------------------------------------------------------------------------------------

func _garage() -> void:
	var g: Node3D = _town.get_node("NorthWestRoad/Globbys")
	var bench: WorkshopBench = g.get_node("WorkshopBench")
	for side: float in [0.0, 1.4, -1.4]:
		_car.place(g.to_global(Vector3(side, 0.5, 13.0)), g.global_rotation.y + PI)
		_player.global_position = _car.exit_position()
		await _frames(20)
		_player.enter_car(_car)
		Input.action_press("move_forward", 0.5)
		await _until(func() -> bool: return g.to_local(_car.global_position).z < 1.5, 6.0)
		Input.action_release("move_forward")
		_check("drive into Globby's, %.1f m off centre (z %.1f)" % [side, g.to_local(_car.global_position).z], g.to_local(_car.global_position).z < 1.6)
		_car.linear_velocity = Vector3.ZERO
		await _frames(30)
		if side == 0.0:
			await _shot("feedback_garage")
		Input.action_press("move_back")
		await _until(func() -> bool: return g.to_local(_car.global_position).z > 9.0, 8.0)
		Input.action_release("move_back")
		_check("  and back out (z %.1f)" % g.to_local(_car.global_position).z, g.to_local(_car.global_position).z > 8.5)
		_car.linear_velocity = Vector3.ZERO
		_player.exit_car()
		await _frames(5)
	_car.repair()
	_car.place(Vector3(0, 0.6, 60), 0.0)
	_player.global_position = bench.global_position + bench.global_basis.z * 2.0 + Vector3.UP * 0.2
	await _frames(10)
	_car.take_damage(50.0)
	bench.interact(_player)
	var ui := _player.get_node_or_null("WorkshopUI") as WorkshopUI
	_check("your car's far away: the stand can bring it", ui != null and ui.visible and bench.can_bring())
	ui.bring_car()
	PlayerStats.money = 1000
	_check("  there it is", _car.global_position.distance_to(bench.global_position) < RepairBay.CAR_RANGE)
	_check("  repair it", ui.buy_repair() and _car.health >= 100.0 and PlayerStats.money < 1000)
	await _shot("feedback_workshop")
	ui.close()
	await _frames(60)
	_check("  standing on its wheels (y %.2f)" % _car.global_position.y, _car.global_basis.y.y > 0.95 and absf(_car.global_position.y) < 1.2)
	_check("Globby stops at engine 3, the City at 5", Car.upgrade_max("engine", "globbys") == 3 and Car.upgrade_max("engine", "workshop") == 5 and Car.upgrade_max("tank", "workshop") == 3)
	_car.upgrades["engine"] = 3
	_check("  levels 4 and 5: 240 and 300", _car.upgrade_price("engine", "globbys") == 0 and _car.upgrade_price("engine", "workshop") == 240)
	_car.upgrades.clear()


func _hijack() -> void:
	var s := RoadPath.length() * 0.5
	_town.get_node("Traffic").set_physics_process(false)
	await _go(RoadPath.point(s, 3.0) + Vector3(0, 0.5, 0))
	for i in 3:
		var t := TrafficCar.new()
		t.curve = RoadPath.curve()
		t.at = s - 30.0
		t.to = RoadPath.length()
		t.mood = NPC.Resolve.COWARDLY if i % 2 == 0 else NPC.Resolve.ASSERTIVE
		_town.add_child(t)
		_player.global_position = RoadPath.point(s, 2.0) + Vector3(0, 0.3, 0)
		await _until(func() -> bool: return t.speed < 0.1 and t.at > s - 20.0, 12.0)
		var color := t.paint
		# Walk up to its door.
		_player.global_position = t.global_transform * Vector3(1.9, 0.3, 0.3)
		await _frames(5)
		_look(t.global_position + Vector3.UP * 0.8)
		await _frames(5)
		if i == 0:
			_check("look at a car that stopped: E steals it", _player._looked_at == t and t.can_interact(_player))
		t.interact(_player)
		await _frames(10)
		if i == 0:
			_check("  breaking in takes a moment", _player.car == null and t.held)
		await _frames(int(Car.STEAL_TIME * 60.0) + 10)
		var c := _player.car
		_check("stolen on the road: you're driving it, same paint", c != null and c.stolen and c.is_yours() and c.paint.is_equal_approx(color))
		if i == 0:
			_check("  the driver's out on the road", get_tree().get_nodes_in_group("thrown_out").size() == 1)
			Input.action_press("move_forward")
			await _frames(180)
			Input.action_release("move_forward")
			_check("  it drives (%.1f m/s)" % c.linear_velocity.length(), c.linear_velocity.length() > 4.0)
			c.linear_velocity = Vector3.ZERO
		_player.exit_car()
		c.place(RoadPath.point(s + 20.0 + i * 8.0, 6.0) + Vector3.UP * 0.5, 0.0)
		await _frames(5)
	_check("only the last two stay (%d)" % _taken().size(), _taken().size() == 2)
	# Saved, gone, and back.
	var names := _taken().map(func(c: Car) -> String: return c.name)
	var world: Dictionary = JSON.parse_string(JSON.stringify(SaveSystem._world_data(_player)))
	for c: Car in _taken():
		c.free()
	SaveSystem.pending_world = world
	SaveSystem.just_loaded = true
	SaveSystem.apply_world(_town)
	SaveSystem.just_loaded = false
	await _frames(5)
	_check("a save brings them back", _taken().map(func(c: Car) -> String: return c.name) == names)
	for c: Car in _taken():
		c.queue_free()


func _taken() -> Array:
	return get_tree().get_nodes_in_group("taken_cars").filter(func(c: Car) -> bool: return not c.is_queued_for_deletion())


# --- Animals ---------------------------------------------------------------------------------------

func _animals() -> void:
	var s := RoadPath.forest_end() * 0.5
	await _go(RoadPath.point(s, 0.0) + Vector3(0, 0.5, 0))
	var wild: Wildlife = _town.get_node("Wildlife")
	Wildlife.enabled = true
	await _frames(2400)
	var all := _wild()
	var wolves := all.filter(func(a: NPC) -> bool: return a.creature == "wolf").size()
	_check("the forest has boars (%d) and a few wolves (%d)" % [all.size() - wolves, wolves], all.size() - wolves >= 2 and wolves >= 1 and wolves <= Wildlife.WOLVES)
	_check("  standing on the ground", all.all(func(a: NPC) -> bool: return absf(a.global_position.y - RoadRegion.height_at(a.global_position)) < 1.2))
	Wildlife.enabled = false
	await _frames(90)
	_check("  (cleared)", _wild().is_empty())
	PlayerStats.refill()
	var boar := wild.spawn("boar", RoadPath.point(s + 6.0, 0.0))
	boar.remove_from_group("wildlife")  # this test looks after it
	await _frames(120)
	_check("a boar leaves you alone", PlayerStats.health >= PlayerStats.max_health and boar.state == NPC.State.IDLE)
	_look(boar.global_position + Vector3.UP * 0.6)
	await _shot("feedback_boar")
	boar.take_hit(Hit.make(5.0, Vector3.ZERO, _player, "fists"))
	await _until(func() -> bool: return PlayerStats.health < PlayerStats.max_health, 8.0)
	_check("  until you hit it", PlayerStats.health < PlayerStats.max_health)
	boar.free()
	PlayerStats.refill()
	var wolf := wild.spawn("wolf", RoadPath.point(s + 12.0, 0.0))
	wolf.remove_from_group("wildlife")
	await _frames(5)
	_look(wolf.global_position + Vector3.UP * 0.6)
	await _shot("feedback_wolf")
	await _until(func() -> bool: return PlayerStats.health < PlayerStats.max_health, 8.0)
	_check("a wolf comes for you", PlayerStats.health < PlayerStats.max_health)
	# Frenzy on animals and enemies.
	_player.global_position = RoadPath.point(s - 25.0, 0.0) + Vector3(0, 0.5, 0)
	var other := wild.spawn("boar", wolf.global_position + Vector3(2.0, 0, 0))
	other.remove_from_group("wildlife")
	var goblin := People.goblin()
	_town.add_child(goblin)
	goblin.global_position = wolf.global_position + Vector3(-12.0, 0.3, 0)
	var spider := People.spider()
	_check("Frenzy works on a wolf, a goblin and a spider", wolf.can_be_frenzied() and goblin.can_be_frenzied() and spider.can_be_frenzied())
	spider.free()
	_check("  the sacrificial blade still doesn't on animals", not wolf.can_be_sacrificed())
	wolf.frenzy(20.0)
	await _until(func() -> bool: return other.health < other.max_health, 10.0)
	_check("  the wolf attacks the boar next to it", other.health < other.max_health)
	for n: NPC in [wolf, other, goblin]:
		n.free()


func _wild() -> Array:
	return get_tree().get_nodes_in_group("wildlife").filter(func(a: Node) -> bool: return not a.is_queued_for_deletion())


# --- The Wizard's side quests ------------------------------------------------------------------------

func _tower() -> void:
	_player.combat.set_cycle(["fists"])
	_check("no side quests before the lessons", QuestManager.side_lines.is_empty())
	Training.open("archibald")
	Training.complete("archibald", "teleportation")
	var base := RoadRegion.spot_frame(RoadRegion.tower_s(), RoadRegion.TOWER_U)
	await _go(base * Vector3(RoadRegion.TOWER_SIDE + 1.0, 0.4, RoadRegion.TOWER_SIDE + 3.0))
	await _frames(60)
	_check("after Teleportation: the Tower, with a blue marker", QuestManager.side_lines.size() == 1 and QuestManager.side_lines[0].begins_with("The Tower of Bazel") \
		and "side" in QuestManager.markers().map(func(m: Dictionary) -> String: return m.kind))
	_check("  on the tracker", _tracker().side_text() == "Take the scroll at the top")
	if _dir != "":
		var back := _player.global_position
		_player.global_position = RoadPath.point(RoadRegion.tower_s() - 34.0, 2.0) + Vector3(0, 0.5, 0)
		await _frames(5)
		_look(base * Vector3(0, 11.0, 0))
		await _shot("feedback_tower")
		_player.global_position = back
	# Walk up every ramp.
	Input.action_press("move_forward")
	var c := RoadRegion.TOWER_SIDE + 1.1
	for i in RoadRegion.TOWER_LOOPS:
		await _walk_to(base * (Basis(Vector3.UP, i * PI * 0.5) * Vector3(c, (i + 1) * RoadRegion.TOWER_RISE, -c)))
	var top := RoadRegion.tower_top()
	await _walk_to(base * Vector3(c, top, 2.8))
	await _walk_to(base * Vector3(1.6, top, 1.2))
	Input.action_release("move_forward")
	var local := base.affine_inverse() * _player.global_position
	_check("you can walk up to the top (%.1f of %.0f m)" % [local.y, top], local.y > top - 0.5 and absf(local.x) < 4.0)
	var scroll := _quests().scroll
	_look(scroll.global_position)
	await _frames(10)
	_check("  the scroll is in reach", _player._looked_at == scroll)
	await _shot("feedback_scroll")
	scroll.interact(_player)
	_check("the scroll teaches Blink", GameState.get_flag("sq_tower_done") and "blink" in _player.combat.available_weapons())
	await _frames(40)
	_check("  that quest is done", QuestManager.side_lines.is_empty())
	var combat := _player.combat
	combat.set_cycle(["blink"])
	combat.set_weapon("blink")
	PlayerStats.refill()
	_player.global_position = RoadPath.point(RoadRegion.tower_s(), 0.0) + Vector3(0, 0.4, 0)
	await _frames(20)
	var to := RoadPath.point(RoadRegion.tower_s() + 14.0, 0.0)
	_look(to)
	await _frames(3)
	var mana := PlayerStats.mana
	combat.attack()
	await _frames(20)
	_check("Blink puts you where you aim (%.1f m off), for Mana" % _player.global_position.distance_to(to), _player.global_position.distance_to(to) < 1.6 and PlayerStats.mana < mana and _player.is_on_floor())


func _walk_to(at: Vector3) -> void:
	for t in 600:
		var d := at - _player.global_position
		if Vector2(d.x, d.z).length() < 0.5:
			return
		_player.rotation.y = atan2(-d.x, -d.z)
		await get_tree().physics_frame


func _monks() -> void:
	Training.complete("archibald", "conjuration")
	var q := _quests()
	var road := RoadPath.centre(RoadRegion.monks_s())
	await _go(WizardQuests.abbot_at() + (road - WizardQuests.abbot_at()).normalized() * 2.5 + Vector3.UP * 0.4)
	await _frames(60)
	_check("the Thunder Monks: an Abbot and three gongs", is_instance_valid(q.abbot) and q.gongs.size() == 3)
	_check("  you stand in their yard (y off %.2f)" % (_player.global_position.y - road.y), _player.is_on_floor() and absf(_player.global_position.y - road.y) < 0.5)
	if _dir != "":
		var back := _player.global_position
		_player.global_position = RoadPath.point(RoadRegion.monks_s() - 14.0, 2.0) + Vector3(0, 0.5, 0)
		await _frames(5)
		_look(WizardQuests.monks_frame() * Vector3(-3, 2, 0))
		await _shot("feedback_monks")
		_player.global_position = back
	_check("  to the Abbot", q.abbot.dialogue_cue == "start")
	_talk.talk_to(q.abbot)
	await _finish_talk()
	_check("  he explains the gongs", GameState.get_flag("sq_monks_met"))
	q.gongs[0].interact(_player)
	q.gongs[1].interact(_player)
	await _frames(60 * 16)
	_check("two gongs, then too slow", q.rung.is_empty() and not GameState.get_flag("sq_monks_done"))
	# For real: walking from one to the next.
	Buffs.clear()
	PlayerStats.refill()
	_player.global_position = WizardQuests.monks_frame() * (RoadRegion.GONGS[2] + Vector3(-1.0, 0.4, 1.2))
	await _frames(10)
	Input.action_press("move_forward")
	for i: int in [2, 0, 1]:
		await _walk_to(WizardQuests.monks_frame() * (RoadRegion.GONGS[i] + Vector3(1.2, 0, -1.2 if i == 1 else 1.2)))
		q.gongs[i].interact(_player)
	Input.action_release("move_forward")
	_check("walking is fast enough: Lightning", GameState.get_flag("sq_monks_done") and "lightning" in _player.combat.available_weapons())
	var s := RoadRegion.monks_s() + 40.0
	await _go(RoadPath.point(s - 12.0, 0.0) + Vector3.UP * 0.5)
	var foes: Array[NPC] = []
	for i in 3:
		var o := People.orc()
		_town.add_child(o)
		o.global_position = RoadPath.point(s, (i - 1) * 1.8) + Vector3.UP * 0.2
		o.set_physics_process(false)
		foes.append(o)
	await _frames(5)
	_player.combat.set_cycle(["lightning"])
	_player.combat.set_weapon("lightning")
	PlayerStats.refill()
	_look(foes[1].global_position + Vector3.UP * 1.1)
	await _frames(3)
	_player.combat._cooldown = 0.0
	_player.combat.attack()
	await _frames(1)
	await _shot("feedback_lightning")
	_check("Lightning hits one and jumps to the others", foes.all(func(o: NPC) -> bool: return o.health < o.max_health))
	for o in foes:
		o.free()


func _nedward() -> void:
	Training.complete("archibald", "divination")
	GameState.set_flag("spell_divination")
	var q := _quests()
	var s := RoadRegion.nedward_s()
	var at := WizardQuests.nedward_at()
	_check("Nedward lives outside the City", not City.contains(at))
	await _go(at + (RoadPath.centre(s) - at).normalized() * 2.5 + Vector3.UP * 0.4)
	await _frames(60)
	_check("  at his hut, on the ground", is_instance_valid(q.nedward) and _player.is_on_floor() and q.nedward.global_position.distance_to(at) < 1.0)
	_look(q.nedward.global_position + Vector3.UP * 1.5)
	await _shot("feedback_nedward")
	_talk.talk_to(q.nedward)
	await _finish_talk()
	_check("  read three minds for him", GameState.get_flag("sq_ned_met"))
	var people: Array[NPC] = []
	for i in 3:
		var n := People.townsperson(700 + i)
		n.resolve = NPC.Resolve.COWARDLY
		_town.add_child(n)
		n.global_position = _player.global_position + Vector3(0, 0.2, 0) + RoadPath.forward(s) * -5.0 + RoadPath.right(s) * (i - 1) * 2.5
		people.append(n)
	_player.combat.set_cycle(["divination"])
	_player.combat.set_weapon("divination")
	PlayerStats.refill()
	await _frames(20)
	_player.combat.spells.start_divining()
	for n in people:
		_look(n.global_position + Vector3.UP * 1.2)
		await _frames(20)
	_player.combat.spells.stop_divining()
	_check("  three minds read in one go (%d)" % WizardQuests.minds().size(), WizardQuests.minds().size() == 3)
	await _frames(40)
	_talk.talk_to(q.nedward)
	await _finish_talk()
	await _frames(5)
	_check("he teaches See Through", GameState.get_flag("spell_see_through"))
	var wall := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6, 5, 6)
	col.shape = shape
	wall.add_child(col)
	var hidden := People.townsperson(720)
	_town.add_child(hidden)
	hidden.global_position = people[1].global_position + RoadPath.forward(s) * -9.0
	_town.add_child(wall)
	wall.global_position = people[1].global_position + RoadPath.forward(s) * -3.0
	for n in people:
		n.free()
	PlayerStats.refill()
	await _frames(5)
	_look(hidden.global_position + Vector3.UP * 1.2)
	_player.combat.spells.start_divining()
	await _frames(15)
	_check("  through a wall, underwear and all", _player.combat.spells.reading == hidden and "Underwear" in _player.combat.spells.divination_shown())
	_player.combat.spells.stop_divining()
	hidden.free()
	wall.free()


# --- The City's people --------------------------------------------------------------------------------

func _city_people() -> void:
	await _go(City.to_world(City.place("City") + Vector3(0, 0.7, 0)))
	await _until(func() -> bool: return _streamer.city != null and _streamer.city.ready_to_use, 60.0)
	await _frames(60)
	var city := _streamer.city
	var girls := city.girls
	_check("12 girls you can date in the City", girls.people.size() == 12)
	var types := {}
	var npcs := 0
	var talkers := 0
	for n: Node in get_tree().get_nodes_in_group("npcs"):
		if city.is_ancestor_of(n):
			npcs += 1
			talkers += 1 if (n as NPC).dialogue != null else 0
	print("      City people: %d, with a conversation: %d" % [npcs, talkers])
	var space := _player.get_world_3d().direct_space_state
	for id: String in girls.people:
		var n: NPC = girls.people[id]
		types[Girls.type_of(id)] = int(types.get(Girls.type_of(id), 0)) + 1
		if not _free(space, n.global_position, n) or n.look.get("body", "") != "female":
			_check("%s stands somewhere free at %s" % [id, City.to_city(n.global_position).round()], false)
	_check("  three of each type", types == {"good": 3, "rough": 3, "goth": 3, "smart": 3})
	for type: String in Girls.DATES:
		for d: Dictionary in Girls.DATES[type]:
			_check("  date spot %s is free" % d.spot, _free(space, City.to_world(Girls.spot(d.spot, 1.0))))
	for id: String in Girls.CITIZENS:
		var n := get_tree().get_nodes_in_group("npcs").filter(func(x: NPC) -> bool: return x.npc_id == id)[0] as NPC
		if not _free(space, n.global_position, n):
			_check("%s stands somewhere free at %s" % [id, City.to_city(n.global_position).round()], false)
		_talk.talk_to(n)
		await _frames(3)
		_check("  %s talks" % n.display_name, _talk.is_talking() and _talk._name_label.text == n.display_name)
		await _finish_talk(2)
	await _flirt_and_date("raven")
	for id: String in ["lily", "ronnie", "edith"]:
		var n: NPC = girls.people[id]
		_player.global_position = n.global_position - n.global_basis.z * 2.0 + Vector3.UP * 0.2
		await _frames(5)
		_look(n.global_position + Vector3.UP * 1.4)
		_talk.talk_to(n)
		await _frames(3)
		_check("  %s talks" % n.display_name, _talk.is_talking() and _talk._name_label.text == n.display_name)
		await _shot("feedback_girl_" + id)
		await _finish_talk(9)


func _flirt_and_date(id: String) -> void:
	var n: NPC = _streamer.city.girls.people[id]
	Relationships.change_affection(id, 30)
	_check("  ask her out", Relationships.can_ask_out(id) and not Relationships.too_late(id))
	Relationships.ask_out(id)
	await _frames(5)
	_check("  tracker: the Potion Seller, evening", "Potion Seller" in Relationships.date_text() and QuestManager.has_date_target)
	Clock.set_stage(Clock.Stage.EVENING)
	await _frames(60)
	_check("  she's there", n.global_position.distance_to(City.to_world(Girls.spot("Potion Seller", 1.0))) < 1.0)
	_player.global_position = n.global_position - n.global_basis.z * 2.0 + Vector3.UP * 0.3
	await _until(func() -> bool: return _talk.is_talking(), 3.0)
	_check("  the date starts", _talk.is_talking())
	await _finish_talk()
	_check("  a good date: Smitten, more Affection (%d)" % Relationships.get_affection(id), Buffs.has("smitten") and Relationships.get_affection(id) >= 50 and int(Relationships.dates_done.get(id, 0)) == 1)
	Relationships.change_affection(id, 100)
	Relationships.no_ask_day.clear()
	Relationships.ask_out(id)
	Clock.set_stage(Clock.Stage.NIGHT)
	await _frames(60)
	_player.global_position = n.global_position - n.global_basis.z * 2.0 + Vector3.UP * 0.3
	await _until(func() -> bool: return _talk.is_talking(), 3.0)
	await _finish_talk()
	await _until(func() -> bool: return Clock.stage == Clock.Stage.MORNING, 6.0)
	_check("  the second one can fade to black: the next morning", Clock.stage == Clock.Stage.MORNING)
	await _frames(240)
	Clock.set_stage(Clock.Stage.MIDDAY)


## Room for a person here, and ground under them.
func _free(space: PhysicsDirectSpaceState3D, at: Vector3, but: NPC = null) -> bool:
	var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 1.0, 1)
	var shape := SphereShape3D.new()
	shape.radius = 0.35
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform.origin = at + Vector3.UP * 1.0
	if but:
		down.exclude = [but.get_rid()]
		q.exclude = [but.get_rid()]
	var solid := space.intersect_shape(q, 8).filter(func(r: Dictionary) -> bool: return r.collider is StaticBody3D)
	return not space.intersect_ray(down).is_empty() and solid.is_empty()


func _becoming_a_woman() -> void:
	Relationships.change_affection("rosie", 70)
	Relationships.make_girlfriend("rosie")
	Relationships.make_girlfriend("raven")
	GameState.player_class = GameState.PlayerClass.WITCH
	GameState.set_flag("witch_maiden")
	var said := Relationships.become_woman()
	_check("becoming a woman: Rosie breaks up with you", said.size() == 1 and said[0] == "Rosie likes guys. She broke up with you." and not Relationships.is_girlfriend("rosie") and Relationships.is_ex("rosie"))
	_check("  Raven (goth) stays", Relationships.is_girlfriend("raven"))
	var good: GirlType = load("res://data/girl_types/good.tres")
	var goth: GirlType = load("res://data/girl_types/goth.tres")
	var r := Relationships.flirt("lily", good, "witch")
	_check("the Witch flirt always works: +5", r.success and Relationships.get_affection("lily") == 5)
	Relationships.flirt("nyx", goth, "witch")
	_check("  +15 with a goth", Relationships.get_affection("nyx") == 15)
	Buffs.clear()
	var needs: Array = Relationships.unmet_needs(good, "lily")
	PlayerStats.recalculate()
	var charisma := PlayerStats.get_stat("charisma")
	for i in ceili(float(good.needs.charisma) - charisma):
		Buffs.add("silk_road_smokes")
	_check("  enough Charisma for a man isn't enough for a Witch", not needs.is_empty() and not Relationships.unmet_needs(good, "lily").is_empty())
	var data: Dictionary = JSON.parse_string(JSON.stringify(Relationships.to_save_data()))
	Relationships.from_save_data(data)
	_check("  exes are saved", Relationships.is_ex("rosie"))


# --- Helpers -----------------------------------------------------------------------------------------

func _quests() -> WizardQuests:
	return _town.find_children("WizardQuests", "", true, false)[0]


func _tracker() -> QuestTracker:
	return _player.find_children("*", "QuestTracker", true, false)[0]


func _go(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _until(func() -> bool: return _streamer.ground_ready_at(at), 40.0)
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	await _frames(40)


func _look(at: Vector3) -> void:
	var from := _player.get_viewport().get_camera_3d().global_position
	var d := at - from
	_player.rotation.y = atan2(-d.x, -d.z)
	_player._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	_player._head.rotation.x = _player._pitch


## Clicks through whatever is said, picking the first choice (or `pick`, or the last there is).
func _finish_talk(pick: int = 0) -> void:
	for i in 400:
		if not _talk.is_talking():
			return
		if _talk._choosing:
			_talk._chosen.emit(mini(pick, _talk._choices.get_child_count() - 1))
		else:
			_talk._advance.emit()
		await _frames(2)


func _shot(label: String) -> void:
	if _dir == "":
		return
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + label + ".png")


func _until(done: Callable, seconds: float) -> void:
	for i in int(seconds * 60.0):
		if done.call():
			return
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
