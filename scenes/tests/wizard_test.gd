extends "res://scenes/tests/story_test.gd"
## Phase 26: the Wizard's path, from replying to Archibald to "The End": joining at the Wizard Guild,
## Skeenus and Roberto, the five lessons and their spells, the spell book (B) and the Wizard Mana rule.
## Runs headless:
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/wizard_test.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f: String in StoryDirector.STORY_FLAGS:
		GameState.flags.erase(f)
	GameState.set_flag("made_character", true)
	QuestManager.reset()
	StoryDirector.setup_beat(14, GameState.PlayerClass.WIZARD)
	GameState.set_flag("wg_day", 0)
	Clock.day = 2
	Clock.set_stage(Clock.Stage.MORNING)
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
	await _frames(10)
	_player.capture_mouse()
	Player.pretend_captured = true
	_spell_book()
	await _mana_rule()
	await _w_joining()
	await _w_lessons()
	StoryDirector.force_on = false
	Player.pretend_captured = false
	print("ALL PASSED" if _fails == 0 else "FAILED", ": %d failure(s)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


## The book's rules: up to 4 in the cycle, Q goes through only those, the last can't go.
func _spell_book() -> void:
	var c := _player.combat
	_check("spell book: a Wizard starts with what he knows in the cycle", c.cycle() == c.available_weapons().slice(0, 4))
	var book: SpellBook = _player.get_node("SpellBook")
	book.open()
	_check("  B opens it (and pauses)", book.visible and UIManager.is_menu_open())
	for w: String in c.cycle().duplicate():
		book.remove(w)
	_check("  the last one can't come out", c.cycle().size() == 1)
	book.add("fireball")
	_check("  add one: in the cycle", "fireball" in c.cycle() and c.cycle().size() == 2)
	c.set_cycle(["fists", "fireball", "gun", "fists", "sword"])
	_check("  never doubles, never more than 4", c.cycle().size() <= 4 and c.cycle().count("fists") == 1)
	book.close()
	c.set_weapon("fists")
	c.switch_weapon()
	_check("  Q goes through the cycle only", c.weapon in c.cycle())
	GameState.flags.erase("loadout")


## Wizards: a flirt that works charges Mana; the fade to black's buff costs 10 max Mana.
func _mana_rule() -> void:
	var girl := GirlType.new()
	girl.likes.assign(["compliment"])
	PlayerStats.mana = 0.0
	var r: Dictionary = Relationships.flirt("mana_test_girl", girl, "compliment")
	_check("Wizard flirt that works: Sparked and Mana back", r.success and Buffs.has("wizard_spark") and PlayerStats.mana > 20.0)
	Buffs.clear()
	PlayerStats.recalculate()
	var before := PlayerStats.max_mana
	Buffs.add("wizard_drained")
	PlayerStats.recalculate()
	await _frames(2)
	_check("the Wizard rule: Drained, -10 max Mana", is_equal_approx(PlayerStats.max_mana, before - 10.0))
	Buffs.clear()
	PlayerStats.recalculate()
	Relationships.affection.erase("mana_test_girl")


func _w_joining() -> void:
	var wp := _story.wizard_path
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Go to the Wizard Guild"), 4.0)
	_check("beat 14: the Wizard Guild, tomorrow morning", _tracker().objective_text() == "Go to the Wizard Guild\nTomorrow morning" and QuestManager.story_title == "The Wizard Guild")
	Clock.day += 1
	await _until(func() -> bool: return GameState.get_flag("wg_open"), 3.0)
	_player.global_position = City.to_world(City.place("Wizard Guild") + Vector3(0, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _until(func() -> bool: return wp.guild() != null and is_instance_valid(_story.wizard) and _story.wizard.get_meta("spot", "") == "arch_door", 10.0)
	_check("Archibald waits at the Guild's door", is_instance_valid(_story.wizard) and _story.wizard.global_position.distance_to(wp.spot("arch_door")[0]) < 1.0)
	_player.global_position = _story.wizard.global_position + _story.wizard.global_basis.z * 2.0 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _frames(5)
	_check("joined: an Apprentice with a Wizard Hat", GameState.get_flag("wg_joined") and Training.rank() == "Apprentice" and Inventory.has("wizard_hat"))
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Meet Skeenus"), 3.0)
	_check("tracker: meet Skeenus and Roberto", _tracker().objective_text() == "Meet Skeenus and Roberto\nThe Sanctum, upstairs" and await _marker_shows())
	for id: String in ["skeenus", "roberto"]:
		var n := wp.sanctum_person(id)
		_player.global_position = n.global_position + n.global_basis.z * 1.5 + Vector3(0, 0.3, 0)
		_talk.talk_to(n)
		await _finish_talk()
	_check("met them both", GameState.get_flag("met_skeenus") and GameState.get_flag("met_roberto"))
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Lesson: Mana"), 3.0)
	_check("lesson 1: Mana, at the range", _tracker().objective_text() == "Lesson: Mana\nThe Sanctum, upstairs")
	_check("  Archibald's at the range", _story.wizard.global_position.distance_to(wp.spot("arch_range")[0]) < 1.0)
	await _lesson_talk()
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Flirt with a girl"), 3.0)
	_check("homework: flirt with a girl", _tracker().objective_text() == "Flirt with a girl\nAny girl. It has to work.")
	Relationships.flirt_worked.emit("rosie")
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Back to Archibald"), 3.0)
	_check("  then back to Archibald", _tracker().objective_text().begins_with("Back to Archibald"))
	await _lesson_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 15, 3.0)
	_check("Mana done: beat 15", Training.has_done("archibald", "mana") and int(GameState.get_flag("beat")) == 15 and QuestManager.story_title == "Apprentice")


## Walks up to Archibald and clicks through what he says.
func _lesson_talk() -> void:
	var w := _story.wizard
	_player.global_position = w.global_position + w.global_basis.z * 2.0 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _frames(3)


func _next_day() -> void:
	await _until(func() -> bool: return _tracker().objective_text().ends_with("next one tomorrow"), 4.0)
	Clock.day += 1
	await _frames(5)


## Puts a spell in your hand (into the cycle via the book first) and aims at a point.
func _ready_spell(w: String, at: Vector3) -> void:
	var c := _player.combat
	if not w in c.cycle():
		await _until(func() -> bool: return _tracker().objective_text().contains("B: put"), 2.0)
		_check("  " + w + ": the tracker says put it in the cycle", _tracker().objective_text().contains("B: put"))
		var list: Array = c.cycle().duplicate()
		list.pop_back()
		list.append(w)
		c.set_cycle(list)
	c.set_weapon(w)
	c._cooldown = 0.0
	_aim(at)
	await _frames(2)


func _w_lessons() -> void:
	var wp := _story.wizard_path
	var c := _player.combat
	PlayerStats.refill()
	# 2: Teleportation.
	await _next_day()
	_check("lesson 2 next day: Teleportation", _tracker().objective_text().begins_with("Lesson: Teleportation"))
	await _lesson_talk()
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("Archibald teleports the book", is_instance_valid(wp.book) and wp.book.position.distance_to(WizardPath.BOOK_TO + Vector3(0, City.SANCTUM_FLOOR, 0)) < 0.1)
	await _finish_talk()
	_check("  Teleport learned", "teleport" in c.available_weapons())
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Open your spell book"), 3.0)
	_check("  he has you open the spell book", _tracker().objective_text().begins_with("Open your spell book"))
	var spell_book: SpellBook = _player.get_node("SpellBook")
	spell_book.open()
	spell_book.close()
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Teleport the book"), 3.0)
	await _ready_spell("teleport", wp.book.global_position)
	c.attack()
	await _frames(3)
	_check("  blue shot tags the book", c.spells.tagged == wp.book)
	var floor_spot := wp.guild().to_global(Vector3(-8, City.SANCTUM_FLOOR, -9.5))
	_player.global_position = wp.guild().to_global(Vector3(-4, City.SANCTUM_FLOOR + 0.1, -9.5))
	await _frames(2)
	c._cooldown = 0.0
	_aim(floor_spot)
	await _frames(2)
	var was := wp.book.global_position
	c.attack()
	await _frames(3)
	_check("  red shot sends it there", wp.book.global_position.distance_to(was) > 1.0 and wp.book.global_position.distance_to(floor_spot) < 1.5)
	await _lesson_talk()
	_check("Teleportation done", Training.has_done("archibald", "teleportation"))
	# 3: Divination.
	await _next_day()
	await _lesson_talk()
	_check("  Divination learned", "divination" in c.available_weapons())
	await _ready_spell("divination", _story.wizard.global_position + Vector3(0, 1.4, 0))
	c.attack()
	await _frames(10)
	_check("  his stats, his bag and a thought", c.spells.divination_shown().begins_with("Archibald") and "Thinking:" in c.spells.divination_shown())
	await _frames(60)
	_check("  it lasts while you hold it", c.spells.divining and c.spells.divination_shown() != "")
	c.spells.stop_divining()
	_check("  let go: gone", c.spells.divination_shown() == "")
	await _lesson_talk()
	_check("Divination done", Training.has_done("archibald", "divination"))
	# 4: Conjuration.
	await _next_day()
	await _lesson_talk()
	_check("  Fire Stream learned", "flames" in c.available_weapons())
	var dummy := wp.guild().get_node("SanctumDummy") as Node3D
	_player.global_position = dummy.global_position + (wp.spot("arch_range")[0] - dummy.global_position).normalized() * 3.5 + Vector3(0, 0.2, 0)
	await _ready_spell("flames", dummy.global_position + Vector3(0, 1.2, 0))
	var mana := PlayerStats.mana
	c.spells.start_flames()
	await _until(func() -> bool: return not _tracker().objective_text().begins_with("Fire Stream"), 5.0)
	c.spells.stop_flames()
	_check("  the Fire Stream costs Mana while you hold it", PlayerStats.mana < mana)
	await _lesson_talk()
	_check("Conjuration done", Training.has_done("archibald", "conjuration"))
	# 5: Transfiguration.
	await _next_day()
	PlayerStats.refill()
	await _lesson_talk()
	await _frames(3)
	_check("  an apple on the floor", is_instance_valid(wp.apple))
	await _ready_spell("transfigure", wp.apple.global_position)
	c.attack()
	await _frames(3)
	_check("  it's a chicken now", get_tree().get_nodes_in_group("chickens").size() >= 1 and not is_instance_valid(wp.apple) or wp.apple.is_queued_for_deletion())
	await _lesson_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 16, 3.0)
	_check("all five: rank Wizard", Training.rank() == "Wizard" and Training.mentor_finished("archibald"))
	await _frames(5)
	_check("The End", QuestManager.story_title == "The End" and _tracker().objective_text().begins_with("The End"))
