extends SceneTree
## Headless test of eating, drinking and smoking (Phase 4). Every check matches GDD 5.3 to 5.5.
##   godot --headless --script res://tools/consume_test.gd

var _failures: int = 0
var B: Node  # Buffs
var Con: Node  # Consumption
var I: Node  # Inventory
var S: Node  # PlayerStats
var C: Node  # Clock
var Q: Node  # QuickSlots
var E: Node  # EventBus


func _initialize() -> void:
	await process_frame
	var r := get_root()
	B = r.get_node("Buffs")
	Con = r.get_node("Consumption")
	I = r.get_node("Inventory")
	S = r.get_node("PlayerStats")
	C = r.get_node("Clock")
	Q = r.get_node("QuickSlots")
	E = r.get_node("EventBus")
	B.process_mode = Node.PROCESS_MODE_DISABLED
	C.process_mode = Node.PROCESS_MODE_DISABLED

	_reset(); _test_quick_slots()
	_reset(); _test_drunk_levels()
	_reset(); _test_vomit_and_blackout()
	_reset(); _test_vomit_sizes()
	_reset(); _test_hangover_from_sleep()
	_reset(); _test_overeating()

	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _reset() -> void:
	B.clear()
	I.items = {}
	for i in 4:
		Q.slots[i] = ""
	C.day = 1
	C.stage = C.Stage.MORNING
	C.stage_time = 0.0


func _sleep() -> void:
	E.going_to_sleep.emit()
	C.skip_stages(3)
	E.woke_up.emit()


func _test_quick_slots() -> void:
	_check("using something you don't have does nothing", Con.consume("beer") == "none" and not B.has("beer"))
	I.add("beer", 3)
	_check("a new consumable goes in the first empty slot", Q.slots[0] == "beer")
	I.add("magic_burger", 1)
	_check("the next one in slot 2", Q.slots[1] == "magic_burger")
	I.add("debug_sword")
	_check("gear doesn't go in quick slots", not "debug_sword" in Q.slots)
	Q.assign(3, "beer")
	_check("moving beer to slot 4 empties slot 1", Q.slots[0] == "" and Q.slots[3] == "beer")
	_check("a smoke costs 1 from the bag", I.add("silk_road_smokes", 2) == null and Con.consume("silk_road_smokes") == "" and I.count("silk_road_smokes") == 1)
	_check("...and gives its buff", B.has("silk_road_smokes"))
	var data: Dictionary = JSON.parse_string(JSON.stringify(Q.to_save_data()))
	Q.slots[3] = ""
	Q.from_save_data(data)
	_check("quick slots save and load", Q.slots[3] == "beer")


func _drink(n: int) -> void:
	for i in n:
		Con.consume("beer")


func _test_drunk_levels() -> void:
	I.add("beer", 20)
	_drink(1)
	_check("1 beer: drunk level 1 (Tipsy)", Con.drunk_level == 1 and B.has("drunk_1"))
	_drink(2)
	_check("3 beers: level 2, +5/s Energy regen, +2/s per beer (26/s)", Con.drunk_level == 2 and is_equal_approx(S.energy_regen, 26.0) and is_equal_approx(S.mana_regen, 11.0))
	_drink(2)
	_check("5 beers: level 3, +5 Stamina", Con.drunk_level == 3 and is_equal_approx(S.get_stat("stamina"), 5.0))
	_check("5 beers: +5 Charisma", is_equal_approx(S.get_stat("charisma"), 5.0))
	_drink(2)
	_check("7 beers: level 4, +5 Strength", Con.drunk_level == 4 and is_equal_approx(S.get_stat("strength"), 5.0))
	_check("7 beers: Charisma still +5", is_equal_approx(S.get_stat("charisma"), 5.0))
	_drink(3)
	_check("10 beers: level 5 (Wasted)", Con.drunk_level == 5 and B.has("drunk_5"))
	_check("10 beers: +15 Strength", is_equal_approx(S.get_stat("strength"), 15.0))
	# +10/s from the tier, +5 Stamina gives +5/s, beer +2/s each up to 5: 15 + 10 + 5 + 10 = 40.
	_check("10 beers: 40/s Energy regen (tier, Stamina and 5 beers)", is_equal_approx(S.energy_regen, 40.0))
	_check("only one drunk level shown at a time", B.count("drunk_1") + B.count("drunk_2") + B.count("drunk_3") + B.count("drunk_4") + B.count("drunk_5") == 1)
	_check("the 11th beer: vomit", Con.consume("beer") == "vomit")
	_check("the 11th beer is used up, not added", I.count("beer") == 9 and B.count("beer") == 10)
	# Beers wear off one by one and the level follows.
	B.clear()
	_drink(3)
	B.advance(300.0)
	_drink(2)
	_check("5 beers (3 older): level 3", Con.drunk_level == 3)
	B.advance(301.0)
	_check("the 3 older ones wear off: 2 beers, level 1", B.count("beer") == 2 and Con.drunk_level == 1)
	B.advance(300.0)
	_check("all worn off: sober", Con.drunk_level == 0 and B.active.is_empty())


func _test_vomit_and_blackout() -> void:
	I.add("beer", 11)
	_drink(10)
	B.add("fat")
	var effect: Dictionary = Con.vomit()
	_check("big vomit: 20 damage, -10 Mana, -15 Energy", effect.damage == 20.0 and effect.mana == 10.0 and effect.energy == 15.0)
	_check("vomiting clears your buffs", B.count("beer") == 0 and Con.drunk_level == 0)
	_check("...but Fat stays", B.has("fat") and B.active.size() == 1)
	Con.black_out()
	_check("blackout: same day, 2 stages later (Morning -> Afternoon)", C.day == 1 and C.stage == C.Stage.AFTERNOON)
	_check("you wake with a Hangover", B.has("hangover"))
	_check("the Hangover has its full 30 minutes", is_equal_approx(B.active[B.active.size() - 1].remaining, 1800.0))
	_check("Hangover halves max Energy (Fat doesn't touch it)", is_equal_approx(S.max_energy, 100.0))


func _test_vomit_sizes() -> void:
	B.add("silk_road_smokes")
	var e1: Dictionary = Con.vomit()
	_check("1 buff: 10 damage only", e1.damage == 10.0 and e1.mana == 0.0 and e1.energy == 0.0)
	B.add("silk_road_smokes")
	B.add("magic_burger")
	var e2: Dictionary = Con.vomit()
	_check("2 buffs: 15 damage, -5 Mana", e2.damage == 15.0 and e2.mana == 5.0 and e2.energy == 0.0)
	for i in 6:
		B.add("magic_burger")
	var e3: Dictionary = Con.vomit()
	_check("more than 3 buffs: capped at the 3-buff vomit", e3.damage == 20.0)
	Con.black_out()
	_check("no Hangover without beer", not B.has("hangover"))


func _test_hangover_from_sleep() -> void:
	I.add("beer", 10)
	_drink(4)
	_sleep()
	_check("sleeping with 4 beers: no Hangover", not B.has("hangover"))
	B.clear()
	_drink(5)
	_sleep()
	_check("sleeping with 5 beers: Hangover", B.has("hangover"))
	_check("...and the beers wore off while you slept", B.count("beer") == 0)


func _test_overeating() -> void:
	I.add("magic_burger", 10)
	Con.consume("magic_burger")
	Con.consume("magic_burger")
	_check("2 burgers: not Full yet", not B.has("full"))
	Con.consume("magic_burger")
	_check("3 burgers: Full", B.has("full"))
	_check("Full: 15% slower, +5/s Health regen on top of 3 burgers (14/s)", is_equal_approx(S.move_speed_multiplier, 0.85) and is_equal_approx(S.health_regen, 14.0))
	Con.consume("magic_burger")
	_check("4 burgers: still just Full", B.has("full") and not B.has("filled"))
	Con.consume("magic_burger")
	_check("5 burgers: Filled replaces Full", B.has("filled") and not B.has("full"))
	_check("Filled: 30% slower", is_equal_approx(S.move_speed_multiplier, 0.7))
	_sleep()
	_check("sleeping while Filled: you wake up Fat", B.has("fat"))
	_check("Fat: 15% slower, -5/s Energy regen", is_equal_approx(S.move_speed_multiplier, 0.85) and is_equal_approx(S.energy_regen, 10.0))
	B.add_walked(499.0)
	_check("499 m walked: still Fat", B.has("fat"))
	B.add_walked(1.0)
	_check("500 m walked: Fat gone", not B.has("fat"))
	B.clear()
	B.add("filled")
	B.advance(1700.0)
	_sleep()
	_check("Filled running out during sleep still makes you Fat", B.has("fat"))


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1
