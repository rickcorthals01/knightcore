extends "res://scenes/tests/story_test.gd"
## Phase 27: the Witch's path, part 1. The cottage down the Creepy Path and Mother Morwen's three
## questions (saying no, the fight that locks the path, saying yes), the Hospital's maternity ward
## at night (the nurse, the guards, getting away), the midnight ritual and waking up a woman.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/witch_test.tscn

var _streamer: RegionStreamer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f: String in StoryDirector.STORY_FLAGS:
		GameState.flags.erase(f)
	GameState.set_flag("made_character", true)
	QuestManager.reset()
	StoryDirector.setup_beat(13)
	for f: String in ["orb_read_unknown", "orb_replied_unknown", "witch_lead"]:
		GameState.set_flag(f)
	Clock.set_stage(Clock.Stage.EVENING)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	StoryDirector.force_on = true
	StoryDirector.step_pause = 0.0
	StoryDirector.fight_pause = 0.0
	add_child(preload("res://scenes/tests/auto_talk.gd").new())
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_talk = _player.get_node("TalkUI")
	_hud = _player.get_node("HUD")
	_story = _town.get_node("Story")
	_streamer = _town.get_tree().get_first_node_in_group("region_streamer")
	await _frames(10)
	_player.capture_mouse()
	Player.pretend_captured = true
	_creator_female()
	await _cottage()
	await _newborn()
	await _midnight()
	await _hill()
	await _frenzy()
	await _seance()
	await _summoning()
	await _second_seance()
	await _corruption()
	await _commune()
	StoryDirector.force_on = false
	Player.pretend_captured = false
	print("ALL PASSED" if _fails == 0 else "FAILED", ": %d failure(s)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _creator_female() -> void:
	var c: CharacterCreator = _player.creator
	c.open_female()
	_check("the creator on the female body: no beard rows", c.female and int(c.choice.body) == 1 and not (c._lines["beard"] as Control).visible)
	var seen := {}
	for i in 4:
		c.step("hair", 1)
		seen[int(c.choice.hair)] = true
	_check("  her four hair styles", seen.keys().all(func(h: int) -> bool: return h in CharacterCreator.FEMALE_HAIR) and seen.size() == 4)
	c.visible = false
	UIManager.close_menu(c)
	c.female = false


func _wit() -> WitchPath:
	return _story.witch_path


func _knock() -> void:
	await _until(func() -> bool: return not _wit()._busy, 5.0)
	_streamer.coven.door.interact(_player)
	await _until(func() -> bool: return _talk.is_talking(), 3.0)


func _at_door() -> void:
	_player.global_position = Coven.door_step() + Vector3(0, 0.3, 0)
	await _frames(3)


func _down() -> void:
	_streamer.coven.trapdoor.interact(_player)
	await _until(func() -> bool: return _player.global_position.y < Coven.to_world(Vector3(0, Coven.BASEMENT_Y + 1, 0)).y, 3.0)
	_player.global_position = _wit().morwen.global_position + _wit().morwen.global_basis.z * 2.0 + Vector3(0, 0.3, 0)


func _cottage() -> void:
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Reply to a message"), 4.0)
	await _until(func() -> bool: return _tracker().objective_text().ends_with("find the Coven"), 4.0)
	_check("beat 13 with the witches' lead: tracker points to the cottage", _tracker().objective_text() == "Reply to a message\nTab, or find the Coven" and await _marker_shows())
	_player.global_position = RoadPath.point(Coven.path_s(), 2.0) + Vector3(0, 0.5, 0)
	_streamer.update_now()
	await _until(func() -> bool: return _streamer.coven != null and is_instance_valid(_wit().morwen), 10.0)
	_check("the Creepy Path is open: the Coven's area loads", _streamer.coven != null and _streamer.coven.ready_to_use)
	await _at_door()
	# No, at the door: knocked out, back at the path's start.
	await _knock()
	_check("knock: Mother Morwen answers", _talk.is_talking())
	await _finish_talk([1])
	await _until(func() -> bool: return _player.global_position.distance_to(Coven.path_start()) < 2.0, 5.0)
	_check("  \"I made a mistake\": knocked out, you wake on the path", _player.global_position.distance_to(Coven.path_start()) < 2.0 and not GameState.get_flag("wc_kicked"))
	# Yes, then refuse the ritual: she fights, and beating her locks the path.
	await _at_door()
	await _knock()
	await _finish_talk([0])
	await _frames(5)
	_check("  \"I want to become a witch\": the door opens", GameState.get_flag("wc_in") and _streamer.coven.door.is_open)
	await _down()
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("in the basement she asks the rest", _talk.is_talking())
	await _finish_talk([0, 1])
	await _until(func() -> bool: return _wit().morwen.aggressive, 3.0)
	_check("  refuse the ritual: she attacks", _wit().morwen.aggressive and _wit().morwen.team == "hostile")
	_wit().morwen.take_hit(Hit.make(999.0, Vector3(0, 0, 1), _player, "fist"))
	await _until(func() -> bool: return GameState.get_flag("witch_locked"), 4.0)
	_check("  beat her: the Witch path is closed for good", GameState.get_flag("witch_locked") and not WitchPath.open())
	# (Back the way it was, to go on with the yes path.)
	for f: String in ["witch_locked", "wc_in", "wc_fight"]:
		GameState.flags.erase(f)
	_wit().morwen.queue_free()
	_streamer.coven.door.set_open(false)
	await _frames(20)
	await _at_door()
	await _knock()
	await _finish_talk([0])
	await _frames(5)
	await _down()
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk([0, 0])
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 14, 4.0)
	_check("yes to all three: you're on the Witch's path (beat 14)", GameState.player_class == GameState.PlayerClass.WITCH and int(GameState.get_flag("beat")) == 14)
	_check("  and the others are shut", not OrbUI.can_reply("archibald") and not OrbUI.can_reply("energyknight"))


func _newborn() -> void:
	var wp := _wit()
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Take a newborn"), 4.0)
	_check("beat 14: take a newborn, tonight", _tracker().objective_text() == "Take a newborn from the Hospital\nTonight, the maternity ward" and QuestManager.story_title == "The newborn")
	_player.global_position = City.hospital_point(Vector3(0, City.WALK_TOP + 0.4, 5.0))
	_streamer.update_now()
	await _until(func() -> bool: return _streamer.city != null and _streamer.city.ready_to_use, 40.0)
	await _frames(30)
	_check("  not there in the day", not is_instance_valid(wp.bundle))
	Clock.set_stage(Clock.Stage.NIGHT)
	await _until(func() -> bool: return is_instance_valid(wp.bundle) and is_instance_valid(wp.ward_nurse), 4.0)
	_check("at night: the bundle in its crib, and a nurse on her rounds", is_instance_valid(wp.bundle) and is_instance_valid(wp.ward_nurse))
	await _until(func() -> bool: return Vector2(wp.ward_nurse.velocity.x, wp.ward_nurse.velocity.z).length() > 1.0, 5.0)
	await _frames(40)
	var going := wp.ward_nurse.velocity.normalized()
	_check("  she faces the way she walks (the City is turned)", (-wp.ward_nurse.global_basis.z).dot(Vector3(going.x, 0, going.z).normalized()) > 0.8)
	_check("  the marker points to the ward", await _marker_shows())
	_player.global_position = wp.bundle.global_position + Vector3(0, 0.2, 1.0)
	wp.bundle.interact(_player)
	await _frames(3)
	_check("you take the bundle", Inventory.has("swaddled_bundle"))
	# In front of her: she sees you.
	var n := wp.ward_nurse
	_player.global_position = n.global_position - n.global_basis.z * 3.0 + Vector3(0, 0.2, 0)
	await _until(func() -> bool: return not wp._guards.is_empty(), 3.0)
	_check("the nurse spots you: three guards come", wp._guards.size() == 3 and wp._guards.all(func(g: NPC) -> bool: return g.team == "hostile" and g.aggressive))
	_player.global_position = City.hospital_point(Vector3(0, 0.6, 110.0))
	await _until(func() -> bool: return wp._guards.is_empty(), 3.0)
	_check("  get far enough away: they give up", wp._guards.is_empty() and Inventory.has("swaddled_bundle"))
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Take the bundle"), 3.0)
	_check("tracker: take it to Mother Morwen", _tracker().objective_text() == "Take the bundle to Mother Morwen\nThe cottage, down the Creepy Path" and await _marker_shows())
	_player.global_position = RoadPath.point(Coven.path_s(), 2.0) + Vector3(0, 0.5, 0)
	_streamer.update_now()
	await _until(func() -> bool: return _streamer.coven != null and is_instance_valid(wp.morwen), 10.0)
	await _at_door()
	await _knock()
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 15, 3.0)
	_check("she takes it: beat 15, back at midnight", not Inventory.has("swaddled_bundle") and int(GameState.get_flag("beat")) == 15 and QuestManager.story_title == "Midnight")


func _midnight() -> void:
	var wp := _wit()
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Back to the cottage"), 3.0)
	_check("tracker: back at midnight", _tracker().objective_text() == "Back to the cottage at midnight\nMidnight")
	await _knock()
	await _finish_talk()
	_check("  knock too early: \"Not a minute before\"", not GameState.get_flag("wc_midnight") and not _streamer.coven.door.is_open)
	Clock.set_stage(Clock.Stage.MIDNIGHT)
	await _frames(20)
	await _knock()
	await _finish_talk()
	await _frames(5)
	_check("midnight: come inside", GameState.get_flag("wc_midnight") and _streamer.coven.door.is_open)
	Equipment.equip("knight_sword") if Inventory.has("knight_sword") else null
	var had_gear := not Equipment.slots.is_empty()
	await _down()
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	var c: CharacterCreator = _player.creator
	await _until(func() -> bool: return c.visible, 6.0)
	_check("the ritual (a fade): you wake up in the creator, female", c.visible and c.female)
	c.finish()
	await _until(func() -> bool: return GameState.get_flag("wc_ritual_done"), 5.0)
	await _frames(10)
	_check("  a woman now: the female body", int(GameState.appearance.get("body", 0)) == 1)
	_check("  your old gear is gone", had_gear and Equipment.slots.is_empty())
	_check("  morning, in the cottage", Clock.stage == Clock.Stage.MORNING and Coven.contains(_player.global_position) and _player.global_position.y > Coven.to_world(Vector3.ZERO).y - 1.0)
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	_check("Mother Morwen: \"You are awake\"", _talk.is_talking())
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 16, 3.0)
	await _frames(5)
	_check("beat 16: Dancing Hill, at midnight", QuestManager.story_title == "Dancing Hill" and _tracker().objective_text() == "Dancing Hill at midnight\nMidnight" and await _marker_shows())
	_check("  rank: Maiden", Training.rank() == "Maiden")


# --- Phase 28 ----------------------------------------------------------------------------------------

func _cov() -> WitchCoven:
	return _wit().part2


## Onto the free place in the circle: gear off (E), then start (E).
func _take_place() -> void:
	var cov := _cov()
	await _until(func() -> bool: return is_instance_valid(cov.place) and cov.place.visible, 4.0)
	_player.global_position = cov.place.global_position + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _player.standing_on == cov.place, 3.0)
	_check("  your place in the circle", _player.standing_on == cov.place)
	if cov.place.undress and DancePlace.gear_on():
		cov.place.can_interact(_player)
		_check("  gear off first", cov.place.prompt == "Undress")
		cov.place.interact(_player)
		_check("  only head and weapon stay on", not DancePlace.gear_on())
	cov.place.can_interact(_player)
	cov.place.interact(_player)
	await _frames(5)
	_check("  you stay on your place", _player.rooted)


## Plays the dance: right every step, or wrong every step for the first round.
func _dance(fail_first: bool) -> void:
	var g := _cov().dance
	await _until(func() -> bool: return g.playing, 6.0)
	_check("  the dance starts", g.playing and UIManager.is_menu_open())
	if fail_first:
		while g.step < g.steps:
			if g.wanted != "":
				g.press("move_left" if g.wanted != "move_left" else "move_right")
			await _frames(1)
		await _until(func() -> bool: return g.step == 0, 3.0)
		_check("  too many wrong steps: it starts again", g.playing and g.step == 0 and g.hits == 0)
	while g.playing:
		if g.wanted != "":
			g.press(g.wanted)
		await _frames(1)
	_check("  danced", not g.visible and g.hits == g.steps)


func _sleep_at_coven() -> void:
	await _until(func() -> bool: return _tracker().objective_text() == "Go to bed\nThe Coven", 4.0)
	_check("tracker: bed, at the Coven", _tracker().objective_text() == "Go to bed\nThe Coven" and await _marker_shows())
	_player.global_position = Coven.house_point(Vector2(8.2, -2.6)) + Vector3(0, 0.3, 0)
	await _frames(20)
	var bed := _streamer.coven.bed
	bed.can_interact(_player)
	_check("  your bed there is free", bed.prompt == "Sleep")
	bed.interact(_player)
	await _until(func() -> bool: return not Sleeping.is_sleeping(), 8.0)


func _hill() -> void:
	_player.global_position = Coven.hill_point(Vector2(0, -6.0)) + Vector3(0, 0.3, 0)
	await _frames(60)
	_check("  by day the hill is empty", not _cov().gathering() and not _streamer.coven.fire.visible and not _talk.is_talking())
	_check("  you stand on top of it", _player.is_on_floor() and absf(_player.global_position.y - Coven.hill_point(Vector2.ZERO).y) < 0.6)
	_check("  the witches are at home", _cov().witches.size() == 5 and _cov().witches.values().all(func(w: NPC) -> bool: return w.get_meta("spot") == "home"))
	_player.global_position = Coven.hill_point(Vector2(0, -60.0)) - Vector3(0, Coven.HILL_H - 0.3, 0)
	Clock.set_stage(Clock.Stage.MIDNIGHT)
	await _until(func() -> bool: return _streamer.coven.fire.visible, 3.0)
	_check("midnight: the fire's lit and all six are round it", _streamer.coven.fire.visible and _wit().morwen.global_position.distance_to(Coven.hill_point(Vector2.ZERO)) < 5.0
		and _cov().witches.values().all(func(w: NPC) -> bool: return w.global_position.distance_to(Coven.hill_point(Vector2.ZERO)) < 5.0))
	var w: NPC = _cov().witches.wren
	_check("  facing the fire", (-w.global_basis.z).dot((Coven.hill_point(Vector2.ZERO) - w.global_position).normalized()) > 0.9)
	await _take_place()
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("Mother Morwen introduces you", _talk.is_talking())
	await _finish_talk()
	await _dance(true)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("the Lord's shadow on the stone", _streamer.coven.shadow.visible)
	await _finish_talk()
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _until(func() -> bool: return GameState.get_flag("wd_danced"), 4.0)
	_check("  gone again; you're a full Witch, with the hat", not _streamer.coven.shadow.visible and Training.rank() == "Witch" and Inventory.has("witch_hat"))
	_check("  dressed by the Coven; ordinary clothes won't do", Equipment.slots.get(ItemData.Slot.CHEST, "") == "coven_robe" and Equipment.why_cant_equip(Database.get_item("rag_chestpiece")) == "Corrupted gear only")
	await _sleep_at_coven()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 17, 4.0)
	_check("beat 17: Frenzy", QuestManager.story_title == "Frenzy")


func _victims() -> Array:
	return get_tree().get_nodes_in_group("npcs").filter(func(n: NPC) -> bool: return n.can_be_sacrificed() and not n.is_down() and _town.is_ancestor_of(n) and RoadRegion.in_town(n.global_position))


func _frenzy() -> void:
	var c: PlayerCombat = _player.combat
	var esm: NPC = _cov().witches.esmerelda
	await _until(func() -> bool: return esm.get_meta("spot") == "home", 4.0)
	_player.global_position = esm.global_position + Vector3(1.2, 0.3, 1.2)
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	_check("Esmerelda has a lesson for you", _talk.is_talking())
	await _finish_talk([0])
	await _until(func() -> bool: return Inventory.has("sacrificial_blade"), 3.0)
	_check("  she gives you the blade and Frenzy", "blade" in c.available_weapons() and "frenzy" in c.available_weapons())
	c.set_cycle(["blade", "frenzy", "fists"])
	c.set_weapon("blade")
	await _frames(20)
	_check("tracker: kill someone with it", _tracker().objective_text() == "Kill someone with the blade\nLeft click" and await _marker_shows())
	_check("  story people are safe", not esm.can_be_sacrificed() and not _wit().morwen.can_be_sacrificed())
	_player.global_position = StoryDirector.TOWN_EDGE + Vector3(0, 0.3, 0)
	_streamer.update_now()
	await _frames(30)
	var v: NPC = _victims()[0]
	v.resolve = NPC.Resolve.DEFENSIVE
	for i in 12:
		if not is_instance_valid(v) or v.state == NPC.State.DEAD:
			break
		PlayerStats.refill()
		_player.global_position = v.global_position + Vector3(0, 0.1, 1.2)
		var body: Vector3 = Mannequin.ragdoll_position(v._ragdoll) if v._ragdoll else v.global_position + Vector3.UP
		if v._ragdoll:
			_player.global_position = body + Vector3(0, 0.1, 0.9)
		await _frames(2)
		_aim(body)
		await _frames(2)
		await c.attack()
		await _frames(30)
	_check("the blade kills a townsperson", is_instance_valid(v) and v.state == NPC.State.DEAD)
	_check("  and it's charged", GameState.get_flag("blade_charged") and GameState.get_flag("wf_charged"))
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Cast Frenzy"), 3.0)
	_check("tracker: cast Frenzy", _tracker().objective_text().begins_with("Cast Frenzy on someone"))
	var all := _victims()
	var a: NPC = all[0]
	var b: NPC = all[1]
	a.place_at(Vector3(0, 0.1, 18), 0.0)
	b.place_at(Vector3(2.5, 0.1, 18), 0.0)
	b.resolve = NPC.Resolve.COWARDLY
	_player.global_position = Vector3(0, 0.3, 24)
	PlayerStats.refill()
	c.set_weapon("frenzy")
	await _frames(5)
	_aim(a.global_position + Vector3.UP)
	await _frames(2)
	var mana := PlayerStats.mana
	c.attack()
	await _frames(3)
	_check("Frenzy takes them: 40 Mana and the charge", a.is_frenzied() and mana - PlayerStats.mana > 35.0 and not GameState.get_flag("blade_charged"))
	var health := b.health
	await _until(func() -> bool: return b.health < health, 8.0)
	_check("  they attack whoever is nearest, not you", b.health < health and a.target != _player)
	c._cooldown = 0.0
	c.attack()
	await _frames(3)
	_check("  no second cast without another kill", not GameState.get_flag("blade_charged") and not b.is_frenzied())
	a._frenzy = 0.05
	await _frames(10)
	_check("  it wears off", not a.is_frenzied() and not a.aggressive)
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Return to Esmerelda"), 3.0)
	_check("tracker: back to Esmerelda", _tracker().objective_text() == "Return to Esmerelda\nThe Coven" and await _marker_shows())
	_player.global_position = Coven.house_point(Vector2(-3.0, 4.6)) + Vector3(0, 0.3, 0)
	_streamer.update_now()
	await _until(func() -> bool: return _talk.is_talking(), 12.0)
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 18, 4.0)
	_check("lesson done: beat 18, the séance", Training.has_done("esmerelda", "frenzy") and QuestManager.story_title == "Séance")


func _seance() -> void:
	Clock.set_stage(Clock.Stage.MIDDAY)
	await _frames(20)
	_check("tracker: this evening", _tracker().objective_text() == "Séance at Dancing Hill\nThis evening" and await _marker_shows())
	Clock.set_stage(Clock.Stage.EVENING)
	await _until(func() -> bool: return _streamer.coven.candles.visible, 3.0)
	_check("evening: candles, no bonfire", _streamer.coven.candles.visible and not _streamer.coven.fire.visible)
	await _take_place()
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _dance(false)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("  no Lord tonight", not _streamer.coven.shadow.visible)
	await _finish_talk()
	await _until(func() -> bool: return GameState.get_flag("ws_done"), 3.0)
	await _sleep_at_coven()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 19, 4.0)
	await _frames(5)
	_check("beat 19: Summoning", QuestManager.story_title == "Summoning")


# --- Phase 29 ----------------------------------------------------------------------------------------

func _talk_to_esmerelda(choices: Array = []) -> void:
	_player.global_position = Coven.house_point(Vector2(-3.0, 4.6)) + Vector3(0, 0.3, 0)
	_streamer.update_now()
	await _until(func() -> bool: return _talk.is_talking(), 12.0)
	await _finish_talk(choices)


func _summoning() -> void:
	Clock.set_stage(Clock.Stage.MORNING)
	await _talk_to_esmerelda([0])
	await _until(func() -> bool: return _tracker().objective_text() == "Get spider fangs\n0/5", 3.0)
	_check("tracker: 5 spider fangs", _tracker().objective_text() == "Get spider fangs\n0/5" and await _marker_shows())
	_player.global_position = Coven.cave_mouth() + Vector3(0, 0.3, 0)
	await _frames(10)
	_streamer.coven.get_node("CaveIn").interact(_player)
	await _until(func() -> bool: return Coven.in_cave(_player.global_position), 3.0)
	await _frames(30)
	var spiders: Array = _cov()._spiders.filter(func(s: NPC) -> bool: return s.creature == "spider")
	_check("the cave: 7 giant spiders and the Broodmother", Coven.in_cave(_player.global_position) and spiders.size() == 7 and _cov()._spiders.size() == 8)
	_check("  you can't talk to them, and they're not people", not spiders[0].can_interact(_player) and not spiders[0].can_be_sacrificed())
	# One comes for you.
	var s0: NPC = spiders[0]
	PlayerStats.refill()
	var hp := PlayerStats.health
	_player.global_position = s0.global_position + Vector3(0, 0.2, 3.0)
	await _until(func() -> bool: return PlayerStats.health < hp, 8.0)
	_check("  they bite", PlayerStats.health < hp)
	for s: NPC in spiders.slice(0, 5):
		s.take_hit(Hit.make(999.0, Vector3(0, 0, 1), _player, "fist"))
	await _frames(5)
	PlayerStats.refill()
	var fangs: Array = _streamer.coven.get_children().filter(func(k: Node) -> bool: return k is Pickup and k.item_id == "spider_fang")
	_check("  each drops a fang", fangs.size() == 5)
	for f: Pickup in fangs:
		f.interact(_player)
	# The blade on a spider: nothing before the Frenzy quest is done, a charge after it.
	for done: bool in [false, true]:
		GameState.set_flag("wf_done", done)
		GameState.flags.erase("blade_charged")
		var prey: NPC = spiders[5 if not done else 6]
		_player.combat.set_weapon("blade")
		for i in 40:
			if not is_instance_valid(prey) or prey.state == NPC.State.DEAD:
				break
			PlayerStats.refill()
			prey.health = minf(prey.health, 5.0)
			_player.global_position = prey.global_position + Vector3(0, 0.1, 1.2)
			await _frames(2)
			_aim(prey.global_position + Vector3(0, 0.4, 0))
			await _frames(2)
			await _player.combat.attack()
		_check("  blade on a spider, Frenzy quest %s: %s" % ["done" if done else "not done", "charged" if done else "no charge"],
			is_instance_valid(prey) and prey.state == NPC.State.DEAD and bool(GameState.get_flag("blade_charged")) == done)
	GameState.flags.erase("blade_charged")
	PlayerStats.refill()
	var brood: NPC = _cov()._spiders.filter(func(s: Variant) -> bool: return is_instance_valid(s) and s.creature == "broodmother")[0]
	_check("  the Broodmother is a big one", brood.max_health > 400.0)
	brood.take_hit(Hit.make(999.0, Vector3(0, 0, 1), _player, "fist"))
	await _frames(5)
	for k in _streamer.coven.get_children():
		if k is Pickup and k.item_id == "broodmother_veil":
			k.interact(_player)
	_check("  she drops her Veil, for Witches", Inventory.has("broodmother_veil") and Equipment.equip("broodmother_veil") and GameState.get_flag("brood_dead"))
	_streamer.coven.get_node("CaveOut").interact(_player)
	await _until(func() -> bool: return not Coven.in_cave(_player.global_position), 3.0)
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Return to Esmerelda"), 3.0)
	_check("out again; tracker: back to Esmerelda", _tracker().objective_text() == "Return to Esmerelda\nThe Coven")
	await _talk_to_esmerelda()
	await _until(func() -> bool: return GameState.get_flag("spell_summon"), 3.0)
	var c: PlayerCombat = _player.combat
	_check("you learn Summon Spider; she keeps the fangs", "summon" in c.available_weapons() and not Inventory.has("spider_fang"))
	# Out in the open, with a Templar about.
	_player.global_position = Coven.to_world(Vector3(0, 0.3, 40))
	await _frames(20)
	c.set_cycle(["summon", "blade", "frenzy", "fists"])
	c.set_weapon("summon")
	PlayerStats.refill()
	var mana := PlayerStats.mana
	await _frames(2)
	c.attack()
	await _frames(5)
	var pet := c.spells.minion
	_check("Summon Spider: 60 Mana, and it's yours", is_instance_valid(pet) and pet.team == "witch" and mana - PlayerStats.mana > 55.0)
	var t := People.templar()
	_town.add_child(t)
	t.place_at(_player.global_position + Vector3(6, 0.2, 0), 0.0)
	t.aggressive = false
	t.resolve = NPC.Resolve.COWARDLY
	await _until(func() -> bool: return t.health < t.max_health, 10.0)
	_check("  it attacks your enemies", t.health < t.max_health)
	var ph := pet.health
	pet.take_hit(Hit.make(20.0, Vector3.ZERO, _player, "fist"))
	_check("  you can't hurt it", pet.health == ph)
	t.queue_free()
	c.spells._minion_time = 0.05
	await _frames(10)
	_check("  gone when its time is up", not is_instance_valid(pet))
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 20, 4.0)
	_check("beat 20: another séance", QuestManager.story_title == "Séance" and not GameState.get_flag("ws_done"))


func _second_seance() -> void:
	Clock.set_stage(Clock.Stage.NIGHT)
	await _frames(20)
	await _take_place()
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	await _finish_talk()
	await _dance(false)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _until(func() -> bool: return GameState.get_flag("ws_done"), 3.0)
	await _sleep_at_coven()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 21, 4.0)
	_check("beat 21: Corruption", QuestManager.story_title == "Corruption")


## Someone to practise on, made here so the town doesn't run out.
func _someone(resolve: NPC.Resolve, body: int, at: Vector3) -> NPC:
	var n := NPC.new()
	n.display_name = "Townsman"
	n.resolve = resolve
	n.look = Looks.from_choice({"body": body, "hair": 1, "hair_color": 0, "face": 0})
	_town.add_child(n)
	n.place_at(at, 0.0)
	return n


func _stab(n: NPC) -> void:
	var c: PlayerCombat = _player.combat
	c.set_weapon("blade")
	PlayerStats.refill()
	_player.global_position = n.global_position + Vector3(0, 0.1, 1.2)
	await _frames(2)
	_aim(n.global_position + Vector3.UP)
	await _frames(2)
	c._cooldown = 0.0
	await c.attack()
	await _frames(5)


func _corruption() -> void:
	Clock.set_stage(Clock.Stage.MORNING)
	await _talk_to_esmerelda([1])
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Kill someone"), 3.0)
	_check("tracker: charge the blade first", _tracker().objective_text().begins_with("Kill someone with the blade"))
	_player.global_position = StoryDirector.TOWN_EDGE + Vector3(0, 0.3, 0)
	_streamer.update_now()
	await _frames(20)
	GameState.set_flag("blade_charged")  # (charging is tested above)
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Cast Frenzy"), 3.0)
	var v := _someone(NPC.Resolve.DEFENSIVE, 0, Vector3(0, 0.1, 18))
	await _frames(5)
	v.frenzy(20.0)
	GameState.flags.erase("blade_charged")
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Kill them"), 3.0)
	_check("tracker: kill them while they rave", _tracker().objective_text().begins_with("Kill them with the blade"))
	v.health = 5.0
	await _stab(v)
	_check("their blood corrupts the blade", GameState.get_flag("blade_corrupted") and not GameState.get_flag("blade_charged"))
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Stab someone"), 3.0)
	_check("tracker: stab someone with it", _tracker().objective_text().begins_with("Stab someone with the corrupted blade"))
	# The four true forms.
	var kinds := [[NPC.Resolve.COWARDLY, 0, "slug"], [NPC.Resolve.DEFENSIVE, 0, "demon"], [NPC.Resolve.AGGRESSIVE, 0, "leadhead"], [NPC.Resolve.COWARDLY, 1, "succubus"]]
	for k: Array in kinds:
		for old in get_tree().get_nodes_in_group("npcs"):
			if old.has_meta("foe"):
				old.queue_free()
		var n := _someone(k[0], k[1], Vector3(0, 0.1, 18))
		await _frames(5)
		GameState.set_flag("blade_corrupted")
		await _stab(n)
		_check("stab one: a %s, on your side" % k[2], n.form == k[2] and n.team == "witch" and n.is_corrupted() and not GameState.get_flag("blade_corrupted"))
		var foe := People.templar()
		foe.set_meta("foe", true)
		foe.max_health = 500.0
		_town.add_child(foe)
		foe.place_at(n.global_position + Vector3(4, 0.1, 0), 0.0)
		var stone := [false]
		await _until(func() -> bool:
				stone[0] = stone[0] or foe.is_stone()
				return foe.health < foe.max_health, 10.0)
		await _frames(3)
		stone[0] = stone[0] or foe.is_stone()
		_check("  it fights for you", foe.health < foe.max_health)
		if k[2] == "succubus":
			_check("  and turns them to stone", stone[0])
		n._corrupted = 0.05
		await _frames(10)
		_check("  then back to normal", n.form == "" and n.team == "town" and n._body.visible and not n.is_in_group("fighters"))
		foe.queue_free()
		n.queue_free()
		await _frames(5)
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Return to Esmerelda"), 3.0)
	await _talk_to_esmerelda()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 22, 4.0)
	_check("all three lessons done: beat 22", Training.mentor_finished("esmerelda") and QuestManager.story_title == "The Lord's wish")


func _commune() -> void:
	_check("tracker: the altar at midnight", _tracker().objective_text() == "The altar on Dancing Hill at midnight\nMidnight" and await _marker_shows())
	Clock.set_stage(Clock.Stage.MIDNIGHT)
	await _frames(20)
	await _take_place()
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	_check("the Lord speaks", _talk.is_talking() and _streamer.coven.shadow.visible and _streamer.coven.fire.visible)
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 23, 4.0)
	await _frames(5)
	_check("beat 23: The End", _tracker().objective_text() == "The End\nThe Witch path is done")
