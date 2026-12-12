extends SceneTree
## Quick headless check that the core systems load and that save/load round-trips.
## Run from the project folder with:
##   godot --headless --script res://tools/smoke_test.gd
## Prints PASS or FAIL lines and exits with code 1 if anything failed.

var _failures: int = 0


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1


func _initialize() -> void:
	# Autoloads are added to the tree before the first frame.
	await process_frame
	var r := get_root()
	for autoload: String in ["EventBus", "ContentSettings", "GameSettings", "Database", "GameState", "Clock",
			"Equipment", "Buffs", "Consumption", "QuickSlots", "UIManager", "PlayerStats",
			"Inventory", "Relationships", "QuestManager", "SaveSystem", "DialogueManager"]:
		_check("autoload %s exists" % autoload, r.has_node(autoload))

	var inventory: Node = r.get_node("Inventory")
	var stats: Node = r.get_node("PlayerStats")
	var game_state: Node = r.get_node("GameState")
	var relationships: Node = r.get_node("Relationships")
	var clock: Node = r.get_node("Clock")
	var save_system: Node = r.get_node("SaveSystem")
	save_system.save_dir = "user://test_saves/"

	inventory.add("cigarette", 3)
	_check("remove 1 cigarette", inventory.remove("cigarette", 1))
	_check("can't remove more than you have", not inventory.remove("cigarette", 99))
	stats.money = 42
	game_state.set_flag("tessa_got_cigs")
	relationships.change_affection("tessa", 150)
	_check("affection clamps at 100", relationships.get_affection("tessa") == 100)
	clock.stage = clock.Stage.NIGHT

	_check("save_game", save_system.save_game())
	inventory.items = {}
	stats.money = 0
	game_state.flags = {}
	relationships.affection = {}
	clock.stage = clock.Stage.MORNING
	_check("load_game", save_system.load_game())
	_check("cigarettes restored as int 2", inventory.count("cigarette") == 2 and typeof(inventory.items["cigarette"]) == TYPE_INT)
	_check("money restored as int 42", stats.money == 42 and typeof(stats.money) == TYPE_INT)
	_check("flag restored", game_state.get_flag("tessa_got_cigs") == true)
	_check("affection restored", relationships.get_affection("tessa") == 100)
	_check("clock restored, is night", clock.stage == clock.Stage.NIGHT and clock.is_night())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_system.quick_path()))

	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
