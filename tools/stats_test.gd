extends SceneTree
## Headless test of stats, equipment and buffs (Phase 2). Run from the project folder with:
##   godot --headless --script res://tools/stats_test.gd
## Every check matches a rule in docs/GDD.md section 5.

var _failures: int = 0
var S: Node  # PlayerStats
var E: Node  # Equipment
var B: Node  # Buffs
var I: Node  # Inventory
var G: Node  # GameState


func _initialize() -> void:
	await process_frame
	var r := get_root()
	S = r.get_node("PlayerStats")
	E = r.get_node("Equipment")
	B = r.get_node("Buffs")
	I = r.get_node("Inventory")
	G = r.get_node("GameState")
	# Freeze real-time ticking so only advance() moves timers.
	B.process_mode = Node.PROCESS_MODE_DISABLED
	S.process_mode = Node.PROCESS_MODE_DISABLED

	_test_start()
	_reset(); _test_class_locks()
	_reset(); _test_buff_stats()
	_reset(); _test_timers()
	_reset(); _test_multipliers()
	_reset(); _test_save_load()
	_reset(); _test_text()

	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _reset() -> void:
	B.clear()
	I.items = {}
	G.set_player_class(0)
	E.reset_to_starting_outfit()
	S.refill()


func _test_start() -> void:
	_eq("starting max Health", S.max_health, 100.0)
	_eq("starting max Energy", S.max_energy, 200.0)
	_eq("starting max Mana", S.max_mana, 150.0)
	_eq("starting silver", S.money, 0)
	_check("wearing the 4 starting rags", E.slots.values().size() == 4 and "rag_chestpiece" in E.slots.values()
		and "rag_legs" in E.slots.values() and "cheap_belt" in E.slots.values() and "broken_boots" in E.slots.values())
	_check("head and hands start empty", E.get_equipped(1) == null and E.get_equipped(2) == null)
	for stat: String in ["strength", "stamina", "intelligence", "charisma", "corruption"]:
		_eq("rags give no %s" % stat, S.get_stat(stat), 0.0)


func _test_class_locks() -> void:
	I.add("debug_knight_helmet")
	_check("no class: can't wear a Knight helmet", not E.equip("debug_knight_helmet"))
	G.set_player_class(2)  # Wizard
	_check("Wizard: can't wear a Knight helmet", not E.equip("debug_knight_helmet"))
	G.set_player_class(1)  # Knight
	_check("Knight: can wear a Knight helmet", E.equip("debug_knight_helmet"))
	_check("helmet left the bag", not I.has("debug_knight_helmet"))
	_eq("helmet +20 Health, +15 from its 3 Stamina", S.max_health, 135.0)
	_eq("helmet +3 Stamina -> max Energy 230", S.max_energy, 230.0)
	_eq("+3 Stamina -> Energy regen 18/s", S.energy_regen, 18.0)
	G.set_player_class(2)
	_check("switching class takes the helmet off", E.get_equipped(1) == null and I.has("debug_knight_helmet"))
	_eq("Health back to 100", S.max_health, 100.0)
	I.add("debug_leather_jacket")
	_check("anyone can wear a jacket", E.equip("debug_leather_jacket"))
	_check("the rag chestpiece went back in the bag", I.has("rag_chestpiece"))
	_eq("jacket +2 Charisma", S.get_stat("charisma"), 2.0)
	_check("take off the jacket", E.unequip(3))
	_eq("Charisma back to 0", S.get_stat("charisma"), 0.0)


func _test_buff_stats() -> void:
	B.add("silk_road_smokes")
	_eq("smokes +1 Charisma", S.get_stat("charisma"), 1.0)
	_eq("smokes -1 Stamina: -10 max Energy", S.max_energy, 190.0)
	_eq("smokes leave max Mana alone", S.max_mana, 150.0)
	_check("Energy is cut to the new max", S.energy <= S.max_energy)
	B.clear()
	for i in 7:
		B.add("beer")
	_eq("7 beers count as 7", B.count("beer"), 7)
	_eq("beer Strength tops out at +5 (and +5 for being this drunk)", S.get_stat("strength"), 10.0)
	B.clear()
	B.add("magic_burger")
	B.add("magic_burger")
	_eq("2 burgers stack: +6/s Health regen", S.health_regen, 6.0)
	_eq("burgers leave Mana regen alone", S.mana_regen, 5.0)
	B.clear()
	B.add("failed_flirt")
	# +15 max Mana, but -1 Intelligence also takes 10 max Mana: 150 + 15 - 10 = 155.
	_eq("failed flirt: net +5 max Mana", S.max_mana, 155.0)
	_eq("failed flirt: -1 Charisma", S.get_stat("charisma"), -1.0)
	_eq("failed flirt: -1 Strength", S.get_stat("strength"), -1.0)
	_eq("failed flirt: -1 Intelligence", S.get_stat("intelligence"), -1.0)


func _test_timers() -> void:
	B.add("silk_road_smokes")
	B.advance(599.0)
	_check("smokes still on at 9:59", B.has("silk_road_smokes"))
	B.advance(2.0)
	_check("smokes gone after 10 min", not B.has("silk_road_smokes"))
	_eq("max Energy back to 200", S.max_energy, 200.0)

	B.add("energy_drink")
	_eq("energy drink leaves max Energy alone", S.max_energy, 200.0)
	_eq("energy drink doubles Energy regen", S.energy_regen, 30.0)
	B.advance(600.0)
	_check("energy drink ends after 10 min", not B.has("energy_drink"))
	_check("Sugar Crash starts", B.has("sugar_crash"))
	_eq("Sugar Crash -50 max Energy", S.max_energy, 150.0)
	_eq("Sugar Crash -5/s regen", S.energy_regen, 10.0)
	B.advance(300.0)
	_check("Sugar Crash ends after 5 min", not B.has("sugar_crash"))

	B.add("energy_drink")
	B.advance(650.0)
	_check("skip 10:50: in the crash with 4:10 left", B.has("sugar_crash") and is_equal_approx(B.active[0].remaining, 250.0))
	B.clear()
	B.add("energy_drink")
	B.advance(1800.0)
	_check("sleep 30 min: drink and crash both over", B.active.is_empty())

	B.add("beer")
	B.advance(300.0)
	B.add("beer")
	B.advance(301.0)
	_eq("beers wear off one at a time", B.count("beer"), 1)

	B.add("fat")
	B.advance(100000.0)
	_check("Fat has no timer", B.has("fat"))


func _test_multipliers() -> void:
	B.add("hangover")
	_eq("Hangover halves max Energy", S.max_energy, 100.0)
	_eq("Hangover -5/s regen", S.energy_regen, 10.0)
	B.clear()
	B.add("full")
	_eq("Full: 15% slower", S.move_speed_multiplier, 0.85)
	_eq("Full: +5/s Health regen", S.health_regen, 5.0)
	B.add("fat")
	_eq("Full + Fat: slowdowns multiply", S.move_speed_multiplier, 0.85 * 0.85)
	B.clear()
	B.add("filled")
	_eq("Filled: 30% slower", S.move_speed_multiplier, 0.7)
	B.clear()
	G.set_player_class(1)
	I.add("debug_knight_helmet")
	E.equip("debug_knight_helmet")
	B.add("hangover")
	_eq("Hangover halves after gear: (200 + 30) / 2", S.max_energy, 115.0)
	S.refill()
	_eq("3 Stamina: 3% less damage", S.take_damage(100.0), 97.0)
	I.add("debug_sword")
	E.equip("debug_sword")
	_eq("+5 Strength: 125% melee damage", S.melee_damage_multiplier, 1.25)


func _test_save_load() -> void:
	G.set_player_class(1)
	I.add("debug_knight_helmet")
	E.equip("debug_knight_helmet")
	B.add("beer")
	B.add("beer")
	B.add("energy_drink")
	B.advance(120.0)
	S.money = 250
	S.refill()
	var save_system: Node = get_root().get_node("SaveSystem")
	save_system.save_dir = "user://test_saves/"
	_check("save", save_system.save_game())
	_reset()
	S.money = 0
	_check("load", save_system.load_game())
	_check("helmet back on", E.get_equipped(1) != null and E.get_equipped(1).id == "debug_knight_helmet")
	_eq("2 beers back", B.count("beer"), 2)
	_check("timers kept (8:00 left)", is_equal_approx(B.active[0].remaining, 480.0))
	_eq("max Energy with drink and helmet", S.max_energy, 230.0)
	_eq("Energy bar restored full, not cut short", S.energy, 230.0)
	_eq("silver restored", S.money, 250)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_system.quick_path()))


func _test_text() -> void:
	var lines: PackedStringArray = ModifierText.lines({"charisma": 1.0, "max_energy": -10.0, "energy_regen": 5.0}, {"move_speed": 0.85, "max_energy": 0.5})
	_eq("effect text", ", ".join(lines), "+1 Charisma, -10 Max Energy, +5/s Energy regen, -15% Movement speed, Max Energy halved")
	_eq("money text", ModifierText.money(250), "2 gold 50 silver")
	_eq("money text, silver only", ModifierText.money(15), "15 silver")
	_eq("timer text", ModifierText.duration(599.2), "10:00")


func _eq(label: String, got: Variant, want: Variant) -> void:
	var ok: bool
	if typeof(got) == TYPE_FLOAT or typeof(want) == TYPE_FLOAT:
		ok = absf(float(got) - float(want)) < 0.001
	else:
		ok = got == want
	_check("%s (got %s)" % [label, str(got)] if not ok else label, ok)


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1
