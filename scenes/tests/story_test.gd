extends Node
## Plays Smalltowne's story, beats 1-11, plus the Job Center jobs and the quest tracker (Phase 11).
## Runs headless:
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/story_test.tscn
## Fights are won by hitting enemies directly (combat itself is tested in combat_test).

var _fails := 0
var _town: Node3D
var _player: Player
var _talk: TalkUI
var _story: StoryDirector
var _hud: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f: String in StoryDirector.STORY_FLAGS:
		GameState.flags.erase(f)
	GameState.set_flag("made_character", true)
	QuestManager.reset()
	Clock.day = 1
	Clock.set_stage(Clock.Stage.MORNING)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED  # time only moves when the story moves it
	NPC.block_chance = 0.0
	StoryDirector.force_on = true
	StoryDirector.chant_time = 6.0
	_check("a breather between steps: 1.5 s, and 2.5 s after a fight", is_equal_approx(StoryDirector.step_pause, 1.5) and is_equal_approx(StoryDirector.fight_pause, 2.5))
	StoryDirector.step_pause = 0.0  # the checks below look right after each step
	StoryDirector.fight_pause = 0.0
	PlayerStats.money = 0
	add_child(preload("res://scenes/tests/auto_talk.gd").new())
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_talk = _player.get_node("TalkUI")
	_hud = _player.get_node("HUD")
	_story = _town.get_node("Story")
	await _frames(10)
	_watch_markers()
	await _beat_1()
	await _beat_2()
	await _beat_3()
	await _beat_4()
	await _jobs()
	await _beat_5()
	await _beat_6()
	await _beat_7()
	await _beat_8()
	await _beat_9()
	await _beat_10()
	await _beat_11()
	await _beat_12()
	await _beat_13()
	await _beat_14()
	await _beat_15()
	await _beat_16()
	await _beat_17()
	await _beat_18()
	await _beat_19()
	await _beat_20()
	await _beat_21()
	_watching = false
	var seen := _no_marker.keys()
	seen.sort()
	_check("every objective points somewhere (none without a marker: %s)" % [seen], seen.is_empty())
	StoryDirector.force_on = false
	print("ALL PASSED" if _fails == 0 else "FAILED", ": %d failure(s)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _beat_1() -> void:
	_check("new game: beat 1", int(GameState.get_flag("beat")) == 1)
	_check("you wake on the starting hill", _player.global_position.distance_to(StoryDirector.HILL_SPAWN) < 2.0)
	_check("Fireball isn't known yet", not "fireball" in _player.combat.available_weapons())
	_check("the Templars' car isn't in town yet", not _town.has_node("StarterCar"))
	await _until(func() -> bool: return _talk.is_talking(), 10.0)
	_check("you talk to EnergyKnight", _talk.is_talking())
	await _finish_talk()
	_check("  he gives you an energy drink", Inventory.has("energy_drink"))
	_check("tracker: the race", _tracker().objective_text().begins_with("Race EnergyKnight"))
	_check("  with a marker", await _marker_shows())
	_check("  EnergyKnight runs for town", await _until(func() -> bool: return _story.ek.state == NPC.State.WALK_HOME, 3.0))
	# You sprint off... and teleport, because tests are cheaters.
	_player.global_position = StoryDirector.TOWN_EDGE + Vector3(0, 0.3, 0)
	await _frames(5)
	_check("you got there first", GameState.get_flag("b1_won_race"))
	await _until(func() -> bool: return _story.ek.state == NPC.State.IDLE, 30.0)
	_player.global_position = _story.ek.global_position + Vector3(0, 0.3, 2.0)
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	await _finish_talk()
	_check("beat 2: Smalltowne", await _until(func() -> bool: return int(GameState.get_flag("beat")) == 2, 3.0))


func _beat_2() -> void:
	await _frames(5)
	_check("tracker: meet him at the Tavern in the evening", _tracker().objective_text().contains("Tavern in the evening"))
	_check("the Job Center is closed today", not OpeningHours.is_open("job_center"))
	await _until(func() -> bool: return _story.ek.state == NPC.State.IDLE and _story.ek.global_position.distance_to(_story._tavern_spot("ek")) < 1.0, 40.0)
	_check("EnergyKnight waits at the Tavern bar", _story.ek.global_position.distance_to(_story._tavern_spot("ek")) < 1.0)
	_player.global_position = _story._tavern_spot("ek") + Vector3(0, 0.3, 0) + (_story.ek.global_basis.z * -1.5)
	await _frames(3)
	_check("too early: nothing happens yet", int(GameState.get_flag("beat")) == 2)
	_talk.talk_to(_story.ek)
	await _finish_talk([0])  # Wait for the evening
	_check("waiting skips to the evening", await _until(func() -> bool: return Clock.stage == Clock.Stage.EVENING, 5.0))
	_check("beat 3 starts in the Tavern", await _until(func() -> bool: return int(GameState.get_flag("beat")) == 3, 3.0))


func _beat_3() -> void:
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	_check("the scene at the bar", _talk.is_talking())
	await _finish_talk()
	_check("  he insults Greta", GameState.get_flag("b3_insulted"))
	await _frames(5)
	_check("the Templars' car turns up", _town.has_node("StarterCar"))
	var templars := _enemies("templar")
	_check("4 Subaru Templars", templars.size() == 4)
	await _until(func() -> bool: return templars.all(func(t: NPC) -> bool: return t.aggressive), 4.0)
	_check("  they pick a fight", templars.all(func(t: NPC) -> bool: return t.aggressive))
	_check("  EnergyKnight fights with you", _story.ek.aggressive)
	_check("tracker counts them", _tracker().objective_text().contains("0/4"))
	await _beat_up(templars)
	await _frames(480)  # longer than a knockout lasts
	_check("  beaten Templars stay down, out cold (not killed, not running)", templars.all(func(t: NPC) -> bool:
		return is_instance_valid(t) and t.state == NPC.State.DOWN))
	var downed: NPC = templars[0]
	downed.take_hit(Hit.make(5.0, Vector3(0, 0, 1), _player, "fist"))
	await _frames(40)
	_check("  hitting one on the ground doesn't start the fight again", downed.state == NPC.State.DOWN and not downed.aggressive)
	_check("tracker: talk to EnergyKnight", await _until(func() -> bool: return _tracker().objective_text().begins_with("Talk to EnergyKnight"), 3.0))
	await _until(func() -> bool: return _story.ek.state == NPC.State.IDLE, 10.0)
	_player.global_position = _story.ek.global_position + Vector3(-2.0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	await _finish_talk()
	_check("Greta says yes; your room is paid for", GameState.get_flag("b3_done") and GameState.get_flag("room_paid"))
	_check("tracker: sleep", await _until(func() -> bool: return _tracker().objective_text().begins_with("Sleep"), 3.0))
	var bed: Interactable = _town.get_node("Tavern/TavernBed")
	bed.can_interact(_player)
	_check("  the bed is free tonight", bed.prompt == "Sleep")
	PlayerStats.money = 0
	bed.interact(_player)
	_check("beat 4: the next morning", await _until(func() -> bool: return int(GameState.get_flag("beat")) == 4, 10.0))
	_check("  day 2, Morning", Clock.day == 2 and Clock.stage == Clock.Stage.MORNING)
	_check("  the free night is used up", not GameState.get_flag("room_paid"))
	_check("the Job Center is open now", OpeningHours.is_open("job_center"))


func _beat_4() -> void:
	await _frames(5)
	_player.global_position = _story.ek.global_position + Vector3(0, 0.3, 0) - _story.ek.global_basis.z * 1.5
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	await _finish_talk()
	_check("\"Get a job, bum\"", GameState.get_flag("b4_told"))
	await _frames(3)
	_check("tracker: go to the Job Center", _tracker().objective_text().begins_with("Go to the Job Center"))
	var thieves := _enemies("goblin") + _enemies("orc")
	_check("two goblins and an orc in the queue", thieves.size() == 3)
	_check("  minding their own business", thieves.all(func(n: NPC) -> bool: return not n.aggressive))
	var jc: Node3D = _town.get_node("JobCenter")
	_player.global_position = jc.to_global(Vector3(0, 0.4, 3.5))
	await _frames(5)
	_check("they go for your wallet", thieves.all(func(n: NPC) -> bool: return n.aggressive))
	await _beat_up(thieves)
	_check("tracker: talk to the clerk", await _until(func() -> bool: return _tracker().objective_text().begins_with("Talk to the clerk"), 3.0))
	var clerk: NPC = _town.get_node("Clerk")
	_check("no jobs before the story job", not QuestManager.can_take("parcel_gas"))
	_talk.talk_to(clerk)
	await _finish_talk()
	_check("the delivery job; jobs open", GameState.get_flag("got_story_job") and GameState.get_flag("jobs_open"))
	_check("beat 5: you need a steed", await _until(func() -> bool: return int(GameState.get_flag("beat")) == 5, 3.0))


func _jobs() -> void:
	var clerk: NPC = _town.get_node("Clerk")
	# Kill: goblins in the east woods.
	_talk.talk_to(clerk)
	await _finish_talk([0])  # Goblin trouble
	_check("took Goblin trouble", QuestManager.job_id == "goblin_trouble")
	_check("  the tracker shows the job", _tracker().job_text().begins_with("Beat goblins") and _tracker().job_text().ends_with("0/3"))
	var camp: Node3D = _town.get_node("JobGoblinCamp")
	var goblins := _enemies("goblin").filter(func(n: NPC) -> bool: return n.global_position.distance_to(camp.global_position) < 8.0)
	_check("  3 goblins at the camp", goblins.size() == 3)
	_check("  one job at a time", not QuestManager.can_take("parcel_gas"))
	await _beat_up(goblins)
	_check("  3/3: hand it in", QuestManager.job_is_done() and _tracker().job_text().contains("Hand in"))
	_talk.talk_to(clerk)
	await _finish_talk([99])  # after handing in: Leave (the last option)
	_check("  paid 30 silver", PlayerStats.money == 30 and QuestManager.job_id == "")
	# Collect: mushrooms.
	QuestManager.take_job("mushroom_picking")
	await _frames(3)
	var shrooms := _town.find_children("*", "Pickup", true, false)
	_check("5 mushrooms to pick", shrooms.size() == 5)
	for p: Pickup in shrooms:
		p.interact(_player)
	await _frames(2)
	_check("  picked them all", Inventory.count("mushroom") == 5 and QuestManager.job_is_done())
	_check("  paid 20 on hand-in, mushrooms handed over", QuestManager.hand_in() == 20 and Inventory.count("mushroom") == 0)
	# Deliver: a parcel to the gas station.
	QuestManager.take_job("parcel_gas")
	var drop: DeliveryPoint = _town.get_node("JobDropGasStation")
	var other: DeliveryPoint = _town.get_node("JobDropBreeder")
	_check("parcel job: you get the parcel", Inventory.has("parcel"))
	_check("  only the right drop-off takes it", drop.can_interact(_player) and not other.can_interact(_player))
	drop.interact(_player)
	_check("  delivered", QuestManager.job_is_done() and not Inventory.has("parcel"))
	_check("  paid 15", QuestManager.hand_in() == 15 and PlayerStats.money == 65)
	# Quitting takes the parcel back.
	QuestManager.take_job("parcel_breeder")
	QuestManager.quit_job()
	_check("quitting a delivery takes the parcel back", QuestManager.job_id == "" and not Inventory.has("parcel"))


func _beat_5() -> void:
	await _frames(3)
	_check("tracker: get a horse", _tracker().objective_text().begins_with("Get a horse"))
	var horses := get_tree().get_nodes_in_group("horses")
	_check("5 horses in the paddock", horses.size() == 5)
	_player.global_position = StoryDirector.BREEDER + Vector3(-6, 0.3, -3)
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	_check("the witch and the breeder", _talk.is_talking())
	await _finish_talk()
	_check("you learn Fireball", GameState.get_flag("spell_fireball") and "fireball" in _player.combat.available_weapons())
	await _frames(5)
	_check("the horses go wild", get_tree().get_nodes_in_group("horses").all(func(h: Horse) -> bool: return h.frenzied))
	_check("tracker: hold them off, with a countdown", _tracker().objective_text().begins_with("Hold off the horses") and _tracker().objective_text().ends_with(" s"))
	# Dying mid-wave starts the scene again from the stables.
	PlayerStats.take_damage(9999.0, true)
	_check("dying in the horse fight: back to 'get a horse'", await _until(func() -> bool: return not _player.is_dead and _tracker().objective_text().begins_with("Get a horse"), 25.0))
	_check("  the horses calm down, no timer", get_tree().get_nodes_in_group("horses").all(func(h: Horse) -> bool: return not h.frenzied) and not GameState.get_flag("b5_hold"))
	_check("  Fireball is still known", GameState.get_flag("spell_fireball"))
	_player.global_position = StoryDirector.BREEDER + Vector3(-6, 0.3, -3)
	await _until(func() -> bool: return _talk.is_talking(), 8.0)
	await _finish_talk()
	await _frames(5)
	_check("  back at the stables, the scene plays again", get_tree().get_nodes_in_group("horses").all(func(h: Horse) -> bool: return h.frenzied))
	_player.global_position = StoryDirector.BREEDER + Vector3(-30, 0.3, 0)  # run away
	await _until(func() -> bool: return GameState.get_flag("horses_dead"), 15.0)
	_check("the reversal kills them all. Oops.", get_tree().get_nodes_in_group("horses").all(func(h: Horse) -> bool: return h.dead))
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Talk to the witch"), 5.0)
	_player.global_position = _story.witch.global_position + Vector3(2, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 5.0)
	await _finish_talk()
	_check("beat 6: find another ride", await _until(func() -> bool: return int(GameState.get_flag("beat")) == 6, 3.0))


func _beat_6() -> void:
	await _frames(5)
	var templars := _enemies("templar")
	_check("4 Templars at the Tavern, no leftovers", templars.size() == 4 and templars.all(func(t: NPC) -> bool: return t.can_die))
	_check("  your car is outside, locked", _town.has_node("StarterCar") and not (_town.get_node("StarterCar") as Car).is_yours())
	_player.global_position = _story._tavern_spot("ek") + Vector3(0, 0.3, 0)
	await _frames(5)
	_check("  they recognise you", templars.all(func(t: NPC) -> bool: return t.aggressive))
	await _beat_up(templars)
	await _frames(5)
	var keys := _town.find_children("*", "Pickup", true, false)
	_check("the last one drops the car keys", keys.size() == 1 and (keys[0] as Pickup).item_id == "car_keys")
	(keys[0] as Pickup).interact(_player)
	_check("  the car is yours", GameState.get_flag("has_car_keys") and (_town.get_node("StarterCar") as Car).is_yours())
	_check("beat 7: drive to Globby's", await _until(func() -> bool: return int(GameState.get_flag("beat")) == 7, 3.0))


func _beat_7() -> void:
	await _frames(3)
	_check("tracker: drive to Globby's", _tracker().objective_text().begins_with("Drive to Globby"))
	var globby: NPC = _town.get_node("Globby")
	_talk.talk_to(globby)
	await _finish_talk()
	_check("Globby gives you the strange potions", Inventory.has("strange_potions"))
	await _frames(3)
	_check("tracker: drive them to the City hospital", _tracker().objective_text().begins_with("Drive the potions to the City hospital"))
	var end := StoryDirector.city_gate()
	var back := -RoadPath.forward(RoadPath.length() - 20.0)
	var car: Car = _town.get_node("StarterCar")
	car.place(end + back * 20.0 + Vector3(0, 0.3, 0), atan2(-back.x, -back.z))
	await _frames(5)
	car.interact(_player)
	await _frames(3)
	car.place(end + back * 6.0 + Vector3(0, 0.3, 0), atan2(-back.x, -back.z))
	await _frames(10)
	_check("the City gate isn't the end any more", int(GameState.get_flag("beat")) == 7)
	_player.exit_car()
	await _frames(3)
	# Walk in to the hospital's front desk (teleported; the City builds around you).
	_player.global_position = City.reception() + Vector3(0, 0.6, 0)
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _frames(30)
	_check("walking into the hospital: beat 8", int(GameState.get_flag("beat")) == 8)
	_check("tracker: give the potions to the nurse", _tracker().objective_text().begins_with("Give the potions to the nurse"))


func _beat_8() -> void:
	var nurse := get_tree().get_first_node_in_group("nurse") as NPC
	_check("the nurse is at reception", nurse != null and nurse.global_position.distance_to(City.reception()) < 4.0)
	if nurse == null:
		return
	var before := PlayerStats.money
	_talk.talk_to(nurse)
	await _finish_talk()
	_check("she takes the potions", not Inventory.has("strange_potions"))
	_check("and pays you 100 silver", PlayerStats.money == before + 100)
	_check("the hospital has you on its books", GameState.get_flag("hospital_respawn"))
	await _frames(5)
	_check("on to beat 9", int(GameState.get_flag("beat")) == 9)
	# Dying now wakes you in the hospital, a tenth of your silver poorer (at least 10).
	PlayerStats.money = 250
	PlayerStats.health = 0.5
	_player.global_position = City.to_world(City.place("City") + Vector3(0, 0.3, 0))
	await _frames(5)
	_player.take_hit(Hit.make(5.0, Vector3.ZERO, null, "enemy"))
	_check("0 Health: you die", _player.is_dead)
	await _until(func() -> bool: return not _player.is_dead and not get_tree().paused, 10.0)
	_check("you wake up in the hospital", _player.global_position.distance_to(City.hospital_bed()) < 1.0)
	_check("the hospital bill is 25 of 250 silver", PlayerStats.money == 225)
	_check("the bill is at least 10", Player.hospital_bill(40) == 10 and Player.hospital_bill(0) == 10)
	await _frames(20)
	_check("standing on the hospital floor", _player.is_on_floor() and _player.global_position.y > City.hospital_bed().y - 0.5)


func _beat_9() -> void:
	await _frames(3)
	_check("tracker: meet EnergyKnight at the Club", _tracker().objective_text().begins_with("Meet EnergyKnight"))
	Clock.set_stage(Clock.Stage.MIDDAY)
	_player.global_position = City.to_world(City.place("Gentleman's Club") + Vector3(0, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _frames(30)
	_check("by day he isn't there", _story.ek == null or not is_instance_valid(_story.ek))
	Clock.set_stage(Clock.Stage.EVENING)
	var talks := [0]
	var count_talks := func(_id: String) -> void: talks[0] += 1
	EventBus.dialogue_started.connect(count_talks)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("in the evening he's outside, and you talk to him", _talk.is_talking() and is_instance_valid(_story.ek))
	await _finish_talk([1])  # "Is this a good idea?"
	await _frames(10)
	EventBus.dialogue_started.disconnect(count_talks)
	_check("  the talk doesn't start over (%d)" % talks[0], talks[0] == 1)
	_check("  you're going in", GameState.get_flag("b9_met"))
	var club := _story._city_building("GentlemansClub")
	var in_club := func() -> bool:
		var l := club.to_local(_player.global_position)
		return absf(l.x) < 15.0 and absf(l.z) < 12.0
	await _until(func() -> bool: return in_club.call() and not _hud.is_fading(), 6.0)
	_check("a fade, and you're in the Club at night", in_club.call() and Clock.stage == Clock.Stage.NIGHT)
	# The dancers, and tipping.
	var dancers := get_tree().get_nodes_in_group("dancers")
	_check("4 dancers", dancers.size() == 4)
	var d: Dancer = dancers[0]
	_check("  dancing on the stage", d.global_position.y > club.global_position.y + 0.7 and d.idle_clip.begins_with("dance_") and d.model.current_clip == d.idle_clip)
	PlayerStats.money = 12
	var tips := d.tips()
	d.interact(_player)
	_check("a tip: 5 silver, Charmed", PlayerStats.money == 7 and Buffs.has("charmed") and d.tips() == tips + 1)
	d.interact(_player)
	d.interact(_player)
	_check("no silver, no tip", PlayerStats.money == 2 and d.tips() == tips + 2)
	# The rounds.
	for i in 6:
		if Buffs.count("beer") >= StoryDirector.CLUB_ROUNDS:
			break
		await _until(func() -> bool: return Inventory.has("beer") or _talk.is_talking(), 5.0)
		if _talk.is_talking():
			await _finish_talk()
			await _until(func() -> bool: return Inventory.has("beer"), 3.0)
		_player.use_quick_slot(QuickSlots.slot_of("beer"))
		await _until(func() -> bool: return not _player.is_using_item, 5.0)
		await _frames(3)
	_check("EnergyKnight gets you 5 beers", Buffs.count("beer") >= 5)
	_check("  and pitches the Knight's Guild", GameState.get_flag("b9_pitch"))
	_check("  you're drunk (level 3)", Consumption.drunk_level >= 3)
	# Outside: the Templars.
	await _until(func() -> bool: return _story._street_templars.size() == 3 and not _hud.is_fading() \
		and _tracker().objective_text().begins_with("Beat the Subaru Templars"), 10.0)
	_check("outside: 3 Subaru Templars", _story._street_templars.size() == 3)
	var start := City.to_world(StoryDirector.STREET[0])
	_check("  you're on the street by the Club", _player.global_position.distance_to(start) < 2.0)
	var silver := PlayerStats.money
	var first: NPC = _story._street_templars[0]
	PlayerStats.health = 0.5
	_player.take_hit(Hit.make(5.0, Vector3.ZERO, first, "enemy"))
	_check("going down...", _player.is_dead)
	await _until(func() -> bool: return not _player.is_dead and not get_tree().paused, 10.0)
	_check("  only knocks you out: no hospital, no bill", _player.global_position.distance_to(start) < 2.0 and PlayerStats.money == silver)
	_check("  and the fight starts over", _story._street_templars.size() == 3 and not first in _story._street_templars)
	await _frames(5)
	for t: NPC in _story._street_templars.duplicate():
		if is_instance_valid(t) and not t.is_down():
			t.take_hit(Hit.make(999.0, Vector3(0, 1, 2), _player, "fist"))
			await _frames(2)
	await _until(func() -> bool: return _talk.is_talking(), 6.0)
	_check("you win; EnergyKnight talks", _talk.is_talking() and GameState.get_flag("b9_won"))
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 10, 15.0)
	var inn := _story._city_building("ShadyInn")
	_check("you wake up in the Shady Inn", inn != null and _player.global_position.distance_to(inn.to_global(Vector3(7.75, City.WALK_TOP + 0.1, -3.2))) < 1.0)
	_check("  the next morning, with a Hangover", Clock.stage == Clock.Stage.MORNING and Buffs.has("hangover"))
	_check("  not knocked-out-only any more", not _player.knockout_only)
	await _frames(10)
	_check("on to beat 10", int(GameState.get_flag("beat")) == 10)


func _beat_10() -> void:
	await _frames(3)
	_check("tracker: go to the Knight's Guild", _tracker().objective_text().begins_with("Go to the Knight's Guild"))
	_player.global_position = City.to_world(City.place("Knight Hall") + Vector3(4, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _frames(20)
	var door := _story._city_building("KnightHall").get_node("Door") as VenueDoor
	door.refresh()
	_check("Knight Hall is closed", door.is_shut and not OpeningHours.is_open("knight_hall"))
	_check("a wizard waits outside", is_instance_valid(_story.wizard) and _story.wizard.display_name == "Archibald")
	_player.global_position = _story.wizard.global_position + Vector3(0, 0.3, 0) - _story.wizard.global_basis.z * 2.5
	await _until(func() -> bool: return _talk.is_talking(), 3.0)
	_check("he talks to you", _talk.is_talking())
	await _finish_talk()
	await _frames(10)
	var him := _story._walker
	_check("  he walks away, he doesn't vanish", is_instance_valid(him))
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	var from := him.global_position
	var last := from
	var jump := 0.0
	for i in 60 * 200:  # follow him all the way
		if not is_instance_valid(him):
			break
		jump = maxf(jump, last.distance_to(him.global_position))
		last = him.global_position
		_player.global_position = last + Vector3(0, 12, 0)
		await get_tree().physics_frame
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_check("  ...down the street and over the square (%d m)" % from.distance_to(last), not is_instance_valid(him) and from.distance_to(last) > 100.0 and jump < 1.0)
	_check("  meet him at the Arms Shop (beat 11)", GameState.get_flag("b10_met") and int(GameState.get_flag("beat")) == 11)


func _beat_11() -> void:
	await _frames(3)
	_check("tracker: the Arms Shop", _tracker().objective_text().begins_with("Meet the wizard at the Arms Shop"))
	_player.global_position = City.to_world(City.place("Arms Shop") + Vector3(0, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _frames(20)
	var arms := _story._city_building("ArmsShop")
	_check("he's at the range", _story.wizard.global_position.distance_to(arms.to_global(Vector3(-17, 0, -3))) < 1.5)
	_check("5 range targets", arms.find_children("RangeTarget*", "", false, false).size() == 5)
	# To the booth (inside the range, behind its wall).
	_player.global_position = arms.to_global(Vector3(-16.0, City.WALK_TOP + 0.3, -4.0))
	await _until(func() -> bool: return _talk.is_talking(), 3.0)
	_check("he talks to you", _talk.is_talking())
	await _finish_talk()
	_check("  he gives you a revolver", Inventory.has("revolver"))
	_check("  and the magic bullets spell", GameState.get_flag("spell_magic_bullets") and "gun" in _player.combat.available_weapons())
	await _frames(5)
	_check("it's in your hand", _player.combat.weapon == "gun")
	_check("tracker: knock down targets", _tracker().objective_text().begins_with("Knock down targets on the range"))
	# Shoot: each shot costs 5 Mana and knocks a target down.
	PlayerStats.refill()
	var shots := 0
	var targets := arms.find_children("RangeTarget*", "", false, false)
	for i in 30:
		if int(GameState.get_flag("beat")) != 11 or _talk.is_talking():
			break
		var t: RangeTarget = targets[i % targets.size()]
		if t.is_down:
			continue
		_aim(t.global_position + Vector3(0, 1.3, 0))
		await _frames(2)
		var mana := PlayerStats.mana
		_player.combat.attack()  # not awaited: the 5th hit opens his talk, which pauses the game
		await _frames(2)
		shots += 1
		if shots == 1:
			_check("a shot costs 25 Mana (%.1f)" % (mana - PlayerStats.mana), mana - PlayerStats.mana > 23.5 and mana - PlayerStats.mana < 25.5)  # minus a little regen
			_check("  and knocks the target down", t.is_down)
		await _frames(int(PlayerCombat.GUN_COOLDOWN * 60) + 2)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("5 targets down: he talks to you", _talk.is_talking() and _story._range_hits >= 5)
	await _finish_talk()
	await _frames(10)
	_check("on to beat 12: tonight at Wizard Guild", int(GameState.get_flag("beat")) == 12 and _tracker().objective_text().begins_with("Meet the wizard at Wizard Guild"))
	# No Mana, no bullets.
	PlayerStats.mana = 2.0
	var before := PlayerStats.mana
	await _player.combat.attack()
	_check("no Mana: no shot", PlayerStats.mana >= before - 0.01 and PlayerStats.mana < 5.0)


func _beat_12() -> void:
	await _frames(3)
	Clock.set_stage(Clock.Stage.MIDDAY)
	_player.global_position = City.to_world(City.place("Wizard Guild") + Vector3(0, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _frames(20)
	var hq := _story._city_building("WizardGuild")
	_check("he waits by Wizard Guild's door", _story.wizard.global_position.distance_to(hq.to_global(Vector3(3.5, 0, 19))) < 1.5)
	_player.global_position = hq.to_global(Vector3(3.5, City.WALK_TOP + 0.3, 16.5))
	await _until(func() -> bool: return _talk.is_talking(), 3.0)
	_check("he talks to you", _talk.is_talking())
	await _finish_talk()
	await _until(func() -> bool: return _player.global_position.y > hq.global_position.y + 4.0, 5.0)
	_check("in you go: up in the Sanctum", _player.global_position.y > hq.global_position.y + 4.0)
	_check("  and it's night now", Clock.stage >= Clock.Stage.EVENING)
	_check("  Skeenus, Roberto and the old wizard are there", get_tree().get_nodes_in_group("sanctum").size() == 3)
	# The brew.
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	_check("he gives you the brew", Inventory.has("wizard_brew") and QuickSlots.slot_of("wizard_brew") >= 0)
	await _frames(5)
	_check("tracker: drink the brew", _tracker().objective_text().begins_with("Drink the brew"))
	await _player.use_quick_slot(QuickSlots.slot_of("wizard_brew"))
	_check("you're Brewed (+2 Intelligence)", Buffs.has("brewed") and PlayerStats.get_stat("intelligence") >= 2.0)
	# Fireball the dummy, from the range's doorway.
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _frames(5)
	_check("tracker: Fireball the dummy", _tracker().objective_text().begins_with("Hit the dummy with a Fireball"))
	_check("  the Fireball is in your hand", _player.combat.weapon == "fireball")
	_player.global_position = hq.to_global(Vector3(-3.0, City.SANCTUM_FLOOR + 0.1, -5.0))
	await _frames(5)
	var dummy := hq.get_node("SanctumDummy") as Node3D
	for i in 6:
		if GameState.get_flag("b12_fireball") or _talk.is_talking():
			break
		PlayerStats.refill()
		_aim(dummy.global_position + Vector3(0, 1.1, 0))
		_player.combat.attack()
		await _frames(70)
	_check("the Fireball hits the dummy", GameState.get_flag("b12_fireball"))
	# The smoke, lit with magic.
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	_check("he teaches you to light a smoke", GameState.get_flag("magic_lighter") and Inventory.has("silk_road_smokes"))
	await _frames(5)
	_check("tracker: light a smoke", _tracker().objective_text().begins_with("Light a smoke with magic"))
	_player.use_quick_slot(QuickSlots.slot_of("silk_road_smokes"))
	await _frames(12)
	_check("  a flame on your fingertip lights it", not _player.find_children("Flame", "", true, false).is_empty())
	await _until(func() -> bool: return not _player.is_using_item, 5.0)
	# The Orb Room.
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _frames(5)
	_check("tracker: look into the big orb", _tracker().objective_text().begins_with("Look into the big orb"))
	(hq.get_node("BigOrb") as BigOrb).interact(_player)
	_check("  it shows nothing yet", _hud.notice_text() == "Nothing yet")
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	_check("he gives you your own orb", Inventory.has("personal_orb"))
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 13, 3.0)
	_check("on to beat 13", int(GameState.get_flag("beat")) == 13)


func _beat_13() -> void:
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Reply to a message"), 6.0)
	_check("tracker: reply to a message", _tracker().objective_text().begins_with("Reply to a message"))
	_check("three texts, all new", OrbUI.visible_threads().size() == 3 and OrbUI.unread() == 3)
	var orb: OrbUI = _player.get_node("OrbUI")
	orb.open()
	await _frames(3)
	_check("Tab holds up the orb", orb.is_open() and UIManager.is_menu_open())
	orb.close()
	OrbUI.reply("unknown")
	_check("replying to the witch: a lead, but no class yet", GameState.get_flag("witch_lead") and GameState.player_class == GameState.PlayerClass.NONE)
	_check("  and you can still choose", OrbUI.can_reply("archibald") and OrbUI.can_reply("energyknight"))
	orb.open()
	orb._open_thread = "energyknight"
	orb._fill()
	orb._reply_row.get_node("Reply").pressed.emit()
	await _frames(2)
	var warning := orb._reply_row.find_child("Warning", true, false) as Label
	_check("choosing a class warns you first", warning != null and "cannot be undone" in warning.text and "select Knight" in warning.text and GameState.player_class == GameState.PlayerClass.NONE)
	orb._reply_row.find_child("No", true, false).pressed.emit()
	await _frames(2)
	_check("  NO: nothing chosen, and you can ask again", GameState.player_class == GameState.PlayerClass.NONE and orb._reply_row.has_node("Reply"))
	orb._reply_row.get_node("Reply").pressed.emit()
	await _frames(2)
	orb._reply_row.find_child("Yes", true, false).pressed.emit()
	orb.close()
	_check("replying to EnergyKnight: you're a Knight", GameState.player_class == GameState.PlayerClass.KNIGHT)
	_check("  for good", not OrbUI.can_reply("archibald"))
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 14, 3.0)
	_check("on to the Knight's path (beat 14)", int(GameState.get_flag("beat")) == 14 and _hud.banner_text() != "To be continued")
	_check("  he texts: see you tomorrow at the Knight Hall", "see u tmrw morning at the Knight Hall" in OrbUI.THREADS[1][5])



func _beat_14() -> void:
	_player.capture_mouse()
	Player.pretend_captured = true
	PlayerCombat.heavy_knockdown_chance = 0.0  # Pym stays up for the drills
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Go to the Knight Hall"), 4.0)
	_check("tracker: the Knight Hall, tomorrow morning", _tracker().objective_text() == "Go to the Knight Hall\nTomorrow morning")
	_check("  still shut today", not OpeningHours.is_open("knight_hall"))
	Clock.day += 1
	Clock.set_stage(Clock.Stage.MORNING)
	await _until(func() -> bool: return GameState.get_flag("knight_hall_open"), 3.0)
	_check("next morning: open for you", OpeningHours.is_open("knight_hall"))
	_player.global_position = City.to_world(City.place("Knight Hall") + Vector3(0, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _until(func() -> bool: return _story.knight.hall() != null and is_instance_valid(_story.ek) and is_instance_valid(_story.knight.pym), 10.0)
	var kp := _story.knight
	var hall := kp.hall()
	_check("EnergyKnight, Tessa and Pym are at the Hall", is_instance_valid(_story.ek) and is_instance_valid(kp.tessa) and is_instance_valid(kp.pym))
	_check("  Tessa at the bar", kp.tessa.global_position.distance_to(kp.spot("tessa_bar")[0]) < 1.0)
	_check("  Pym in the courtyard", kp.pym.global_position.distance_to(kp.spot("pym_yard")[0]) < 1.0)
	# In through the front door and up to him.
	_player.global_position = hall.to_global(Vector3(2, City.WALK_TOP + 0.3, 17.5))
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("he welcomes you", _talk.is_talking())
	await _finish_talk()
	await _frames(5)
	_check("you've joined: a Trainee", GameState.get_flag("kh_joined") and Training.rank() == "Trainee")
	_check("  the helmet is your joining gift", Inventory.has("knight_helmet"))
	_check("tracker: meet Tessa and Pym", _tracker().objective_text().begins_with("Meet Tessa and Pym"))
	# Tessa at the bar.
	_player.global_position = kp.tessa.global_position + kp.tessa.global_basis.z * 1.5 + Vector3(0, 0.3, 0)
	_talk.talk_to(kp.tessa)
	await _finish_talk([0, 3])  # a smoke (or No), then Leave (Introduce yourself, Talk, Flirt, Leave)
	_check("met Tessa", GameState.get_flag("met_tessa"))
	# Pym jumps you for a spar.
	_player.global_position = kp.pym.global_position + kp.pym.global_basis.z * 1.5 + Vector3(0, 0.3, 0)
	_talk.talk_to(kp.pym)
	await _finish_talk()
	await _until(func() -> bool: return kp.pym.sparring, 2.0)
	_check("Pym: act quick (a spar)", kp.pym.sparring)
	kp.pym.take_hit(Hit.make(500.0, Vector3.ZERO, _player, "fist"))
	await _until(func() -> bool: return _talk.is_talking(), 3.0)
	# Still talking to Pym (he's said his name): the story waits.
	await _until(func() -> bool: return GameState.get_flag("pym_introduced"), 3.0)
	await _until(func() -> bool: return _talk._choosing, 3.0)
	await _frames(90)
	_check("mid-talk with Pym, the objective stays put", _tracker().objective_text().begins_with("Meet Tessa and Pym"))
	await _finish_talk([2])
	_check("met Pym", GameState.get_flag("pym_introduced"))
	# The first lesson: blocking.
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Lesson: Blocking"), 4.0)
	_check("tracker: the blocking lesson", _tracker().objective_text().begins_with("Lesson: Blocking"))
	await _until(func() -> bool: return _story.ek.global_position.distance_to(kp.spot("ek_yard")[0]) < 1.0, 20.0)
	_check("  EnergyKnight's out in the courtyard", _story.ek.global_position.distance_to(kp.spot("ek_yard")[0]) < 1.0)
	_player.global_position = _story.ek.global_position + _story.ek.global_basis.z * 2.0 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	_check("he gives you a sword", "knight_sword" in Equipment.slots.values() and _player.combat.weapon == "sword")
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Block Pym's swings"), 3.0)
	_check("tracker: block Pym's swings", _tracker().objective_text().begins_with("Block Pym's swings"))
	_check("  Tessa watches from the courtyard", kp.in_lesson)
	await _drill("block")
	Input.action_release("block")
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("after the drill: EnergyKnight talks, not Pym again", _talk._npc == _story.ek)
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 15, 3.0)
	_check("lesson done: blocking learned, on to beat 15", Training.has_done("energyknight", "block") and int(GameState.get_flag("beat")) == 15)
	_talk.talk_to(kp.tessa)
	await _finish_talk([2])
	_check("after class, Tessa: that was boring", GameState.get_flag("tessa_after_block"))


func _beat_15() -> void:
	var kp := _story.knight
	await _until(func() -> bool: return _tracker().objective_text().begins_with("EnergyKnight's lessons"), 4.0)
	_check("tracker: 1/4, next one tomorrow", _tracker().objective_text() == "EnergyKnight's lessons\n1/4, next one tomorrow")
	for kind: String in ["parry", "dodge", "heavy"]:
		Clock.day += 1
		await _until(func() -> bool: return _tracker().objective_text().begins_with("Lesson: "), 4.0)
		_check("next day: lesson %s" % kind, _tracker().objective_text().begins_with("Lesson: ") and Training.lesson_text() == "Lesson: EnergyKnight, Knight Hall")
		await _until(func() -> bool: return _story.ek.global_position.distance_to(kp.spot("ek_yard")[0]) < 1.0, 10.0)
		_player.global_position = _story.ek.global_position + _story.ek.global_basis.z * 2.0 + Vector3(0, 0.3, 0)
		await _until(func() -> bool: return _talk.is_talking(), 4.0)
		await _finish_talk()
		await _drill(kind)
		Input.action_release("block")
		await _until(func() -> bool: return _talk.is_talking(), 4.0)
		await _finish_talk()
		await _frames(5)
		_check("  %s learned" % kind, Training.has_done("energyknight", kind))
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 16, 3.0)
	_check("all four lessons: a Squire", Training.rank() == "Squire" and int(GameState.get_flag("beat")) == 16)


## Practises a drill against Pym: does `step` every frame, aiming at him, until the lesson's tracker
## line goes away (or 40 s).
func _drill(kind: String) -> void:
	var kp := _story.knight
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 40000 and not StoryDirector.is_asked(_story.ek):
		PlayerStats.refill()
		if is_instance_valid(kp.pym):
			if kind != "heavy":
				var to := kp.pym.global_position - _player.global_position
				to.y = 0.0
				if to.length() > 2.6:
					_player.global_position = kp.pym.global_position - to.normalized() * 1.8 + Vector3(0, 0.3, 0)
				_aim(kp.pym.global_position + Vector3(0, 1.2, 0))
		_drill_step(kind)
		await get_tree().physics_frame
	_check("drill: %s x3 (%s)" % [kind, _tracker().objective_text().replace("\n", " ")], StoryDirector.is_asked(_story.ek) and not _talk.is_talking())
	_check("  he waits for you with a yellow X", _story.marked == _story.ek and _story.marked_icon == "done")
	Input.action_release("block")
	_player.global_position = _story.ek.global_position - _story.ek.global_basis.z * 1.5 + Vector3(0, 0.3, 0)


## Notes every objective that stays on the tracker 3+ seconds with no marker (Phase 21 audit).
var _no_marker: Dictionary = {}
var _watching := true


func _watch_markers() -> void:
	var since := 0.0
	var last := ""
	while _watching:
		await get_tree().create_timer(0.5, true, true).timeout
		var obj := QuestManager.story_objective
		# "Reply to a message" is done on the orb (Tab), so it has no place to point at.
		# A lesson that's tomorrow has nowhere to go yet either.
		if obj == "" or obj.begins_with("Reply to a message") or obj.ends_with("next one tomorrow") or QuestManager.marker() != null or _talk.is_talking():
			since = 0.0
			continue
		since = since + 0.5 if obj == last else 0.0
		last = obj
		if since >= 1.0:
			_no_marker["b%d: %s" % [int(GameState.get_flag("beat")), obj]] = true

## Turns you (and the camera) to look straight at a point.
func _aim(point: Vector3) -> void:
	var cam := _player.get_node("Head/Camera3D") as Camera3D
	var to := point - cam.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	_player._pitch = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	_player._head.rotation.x = deg_to_rad(_player._pitch)


# --- Helpers -------------------------------------------------------------------------------------

func _tracker() -> QuestTracker:
	return _hud.get_node("Control/QuestTracker") if _hud.has_node("Control/QuestTracker") else _hud.find_children("QuestTracker", "", true, false)[0]


func _marker_shows() -> bool:
	await _frames(3)
	return _tracker().marker_visible()


func _enemies(id: String) -> Array:
	return get_tree().get_nodes_in_group("npcs").filter(func(n: NPC) -> bool: return n.npc_id == id and not n.is_down())


## Knocks each one out with a big punch from you.
func _beat_up(enemies: Array) -> void:
	for n: NPC in enemies:
		if is_instance_valid(n) and not n.is_down():
			n.take_hit(Hit.make(999.0, Vector3(0, 1, 2), _player, "fist"))
		await _frames(2)
	await _frames(5)


## Clicks through the conversation; at each choice picks the next of `picks` (else the first).
func _finish_talk(picks: Array = []) -> void:
	var give_up := Time.get_ticks_msec() + 30000
	var i := 0
	while _talk.is_talking() and Time.get_ticks_msec() < give_up:
		if _talk._choosing:
			var pick: int = picks[i] if i < picks.size() else 0
			i += 1
			await _frames(1)
			_talk._chosen.emit(mini(pick, _talk._choices.get_child_count() - 1))
		elif _talk._waiting_to_advance:
			_talk._advance.emit()
		elif _talk._text.is_typing:
			_talk._text.skip_typing()
		await _frames(1)
	await _frames(2)


## Waits (game time) until cond holds. Returns whether it did.
func _until(cond: Callable, seconds: float) -> bool:
	var frames := int(seconds * 60.0)
	for f in frames:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1


## One frame of a drill: what you do against Pym.
func _drill_step(kind: String) -> void:
	var kp := _story.knight
	var c := _player.combat
	if not is_instance_valid(kp.pym):
		return
	match kind:
		"block":
			Input.action_press("block")
		"parry":
			if kp.pym.moves.is_warning() and kp.pym.moves._time < 0.12:
				Input.action_press("block")
			elif not kp.pym.moves.is_warning():
				Input.action_release("block")
		"dodge":
			if kp.pym.moves.is_warning():
				c.dodge()
		"heavy":
			c._cooldown = 0.0
			if not c.is_attacking:
				_player.global_position = kp.pym.global_position + kp.pym.global_basis.z * 1.4 + Vector3(0, 0.3, 0)
				_aim(kp.pym.global_position + Vector3(0, 1.2, 0))
				c.heavy_attack()


# --- Phase 24: Bossman Steve, Lance and Rollo ------------------------------------------------------

## Walks up to a mentor for his lesson and clicks through what he says.
func _to_mentor(n: NPC, label: String) -> void:
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Lesson: "), 6.0)
	_check("%s: %s" % [label, _tracker().objective_text().replace("\n", ", ")], _tracker().objective_text().begins_with("Lesson: "))
	_player.global_position = n.global_position + n.global_basis.z * 2.0 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()


## Back to a mentor (out of the car) for his "done" talk.
func _back_to(n: NPC) -> void:
	if _player.car:
		_player.exit_car()
		await _frames(3)
	_player.global_position = n.global_position + n.global_basis.z * 2.0 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _frames(5)


func _beat_16() -> void:
	var kp := _story.knight
	_check("beat 16: Sergeant", QuestManager.story_title == "Sergeant")
	await _until(func() -> bool: return is_instance_valid(kp.steve), 4.0)
	_check("  Bossman Steve is in the courtyard", is_instance_valid(kp.steve) and kp.steve.global_position.distance_to(kp.spot("steve_yard")[0]) < 1.5)
	_check("  a gun shot costs 25 Mana (about 6 for a Knight)", is_equal_approx(PlayerCombat.GUN_MANA, 25.0) and floori(PlayerStats.BASE_MAX_MANA / PlayerCombat.GUN_MANA) == 6)
	await _to_mentor(kp.steve, "same day: Steve's first lesson")
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Shoot the 3 dummies"), 4.0)
	_check("guns: shoot the 3 dummies (%s)" % _tracker().objective_text().replace("\n", ", "), _tracker().objective_text() == "Shoot the 3 dummies\nWith your revolver, 0/3")
	for i in 3:
		var dm: TrainingDummy = kp.hall().get_node("TrainingDummy%d" % i)
		dm.take_hit(Hit.make(5.0, Vector3.ZERO, _player, "fist" if i == 0 else "gun"))
		await _frames(3)
	_check("  a punch doesn't count", _tracker().objective_text().ends_with("2/3"))
	kp.hall().get_node("TrainingDummy0").take_hit(Hit.make(5.0, Vector3.ZERO, _player, "gun"))
	await _until(func() -> bool: return StoryDirector.is_asked(kp.steve), 4.0)
	_player.global_position = kp.steve.global_position - kp.steve.global_basis.z * 1.5 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	_check("  all 3 shot: Steve talks", _talk.is_talking())
	await _finish_talk()
	await _frames(5)
	_check("  guns learned", Training.has_done("steve", "guns"))
	await _until(func() -> bool: return _tracker().objective_text().ends_with("next one tomorrow"), 4.0)
	_check("  ammo is tomorrow", _tracker().objective_text() == "Bossman Steve's lessons\n1/2, next one tomorrow")
	Clock.day += 1
	await _to_mentor(kp.steve, "next day: ammo")
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Buy a Mana Potion"), 4.0)
	_check("ammo: buy a Mana Potion at the Potion Seller", _tracker().objective_text() == "Buy a Mana Potion\nThe Potion Seller" and await _marker_shows())
	var counter := _find_counter("potion_seller")
	_check("  the Potion Seller sells them", counter != null and Database.get_item("mana_potion") != null)
	Inventory.add("mana_potion")
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Bring it"), 4.0)
	_check("  bought: bring it to Steve", _tracker().objective_text().begins_with("Bring it to Bossman Steve"))
	await _back_to(kp.steve)
	_check("  he drinks it", not Inventory.has("mana_potion"))
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 17, 3.0)
	_check("both lessons: a Sergeant", Training.rank() == "Sergeant" and int(GameState.get_flag("beat")) == 17)


func _find_counter(shop_id: String) -> Node:
	for c: Node in get_tree().get_nodes_in_group("shop_counters"):
		if c.get("shop") and c.shop.id == shop_id:
			return c
	for c: Node in _town.find_children("*", "ShopCounter", true, false):
		if c.get("shop") and c.shop.id == shop_id:
			return c
	return null


func _beat_17() -> void:
	var kp := _story.knight
	_check("beat 17: Knight-Errant", QuestManager.story_title == "Knight-Errant")
	_player.global_position = City.to_world(City.place("Sparring field") + Vector3(0, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _frames(10)
	var lc := kp.car("CityLanceCar")
	_check("Lance's Knight car: a lance and a bumper shield", lc != null and lc.knight and lc.has_node("Lance") and lc.has_node("BumperShield"))
	_check("  Lance waits by it", is_instance_valid(kp.lance) and kp.lance.global_position.distance_to(lc.global_position) < 4.0)
	await _to_mentor(kp.lance, "Lance's first lesson")
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Knock 3 dummies"), 4.0)
	_check("lancing: knock 3 dummies off their posts", _tracker().objective_text() == "Knock 3 dummies off their posts\nIn Lance's Knight car, 0/3")
	_check("  a Knight can drive it", lc.can_interact(_player) and lc.prompt == "Drive")
	lc.interact(_player)
	await _frames(5)
	_check("  in the car", _player.car == lc)
	# A real charge: lined up so the lance (on the left) meets the first dummy.
	var dummies := get_tree().get_nodes_in_group("joust_dummies").filter(func(d: Node) -> bool: return (d as Node3D).global_position.distance_to(lc.global_position) < 60.0)
	_check("  3 jousting dummies on the field", dummies.size() == 3)
	var jd: JoustDummy = dummies[0]
	var fwd := lc.global_basis.z
	var left := lc.global_basis.x
	lc.place(jd.global_position - fwd * 10.0 - left * 0.75 + Vector3.UP * 0.3, lc.global_rotation.y)
	await _frames(2)
	var hit := await _until(func() -> bool:
		lc.linear_velocity = fwd * 12.0
		return jd.down, 3.0)
	_check("  the lance knocks a dummy off at speed", hit)
	lc.linear_velocity = Vector3.ZERO
	for d: JoustDummy in dummies:
		if not d.down:
			d.joust(fwd)
		await _frames(2)
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Back to Lance"), 4.0)
	_check("  all 3: back to Lance", _tracker().objective_text().begins_with("Back to Lance"))
	await _back_to(kp.lance)
	_check("  lancing learned", Training.has_done("lance", "lancing"))
	_check("  no Court her yet", not Relationships.can_court())
	Clock.day += 1
	await _to_mentor(kp.lance, "next day: courting")
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Court a girl"), 4.0)
	_check("courting: court a girl", _tracker().objective_text() == "Court a girl\nFlirt, then pick Court her")
	_check("  Court her is in the flirt menu now", Relationships.can_court())
	var before := Relationships.get_affection("tessa")
	var r := Relationships.flirt("tessa", kp.tessa.girl_type, "court")
	_check("  courting never fails, +5", r.success and Relationships.get_affection("tessa") == before + 5)
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Back to Lance"), 4.0)
	await _back_to(kp.lance)
	_check("  courting learned (Court her stays)", Training.has_done("lance", "courting") and Relationships.can_court())
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 18, 3.0)
	_check("both lessons: a Knight-Errant", Training.rank() == "Knight-Errant" and int(GameState.get_flag("beat")) == 18)


func _beat_18() -> void:
	var kp := _story.knight
	_player.global_position = City.to_world(City.place("Knight Hall") + Vector3(0, 0.4, 0))
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _frames(10)
	var sub := kp.car("CityKnightSubaru")
	_check("the Knight Subaru waits out front, with Rollo", sub != null and sub.knight and is_instance_valid(kp.rollo) and sub.global_position.distance_to(kp.rollo.global_position) < 10.0)
	_check("  not yours yet", not sub.is_yours())
	var silver := PlayerStats.money
	await _to_mentor(kp.rollo, "Rollo's lesson")
	_check("  he gives you 60 silver and the keys", PlayerStats.money == silver + 60 and sub.is_yours())
	_check("  it's on fumes and smoking", sub.fuel < 0.2 and sub.health < 30.0)
	sub.place(sub.global_position + sub.global_basis.z * 40.0, sub.global_rotation.y)  # off you go
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Fill up"), 4.0)
	_check("drive: fill it up", _tracker().objective_text() == "Fill up the Knight Subaru\nThe gas station" and await _marker_shows())
	sub.refuel(1.0)
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Get the"), 4.0)
	_check("  then: get it repaired at the Workshop", _tracker().objective_text() == "Get the Knight Subaru repaired\nThe Workshop" and await _marker_shows())
	_check("  the Workshop has a repair bay", _town.find_children("RepairBay", "", true, false).size() >= 1)
	sub.repair()
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Drive it back"), 4.0)
	_check("  then: drive it back to Rollo", _tracker().objective_text().begins_with("Drive it back to Rollo"))
	sub.place(kp.rollo.global_position + kp.rollo.global_basis.x * 5.0 + Vector3.UP * 0.3, sub.global_rotation.y)
	await _frames(5)
	await _back_to(kp.rollo)
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 19, 3.0)
	_check("the drive: a Knight-in-Waiting", Training.has_done("rollo", "drive") and Training.rank() == "Knight-in-Waiting" and int(GameState.get_flag("beat")) == 19)
	_check("  then: Knighted", QuestManager.story_title == "Knighted")
	GameState.set_player_class(GameState.PlayerClass.WIZARD)
	_check("only Knights can drive a Knight car", sub.can_interact(_player) and sub.prompt == "Knights only")
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)


# --- Phase 25: knighted, the battle, the feast -------------------------------------------------------

func _beat_19() -> void:
	var kp := _story.knight
	await _until(func() -> bool: return is_instance_valid(kp.bob), 4.0)
	_check("beat 19: Bob is at his desk", is_instance_valid(kp.bob) and kp.bob.global_position.distance_to(kp.spot("bob_desk")[0]) < 1.5)
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Talk to Bob"), 4.0)
	_check("  tracker: talk to Bob", _tracker().objective_text() == "Talk to Bob\nHis desk, at the back of the Knight Hall" and await _marker_shows())
	_player.global_position = kp.bob.global_position + kp.bob.global_basis.z * 2.5 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _frames(5)
	_check("Bob gives you his letter", Inventory.has("bobs_letter"))
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Take Bob's letter"), 4.0)
	_check("  tracker: to the King, with a marker", _tracker().objective_text() == "Take Bob's letter to the King\nThe King's Keep, up the north-east road" and await _marker_shows())
	_player.global_position = KnightPath.keep_point() + Vector3(0, 0.6, 6)
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _until(func() -> bool: return is_instance_valid(kp.king) and kp.king.is_inside_tree(), 10.0)
	_check("the King and two guards wait where the Keep will be", is_instance_valid(kp.king) and kp.king.global_position.distance_to(KnightPath.keep_point()) < 2.0 and kp._guards.size() == 2)
	_player.global_position = kp.king.global_position + kp.king.global_basis.z * 2.5 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 20, 3.0)
	_check("knighted: rank Knight, the letter's gone", Training.rank() == "Knight" and not Inventory.has("bobs_letter") and int(GameState.get_flag("beat")) == 20)


func _beat_20() -> void:
	var kp := _story.knight
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Beat the Templars at"), 4.0)
	_check("beat 20: to the Templar camp", _tracker().objective_text() == "Beat the Templars at their camp\nOutside the City, by the west road" and await _marker_shows())
	_player.global_position = KnightPath.camp_point() + Vector3(0, 0.6, 30)
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _until(func() -> bool: return kp._templars.size() == KnightPath.CAMP_TEMPLARS, 5.0)
	_check("the brawl: 20 Templars and 7 Knights", kp._templars.size() == 20 and kp._battle_knights.size() == 7)
	await _frames(30)
	_check("  the Knights fight (they go for the Templars)", kp._battle_knights.any(func(k: NPC) -> bool: return k.target != null and k.target in kp._templars))
	_check("  tracker counts them down", _tracker().objective_text().begins_with("Beat the Templars\n") and _tracker().objective_text().ends_with("left"))
	var start := Time.get_ticks_msec()
	while not kp._templars_left().is_empty() and Time.get_ticks_msec() - start < 60000:
		PlayerStats.refill()
		var t: NPC = kp._templars_left()[0]
		t.take_hit(Hit.make(999.0, Vector3(0, 1, 2), _player, "fist"))
		await _frames(4)
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 21, 5.0)
	_check("all Templars beaten: on to the feast", kp._templars_left().is_empty() and int(GameState.get_flag("beat")) == 21)
	await _frames(5)
	_check("  the battle's Knights go home", kp._battle_knights.is_empty())


func _beat_21() -> void:
	var kp := _story.knight
	await _until(func() -> bool: return _tracker().objective_text().begins_with("Back to the King"), 4.0)
	_check("beat 21: back to the King", _tracker().objective_text() == "Back to the King\nThe King's Keep, for the feast")
	_player.global_position = KnightPath.keep_point() + Vector3(0, 0.6, 12)
	_town.get_tree().get_first_node_in_group("region_streamer").update_now()
	await _until(func() -> bool: return kp._guests.size() == 7, 10.0)
	_check("the Knights gather round the King", kp._guests.size() == 7)
	_player.global_position = kp.king.global_position + kp.king.global_basis.z * 2.5 + Vector3(0, 0.3, 0)
	await _until(func() -> bool: return _talk.is_talking(), 4.0)
	await _finish_talk()
	await _until(func() -> bool: return int(GameState.get_flag("beat")) == 22, 3.0)
	_check("the feast: Templar-Bane and the King's Sword", GameState.get_flag("templar_bane") and "kings_sword" in Equipment.slots.values())
	await _frames(5)
	_check("The End", QuestManager.story_title == "The End" and _tracker().objective_text().begins_with("The End"))
	Player.pretend_captured = false
	PlayerCombat.heavy_knockdown_chance = 0.2
