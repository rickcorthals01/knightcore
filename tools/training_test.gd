extends SceneTree
## Headless test of class training (Phase 22): mentors open in order, one lesson per mentor per day,
## ranks, the joining gift, the tracker line and saving. Run from the project folder with:
##   godot --headless --path . --script res://tools/training_test.gd

var _failures := 0
var T: Node
var G: Node
var C: Node
var I: Node
var E: Node


func _initialize() -> void:
	await process_frame
	var r := get_root()
	T = r.get_node("Training")
	G = r.get_node("GameState")
	C = r.get_node("Clock")
	I = r.get_node("Inventory")
	E = r.get_node("Equipment")
	C.process_mode = Node.PROCESS_MODE_DISABLED
	T.reset()
	C.day = 1
	G.set_player_class(0)
	_check("no class: no rank, no mentors", T.rank() == "" and T.mentors().is_empty())
	# Knight.
	G.set_player_class(1)
	_check("a new Knight is a Trainee", T.rank() == "Trainee")
	_check("no lessons until the story opens a mentor", T.ready_mentors().is_empty() and T.lesson_text() == "")
	for m: Dictionary in T.mentors():
		T.open(m.id)
	_check("EnergyKnight first", T.ready_mentors().size() == 1 and T.ready_mentors()[0].id == "energyknight")
	_check("the tracker line", T.lesson_text() == "Lesson: EnergyKnight, Knight Hall" and T.lesson_place() == "Knight Hall")
	_check("his first lesson is blocking", T.next_lesson("energyknight") == "block")
	T.complete("energyknight", "block")
	_check("one lesson a day", not T.lesson_ready("energyknight") and T.lesson_text() == "")
	var ranks: Array = []
	T.ranked_up.connect(func(rk: String) -> void: ranks.append(rk))
	for l: String in ["parry", "dodge", "heavy"]:
		C.day += 1
		_check("next day: %s" % l, T.lesson_ready("energyknight") and T.next_lesson("energyknight") == l)
		T.complete("energyknight", l)
	_check("four lessons: Squire", T.rank() == "Squire" and ranks == ["Squire"])
	_check("  and Steve opens straight away (one lesson per mentor per day)", T.lesson_ready("steve") and not T.lesson_ready("lance"))
	for pair: Array in [["steve", "guns"], ["steve", "ammo"], ["lance", "lancing"], ["lance", "courting"], ["rollo", "drive"]]:
		C.day += 1
		T.complete(pair[0], pair[1])
	_check("all mentors: Knight-in-Waiting", T.rank() == "Knight-in-Waiting")
	G.set_flag("knighted")
	_check("knighted by the King: Knight", T.rank() == "Knight")
	G.set_flag("knighted", false)
	# Joining gift.
	I.remove("knight_helmet", I.count("knight_helmet"))
	_check("the joining gift is the helmet", T.give_joining_gift() == "knight_helmet" and I.has("knight_helmet"))
	_check("  only once", T.give_joining_gift() == "")
	_check("  and a Knight can wear it", E.equip("knight_helmet"))
	_check("  even when worn, no second one", T.give_joining_gift() == "")
	E.unequip(1)
	I.remove("knight_helmet", I.count("knight_helmet"))
	# Saving.
	var data: Dictionary = JSON.parse_string(JSON.stringify(T.to_save_data()))
	T.reset()
	_check("reset: back to Trainee", T.rank() == "Trainee")
	T.from_save_data(data)
	_check("loading brings lessons back", T.rank() == "Knight-in-Waiting" and T.has_done("steve", "ammo"))
	# Wizard.
	T.reset()
	G.set_player_class(2)
	T.open("archibald")
	_check("a new Wizard is an Apprentice, with Archibald's lesson ready", T.rank() == "Apprentice" and T.lesson_text() == "Lesson: Archibald, Wizard Guild")
	for l: String in ["mana", "teleportation", "divination", "conjuration", "transfiguration"]:
		C.day += 1
		T.complete("archibald", l)
	_check("five lessons: Wizard", T.rank() == "Wizard")
	_check("Wizard gift: the hat", T.give_joining_gift() == "wizard_hat")
	I.remove("wizard_hat", I.count("wizard_hat"))
	# Witch.
	T.reset()
	G.set_player_class(3)
	_check("a new Witch is an Initiate", T.rank() == "Initiate")
	G.set_flag("witch_maiden")
	_check("after the ritual: Maiden", T.rank() == "Maiden")
	G.set_flag("witch_full")
	_check("at Dancing Hill: Witch", T.rank() == "Witch")
	G.set_flag("witch_maiden", false)
	G.set_flag("witch_full", false)
	T.reset()
	G.set_player_class(0)
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1
