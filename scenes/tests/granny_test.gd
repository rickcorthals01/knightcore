extends "res://scenes/tests/feedback_test.gd"
## Automated test for Granny's quest (GDD §32): her offer, Strange Potions, the three jobs (all running at
## once), losing a fight and trying again, the illegal potions and what they do, and the sweater.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/granny_test.tscn
## Windowed with "-- <folder>" it takes pictures too.

var _q: GrannyQuest
var _story: StoryDirector


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
		DirAccess.make_dir_recursive_absolute(_dir)
	GameState.set_flag("made_character", true)
	StoryDirector.setup_beat(15, GameState.PlayerClass.KNIGHT)
	PlayerStats.money = 0
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Wildlife.enabled = false
	NPC.block_chance = 0.0
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	_talk = _player.get_node("TalkUI")
	Player.pretend_captured = true
	_story = _town.get_node("Story")
	_q = _story.granny_quest
	await _frames(60)
	await _offer()
	await _shop()
	await _thugs()
	await _boar()
	await _delivery()
	await _thanks()
	await _potions()
	await _sweater()
	_check("nothing left behind in the tracker or the bag", _lines() == "" and not ["stolen_supplies", "cure_potion", "strong_boar_potion", "death_delivery", "mildreds_money"].any(func(i: String) -> bool: return Inventory.has(i)))
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _icon(n: NPC) -> String:
	return _story.quest_icons.icon_of(n)


func _lines() -> String:
	return " | ".join(QuestManager.side_lines)


func _has(part: String) -> bool:
	return part in _lines()


## Looks at someone, checks E would talk to them, and talks, taking these answers one after another.
func _chat(n: NPC, picks: Array = [0]) -> void:
	_look(n.global_position + Vector3.UP * (0.6 if n.form != "" or n.idle_clip == "sit" else 1.2))
	await _frames(4)
	_check("  E talks to %s" % n.display_name, _player._looked_at == n)
	if _player._looked_at != n:
		print("        sees ", _player._interact_ray.get_collider(), " state ", n.state, " from ", _player.global_position, " to ", n.global_position)
	n.interact(_player)
	await _frames(5)
	var i := 0
	for k in 600:
		if not _talk.is_talking():
			break
		if _talk._choosing:
			_talk._chosen.emit(mini(picks[mini(i, picks.size() - 1)], _talk._choices.get_child_count() - 1))
			i += 1
		else:
			_talk._advance.emit()
		await _frames(2)
	await _frames(40)


func _in(b: String, x: float, z: float) -> Vector3:
	return _story._city_building(b).to_global(Vector3(x, City.WALK_TOP + 0.2, z))


func _to_shop() -> void:
	await _go(_q.shop_at() + Vector3.UP * 0.4)
	await _go(_in("StrangePotions", -2.6, 0.9))


func _view(from: Vector3, at: Vector3, label: String) -> void:
	if _dir == "":
		return
	_player.global_position = from
	_player.velocity = Vector3.ZERO
	await _frames(50)
	_look(at)
	await _frames(20)
	await _shot(label)


func _offer() -> void:
	GameState.player_class = GameState.PlayerClass.WITCH
	await _frames(30)
	_check("a Witch only gets a chat", _q.granny.dialogue_cue == "granny_witch")
	GameState.player_class = GameState.PlayerClass.KNIGHT
	var bench := GrannyQuest.BENCH
	await _go(bench + Vector3(2.0, 0.3, 0.3))
	_check("Granny's on her bench (%.1f m off)" % _q.granny.global_position.distance_to(bench), _q.granny.global_position.distance_to(bench) < 0.5)
	_check("a blue ! above Granny, nothing in the tracker yet", _icon(_q.granny) == "side_new" and _lines() == "")
	await _view(bench + Vector3(2.6, 0.3, 1.2), bench + Vector3(-0.3, 0.8, 0), "granny_1_bench")
	await _go(bench + Vector3(2.0, 0.3, 0.3))
	await _chat(_q.granny, [0, 1])
	_check("you can say not now", not GameState.get_flag("gq_started"))
	await _chat(_q.granny)
	_check("you said you'd look (%s)" % _lines(), _has("find Waldo and Nancy"))


func _shop() -> void:
	await _to_shop()
	_check("Waldo and Nancy are in their shop, an ! above Waldo", is_instance_valid(_q.nancy) and _icon(_q.waldo) == "side_new")
	await _view(_in("StrangePotions", 0, 8.5), _in("StrangePotions", 0, 0) + Vector3.UP * 2.2, "granny_2_front")
	await _view(_in("StrangePotions", 1.2, 4.0), _in("StrangePotions", -0.4, -3.0) + Vector3.UP * 1.3, "granny_3_shop")
	await _view(_in("StrangePotions", -3.0, 2.6), _in("StrangePotions", 5.0, -2.9) + Vector3.UP * 1.0, "granny_4_cauldron")
	await _to_shop()
	var shop: ShopData = (_story._city_building("StrangePotions").get_node("StrangePotions") as ShopCounter).shop
	_check("only legal potions so far", shop.for_sale() == (["mana_potion"] as Array[String]))
	await _chat(_q.waldo, [0, 0, 0])  # grandma, at home, then the first job
	_check("family now, and the first job (%s)" % _lines(), GameState.get_flag("gq_met") and GameState.get_flag("gq_thugs"))
	await _chat(_q.waldo, [0, 0])
	_check("the second one: a potion for the boar", GameState.get_flag("gq_boar") and Inventory.has("cure_potion"))
	await _chat(_q.waldo, [0, 0, 0])
	_check("and the third: the bottle", GameState.get_flag("gq_delivery") and Inventory.has("death_delivery"))
	_check("all three on the tracker (%s)" % _lines(), _has("0/3") and _has("go to the squat") and _has("find the boar") and _has("bring it to the witch"))
	_check("  with their markers (%d)" % QuestManager.side_targets.size(), QuestManager.side_targets.size() == 3)


## Hits them until they stay down.
func _beat(n: NPC) -> void:
	for i in 60:
		if n.health <= 0.0:
			return
		n.take_hit(Hit.make(20.0, Vector3.ZERO, _player, "fist"))
		await _frames(4)


func _fighting() -> int:
	return _q.thugs.filter(func(n: NPC) -> bool: return n.state == NPC.State.FIGHT).size()


func _thugs() -> void:
	await _go(_in("Squat", 0, 0.9))
	_check("seven thugs, the box isn't yours yet", _q.thugs.size() == 7 and _q.box.locked and _icon(_q.thugs[0]) == "side_new")
	await _view(_in("Squat", 0, 10.5), _in("Squat", 0, 0) + Vector3.UP * 2.0, "granny_5_squat")
	await _view(_in("Squat", 0.6, 4.2), _in("Squat", 0, -2.0) + Vector3.UP * 1.1, "granny_6_thugs")
	await _go(_in("Squat", 0, 0.9))
	PlayerStats.refill()
	await _chat(_q.thugs[0])
	await _frames(30)
	_check("they fight, three at a time (%d)" % _fighting(), _q.thugs[0].team == "hostile" and _fighting() == 3)
	# Lose: you wake up in the Hospital and can try again.
	PlayerStats.take_damage(9999.0, true)
	await _until(func() -> bool: return not _player.is_dead, 12.0)
	await _frames(180)
	_check("lose: you wake up in the Hospital (%.0f m)" % _player.global_position.distance_to(City.hospital_bed()), _player.global_position.distance_to(City.hospital_bed()) < 5.0)
	await _go(_in("Squat", 0, 0.9))
	_check("  the thugs are back, all well", _q.thugs.size() == 7 and _q.thugs_left() == 7 and _q.thugs[0].dialogue_cue == "thugs_start" and _q.thugs[0].team != "hostile")
	await _chat(_q.thugs[0], [1])
	for n: NPC in _q.thugs.duplicate():
		PlayerStats.refill()
		await _beat(n)
		await _frames(30)
		if n == _q.thugs[3]:
			_check("  the tracker counts (%s)" % _lines(), _has("beat the thugs, 4/7"))
	await _frames(60)
	_check("all seven down: take the box", _has("take the box") and not _q.box.locked)
	await _go(_in("Squat", 0, -1.6))
	_look(_q.box.global_position)
	await _frames(5)
	_check("  E takes it", _player._looked_at == _q.box)
	_q.box.interact(_player)
	await _frames(20)
	_check("  bring it back", Inventory.has("stolen_supplies") and _has("bring the box back"))
	await _to_shop()
	_check("  a blue X above Waldo", _icon(_q.waldo) == "side_done")
	var before: int = PlayerStats.money
	await _chat(_q.waldo)
	_check("30 silver (+%d), box gone" % (PlayerStats.money - before), PlayerStats.money - before == 30 and not Inventory.has("stolen_supplies"))


func _boar() -> void:
	await _go(GrannyQuest.boris_at() + Vector3(0, 0.5, 2.0))
	_check("a boar in the wood, with an !", is_instance_valid(_q.boris) and _q.boris.form == "boar" and _icon(_q.boris) == "side_new")
	_check("  on the ground (%.1f m)" % absf(_q.boris.global_position.y - GrannyQuest.boris_at().y), absf(_q.boris.global_position.y - GrannyQuest.boris_at().y) < 0.6)
	var road := RoadPath.centre(RoadRegion.boris_s())
	var off := (road - GrannyQuest.boris_at()).normalized()
	await _view(GrannyQuest.boris_at() + off * 5.0 + Vector3.UP * 0.4, GrannyQuest.boris_at() + Vector3.UP * 0.7, "granny_7_boar")
	await _go(GrannyQuest.boris_at() + off * 1.9 + Vector3.UP * 0.4)
	_q.boris.take_hit(Hit.make(20.0, Vector3.ZERO, _player, "fist"))
	_check("  you can't hurt him", _q.boris.health >= _q.boris.max_health)
	await _chat(_q.boris, [2])
	await _frames(40)
	_check("the potion: he's a man again, potion gone", _q.boris.form == "" and _q.boris.dialogue_cue == "boar_human" and not Inventory.has("cure_potion"))
	await _view(GrannyQuest.boris_at() + off * 2.4 + Vector3.UP * 0.4, GrannyQuest.boris_at() + Vector3.UP * 1.0, "granny_8_boris")
	await _go(GrannyQuest.boris_at() + off * 1.9 + Vector3.UP * 0.4)
	await _chat(_q.boris)
	_check("he's furious (%s)" % _lines(), _has("get another potion"))
	await _to_shop()
	await _chat(_q.waldo)
	_check("Nancy gives you a stronger one", Inventory.has("strong_boar_potion") and _has("give Boris the potion"))
	await _go(GrannyQuest.boris_at() + off * 1.9 + Vector3.UP * 0.4)
	_check("  a blue X above Boris", _icon(_q.boris) == "side_done")
	await _chat(_q.boris)
	await _frames(40)
	_check("he's a boar for ever", _q.boris.form == "boar" and not Inventory.has("strong_boar_potion"))
	await _chat(_q.boris)
	await _to_shop()
	var before: int = PlayerStats.money
	await _go(_in("StrangePotions", 0, -0.9))
	await _chat(_q.nancy)
	_check("30 silver, from Nancy this time (+%d)" % (PlayerStats.money - before), PlayerStats.money - before == 30)


func _delivery() -> void:
	var at := GrannyQuest.mildred_at()
	var off := (RoadPath.centre(RoadRegion.mildred_s()) - at).normalized()
	await _go(at + off * 1.9 + Vector3.UP * 0.4)
	_check("Mildred waits among the trees", is_instance_valid(_q.mildred) and _q.mildred.global_position.distance_to(at) < 1.0)
	await _view(at + off * 4.0 + Vector3.UP * 0.4, at + Vector3.UP * 1.3, "granny_9_mildred")
	await _go(at + off * 1.9 + Vector3.UP * 0.4)
	await _chat(_q.mildred)
	_check("she pays, then she attacks (%s)" % _lines(), Inventory.has("mildreds_money") and not Inventory.has("death_delivery") and _q.mildred.team == "hostile" and _has("beat Mildred"))
	_player.global_position = at + off * 6.0 + Vector3.UP * 0.5
	PlayerStats.refill()
	var health := PlayerStats.health
	await _until(func() -> bool: return PlayerStats.health < health, 6.0)
	_check("  her magic reaches you at %.1f m" % _player.global_position.distance_to(_q.mildred.global_position), PlayerStats.health < health and _player.global_position.distance_to(_q.mildred.global_position) > 3.0)
	# Run away: she has another go at you when you come back.
	await _go(at + off * 80.0 + Vector3.UP * 3.0)
	await _frames(40)
	await _go(at + off * 1.9 + Vector3.UP * 0.4)
	_check("run away and come back: she's waiting again", is_instance_valid(_q.mildred) and _q.mildred.dialogue_cue == "witch_again")
	await _chat(_q.mildred)
	PlayerStats.refill()
	await _beat(_q.mildred)
	await _frames(40)
	_check("beaten (%s)" % _lines(), GameState.get_flag("gq_witch_beaten") and _has("bring the money back"))
	await _to_shop()
	var before: int = PlayerStats.money
	await _chat(_q.waldo)
	_check("50 silver (+%d)" % (PlayerStats.money - before), PlayerStats.money - before == 50 and not Inventory.has("mildreds_money"))


func _thanks() -> void:
	_check("all three done (%s)" % _lines(), _lines() == "Granny: talk to Waldo" and _icon(_q.waldo) == "side_done")
	await _chat(_q.waldo)
	var shop: ShopData = (_story._city_building("StrangePotions").get_node("StrangePotions") as ShopCounter).shop
	_check("the illegal potions are for sale (%s)" % _lines(), shop.for_sale().size() == 5 and _has("good news"))
	if _dir != "":
		PlayerStats.money += 100
		_player.get_node("ShopUI").open(shop)
		await _frames(5)
		await _shot("granny_a_menu")
		_player.get_node("ShopUI").close()
		PlayerStats.money -= 100


func _drink(id: String) -> void:
	Inventory.add(id)
	QuickSlots.slots[0] = id
	_player.use_quick_slot(0)
	await _until(func() -> bool: return not _player.is_using_item, 5.0)
	await _frames(3)


func _potions() -> void:
	await _go(_in("StrangePotions", 0, 12.0))
	var strength := PlayerStats.get_stat("strength")
	var brains := PlayerStats.get_stat("intelligence")
	await _drink("rage_juice")
	_check("Rage Juice: +25 Strength", is_equal_approx(PlayerStats.get_stat("strength"), strength + 25.0))
	Buffs.remove_all("rage_juice")
	await _drink("big_brain_brew")
	_check("Big Brain Brew: +25 Intelligence", is_equal_approx(PlayerStats.get_stat("intelligence"), brains + 25.0))
	Buffs.remove_all("big_brain_brew")
	var eyes: float = _player._head.position.y
	await _drink("boar_potion")
	await _frames(60)
	_check("Boar Potion: low on the ground, no hands, no fighting", Player.is_boar() and _player._head.position.y < eyes - 0.5 and not _player._arms.visible and not _player.combat._can_fight())
	_player.rotation.y = _story._city_building("StrangePotions").global_rotation.y - PI * 0.5
	await _frames(5)
	await _shot("granny_b_boar_view")
	Input.action_press("move_forward")
	await _frames(40)
	var fast := Vector2(_player.velocity.x, _player.velocity.z).length()
	Input.action_release("move_forward")
	_check("  and fast (%.1f m/s)" % fast, fast > _player.walk_speed * 1.5)
	_look(_q.waldo.global_position)
	QuickSlots.slots[0] = "rage_juice"
	Inventory.add("rage_juice")
	_player.use_quick_slot(0)
	_check("  no potions either", not _player.is_using_item)
	Inventory.remove("rage_juice")
	Buffs.advance(60.0)
	await _frames(90)
	_check("  a minute later you're yourself again", not Player.is_boar() and is_equal_approx(_player._head.position.y, eyes) and _player._arms.visible)
	await _drink("instant_death")
	_check("Instant Death: there's a bit of a wait", not _player.is_dead and Buffs.has("instant_death"))
	await _frames(260)
	_check("  four seconds", _player.is_dead)
	await _until(func() -> bool: return not _player.is_dead, 12.0)
	await _frames(180)
	_check("  you wake up in the Hospital", _player.global_position.distance_to(City.hospital_bed()) < 5.0)


func _sweater() -> void:
	await _go(GrannyQuest.BENCH + Vector3(1.9, 0.3, 0.3))
	_check("a blue X above Granny", _icon(_q.granny) == "side_done")
	await _chat(_q.granny)
	_check("Grandma's Knitted Sweater", GameState.get_flag("gq_done") and Inventory.has("grandmas_sweater_knight") and _lines() == "")
	var strength := PlayerStats.get_stat("strength")
	var charisma := PlayerStats.get_stat("charisma")
	_check("  wear it: +10 Strength, -1 Charisma", Equipment.equip("grandmas_sweater_knight") and is_equal_approx(PlayerStats.get_stat("strength"), strength + 10.0) and is_equal_approx(PlayerStats.get_stat("charisma"), charisma - 1.0))
	var item := Database.get_item("grandmas_sweater_knight")
	print("        ", ", ".join(ModifierText.lines(item.modifiers, item.multipliers)))
	GameState.set_flag("jobs_open")
	QuestManager.take_job("parcel_gas")
	QuestManager.add_job_progress()
	var before: int = PlayerStats.money
	var pay: int = QuestManager.hand_in()
	_check("  a 15 silver job pays %d" % pay, pay == 23 and PlayerStats.money - before == 23)
	Equipment.unequip(ItemData.Slot.CHEST)
	_check("  take it off and it's 15 again", is_equal_approx(PlayerStats.reward_multiplier, 1.0))
	var wizard := Database.get_item("grandmas_sweater_wizard")
	_check("a Wizard's has Intelligence, and a Knight can't wear it", wizard.modifiers.intelligence == 10.0 and Equipment.why_cant_equip(wizard) != "")
	await _chat(_q.granny)
	_check("she only gives you one", Inventory.count("grandmas_sweater_knight") == 1)
