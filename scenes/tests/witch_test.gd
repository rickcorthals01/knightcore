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
	_check("  the marker points to the ward", await _marker_shows())
	_player.global_position = wp.bundle.global_position + Vector3(0, 0.2, 1.0)
	wp.bundle.interact(_player)
	await _frames(3)
	_check("you take the bundle", Inventory.has("swaddled_bundle"))
	# In front of her: she sees you.
	var n := wp.ward_nurse
	_player.global_position = n.global_position + n.global_basis.z * 3.0 + Vector3(0, 0.2, 0)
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
	_check("beat 16: to be continued (Dancing Hill)", QuestManager.story_title == "To be continued" and _tracker().objective_text().begins_with("To be continued"))
