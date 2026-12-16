extends "res://scenes/tests/feedback_test.gd"
## Automated test for the Loverboy quest (GDD §26): Sable's offer, meeting him, Mind Control, the two
## women, the short pay, the check-up the next night, the fight, and the Witch Club.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/loverboy_test.tscn
## Windowed with "-- <folder>" it takes pictures too.

var _q: LoverboyQuest


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	StoryDirector.setup_beat(18, GameState.PlayerClass.WITCH)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Wildlife.enabled = false
	StoryDirector.force_on = true
	StoryDirector.step_pause = 0.0
	add_child(preload("res://scenes/tests/auto_talk.gd").new())
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	_talk = _player.get_node("TalkUI")
	Player.pretend_captured = true
	_q = _town.get_node("Story").loverboy_quest
	await _frames(30)
	await _offer()
	await _meet()
	await _women()
	await _deliver()
	await _check_up()
	await _fight()
	await _witch_club()
	StoryDirector.force_on = false
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _icon(n: NPC) -> String:
	return _town.get_node("Story").quest_icons.icon_of(n)


func _line() -> String:
	return "" if QuestManager.side_lines.is_empty() else QuestManager.side_lines[0]


func _chat(n: NPC, pick: int = 0) -> void:
	_talk.talk_to(n)
	await _frames(5)
	await _finish_talk(pick)
	await _frames(40)


func _in_club(x: float, z: float) -> Vector3:
	return _q.club().to_global(Vector3(x, City.WALK_TOP + 0.2, z))


func _offer() -> void:
	await _go(Coven.house_point(WitchCoven.AT_HOME.sable + Vector2(0, 2.0)) + Vector3.UP * 0.3)
	_check("a blue ! above Sable", _icon(_town.get_node("Story").witch_path.part2.witches.sable) == "side_new")
	await _shot("icon_sable")
	_check("the tracker says talk to Sable (%s)" % _line(), _line() == "Loverboy: talk to Sable")
	var sable: NPC = _town.get_node("Story").witch_path.part2.witches.sable
	await _chat(sable)
	_check("Sable teaches Mind Control", GameState.get_flag("lq_started") and "mind_control" in _player.combat.available_weapons())


func _meet() -> void:
	await _go(City.to_world(City.place("Gentleman's Club") + Vector3(0, 0.7, 0)))
	_check("by day: at night (%s)" % _line(), _line() == "Loverboy: meet him at night")
	Clock.set_stage(Clock.Stage.NIGHT)
	await _frames(60)
	await _go(_in_club(-8.5, -1.0))
	_check("Loverboy stands in his club", is_instance_valid(_q.loverboy) and _q.loverboy.global_position.distance_to(_player.global_position) < 4.0)
	_check("a blue ! above Loverboy", _icon(_q.loverboy) == "side_new")
	_look(_q.loverboy.global_position + Vector3.UP * 1.5)
	await _shot("loverboy_meet")
	var before: int = PlayerStats.money
	await _chat(_q.loverboy)
	_check("10 silver for coming (+%d)" % (PlayerStats.money - before), PlayerStats.money - before == 10)
	_check("  the tracker wants two women (%s)" % _line(), _line() == "Loverboy: mind control 2 women, 0/2")


## A person a few steps in front of you, out on the forecourt.
## One who's already walking the City's streets, put in front of you.
func _walker(i: int) -> NPC:
	var women: Array = []
	for s: Array in (_q.club().get_parent() as City)._strollers:
		if is_instance_valid(s[0]) and s[0].can_be_controlled() and s[0].is_woman() and not s[0].controlled:
			women.append(s[0])
	var n: NPC = women[i]
	n.resolve = NPC.Resolve.AGGRESSIVE if i == 0 else NPC.Resolve.COWARDLY
	n.trigger = "class_witch"
	n.visible = true
	n.process_mode = Node.PROCESS_MODE_INHERIT
	n.place_at(_player.global_position - _player.global_basis.z * 4.0, 0.0)
	return n


func _passer_by(i: int, woman: bool) -> NPC:
	var n := People.townsperson((201 if woman else 200) + i * 2)
	n.resolve = NPC.Resolve.AGGRESSIVE if i == 0 else NPC.Resolve.COWARDLY
	n.trigger = "class_witch"
	_q.club().get_parent().add_child(n)
	n.place_at(_player.global_position - _player.global_basis.z * 4.0, 0.0)
	return n


func _cast_at(n: NPC) -> void:
	PlayerStats.mana = PlayerStats.max_mana
	_look(n.global_position + Vector3.UP * 1.1)
	await _frames(3)
	_player.combat.spells.cast("mind_control")
	await _frames(3)


func _women() -> void:
	await _go(_in_club(0, 19))
	_player.rotation.y = _q.club().global_rotation.y + PI
	await _frames(3)
	var man := _passer_by(0, false)
	man.resolve = NPC.Resolve.COWARDLY
	await _cast_at(man)
	_check("a man can be controlled too, but doesn't count", man.controlled and LoverboyQuest.women_controlled(get_tree()).is_empty())
	await _cast_at(man)
	_check("  cast again: free", not man.controlled)
	man.queue_free()
	await _frames(2)
	var a := _walker(0)
	await _cast_at(a)
	a.global_position = _in_club(2.5, 17)
	var b := _walker(1)
	await _cast_at(b)
	_check("two women under control, even an aggressive one", a.controlled and b.controlled and a.state == NPC.State.IDLE)
	var c := _passer_by(2, true)
	b.global_position = _in_club(-2.5, 17)
	await _cast_at(c)
	_check("  not a third", not c.controlled)
	c.queue_free()
	_player.combat.spells.cast("mind_control")
	_check("  nor Loverboy", not _q.loverboy.can_be_controlled())
	# They follow you in through the door, on their own legs.
	for p: Vector2 in [Vector2(0, 13), Vector2(0, 8), Vector2(-6, 7), Vector2(-7, 0)]:
		Input.action_press("move_forward")
		await _walk_to(_in_club(p.x, p.y))
		Input.action_release("move_forward")
		await _frames(50)
	await _until(func() -> bool: return _q._women_here().size() == 2, 10.0)
	_check("they follow you into the club (%d)" % _q._women_here().size(), _q._women_here().size() == 2)
	_look(a.global_position + Vector3.UP)
	await _shot("loverboy_women")


func _deliver() -> void:
	var before: int = PlayerStats.money
	await _go(_in_club(-8.5, -1.0))
	await _until(func() -> bool: return _q._women_here().size() == 2 and _q.loverboy.dialogue_cue == "deliver", 5.0)
	await _frames(20)
	_check("a blue X: bring them in", _icon(_q.loverboy) == "side_done")
	await _chat(_q.loverboy)
	_check("thirty silver is five (+%d)" % (PlayerStats.money - before), PlayerStats.money - before == 5)
	await _frames(120)
	_check("  they stay with him", get_tree().get_nodes_in_group("controlled").is_empty() and _q.dancers.size() == 2)
	_check("  back tomorrow night (%s)" % _line(), _line() == "Loverboy: go back tomorrow night")
	var json: Variant = JSON.parse_string(JSON.stringify(GameState.get_flag("lq_women")))
	_check("  their looks survive a save", json.size() == 2 and str_to_var(json[0].look) is Dictionary and str_to_var(json[0].look).body == "female")


func _check_up() -> void:
	Clock.day += 1
	await _frames(40)
	_check("the next night (%s)" % _line(), _line() == "Loverboy: talk to the dancers")
	await _go(_in_club(-8.0, -3.5))
	_look(_q.dancers[0].global_position + Vector3.UP * 1.4)
	await _shot("loverboy_dancers")
	await _chat(_q.dancers[0])
	_check("Daisy says he hits them", GameState.get_flag("lq_checked"))


func _fight() -> void:
	await _chat(_q.loverboy)
	_check("he fights", _q.loverboy.team == "hostile" and _q.loverboy.state == NPC.State.FIGHT)
	# Run off: he's back to leaning, and you can try again.
	await _go(_in_club(0, 60))
	await _go(_in_club(-8.0, -1.0))
	_check("run away: he waits for another go", is_instance_valid(_q.loverboy) and _q.loverboy.team != "hostile" and _q.loverboy.dialogue_cue == "confront")
	await _chat(_q.loverboy)
	var before: int = PlayerStats.money
	for i in 30:
		if _q.loverboy.is_down():
			break
		_q.loverboy.take_hit(Hit.make(20.0, Vector3.ZERO, _player, "fist"))
		await _frames(5)
	await _frames(60)
	_check("beaten: his wallet's on the floor (%s)" % _line(), is_instance_valid(_q.wallet) and _line() == "Loverboy: take the wallet")
	_q.wallet.interact(_player)
	_check("  1 gold and the shades", PlayerStats.money - before == 100 and Inventory.has("blacked_out_shades"))
	var charisma := PlayerStats.get_stat("charisma")
	var corruption := PlayerStats.get_stat("corruption")
	var hat: String = Equipment.slots.get(ItemData.Slot.HEAD, "")
	Equipment.equip("blacked_out_shades")
	_check("  the shades: more Charisma, +100 Corruption (minus the hat)", PlayerStats.get_stat("charisma") >= charisma + 9.0 and PlayerStats.get_stat("corruption") >= corruption + 90.0)
	if hat != "":
		Equipment.equip(hat)


func _witch_club() -> void:
	await _frames(40)
	_check("Daisy next (%s)" % _line(), _line() == "Loverboy: talk to Daisy")
	await _until(func() -> bool: return _q.dancers[0].dialogue_cue == "dancer_free", 3.0)
	await _chat(_q.dancers[0], 1)
	while _talk.is_talking():
		await _finish_talk(1)
	await _until(func() -> bool: return LoverboyQuest.owns_club() and not _q._busy, 8.0)
	var club := _q.club()
	var names := get_tree().get_nodes_in_group("dancers").map(func(d: Node) -> String: return d.display_name)
	_check("the club is yours: statue and dancers %s" % str(names), club.has_node("LordStatue") and ["Daisy", "Fern", "Ivy", "Belladonna"].all(func(n: String) -> bool: return n in names))
	_check("  Loverboy's gone, the tracker's clear", not is_instance_valid(_q.loverboy) and _line() == "")
	Clock.set_stage(Clock.Stage.MIDDAY)
	_check("  open by day for you", OpeningHours.is_open("gentlemans_club"))
	await _go(_in_club(2.0, 2.2))
	_look(_in_club(0, -7) + Vector3.UP * 1.5)
	await _shot("loverboy_stage")
	_look(_in_club(-11.5, -1) + Vector3.UP * 1.5)
	await _shot("loverboy_statue")
	await _go(_in_club(0, 24))
	_look(_in_club(0, 12) + Vector3.UP * 2.5)
	await _shot("loverboy_front")
	# Away and back: the City builds it as the Witch Club.
	await _go(Vector3(0, 1.0, 30))
	await _frames(120)
	await _go(City.to_world(City.place("Gentleman's Club") + Vector3(0, 0.7, 0)))
	_check("come back later: still the Witch Club", _q.club().has_node("LordStatue"))
