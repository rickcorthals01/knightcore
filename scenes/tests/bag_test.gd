extends Node
## The bag screen (GDD §46): endless pages with the arrows, stacks of 10, quest items, wearing, using, dropping,
## the 4 quick slots, the box that tells you about things, and Q/E to the other screens.
##   godot --screen 1 --path . --fixed-fps 60 res://scenes/tests/bag_test.tscn -- <folder for pictures>

var _room: Node3D
var _player: Player
var _screen: CanvasLayer
var _fails := 0
var _dir := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.get_cmdline_user_args().is_empty():
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.day = 4
	Clock.set_stage(Clock.Stage.EVENING)
	Player.pretend_captured = true
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	_room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_room)
	_player = _room.get_node("Player")
	_screen = _player.get_node("CharacterScreen")
	await _frames(10)
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	_pictures()
	await _wear_and_use()
	await _pages()
	await _quick_slots()
	await _drop()
	await _tabs()
	await _rarity()
	await _full_house()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _pictures() -> void:
	var missing := PackedStringArray()
	for folder: String in ["class", "consumables", "debug", "hunting", "quest", "starter"]:
		for f in DirAccess.get_files_at("res://data/items/" + folder):
			var item := Database.get_item(f.get_basename())
			if item and item.picture() == null:
				missing.append(item.id)
	for f in DirAccess.get_files_at("res://data/buffs"):
		var buff := Database.get_buff(f.get_basename())
		if buff and buff.picture() == null:
			missing.append(buff.id)
	_check("every item and buff has a picture (%s)" % ", ".join(missing), missing.is_empty())


func _wear_and_use() -> void:
	Inventory.items.clear()
	Inventory.add("knight_helmet")
	Inventory.add("wolf_coat")
	Inventory.add("wizard_hat")
	Inventory.add("apple", 2)
	await _key(KEY_C)
	_check("C opens it and pauses the game", _screen.visible and get_tree().paused)
	_check("the apples went in quick slot 1, not in the bag", _screen._quick[0].id == "apple" and _find("apple") == null)
	await _click(_find("knight_helmet"))
	_check("click: the helmet is on", Equipment.slots.get(ItemData.Slot.HEAD, "") == "knight_helmet" and _screen._gear[0].id == "knight_helmet" and _find("knight_helmet") == null)
	await _point(_find("wolf_coat"))
	_check("point at a coat: the difference in green", _screen._about_name.text == "Wolf Coat" and "+25" in _screen._about.get_parsed_text() and "#80e07a" in _screen._about.text)
	await _click(_find("wizard_hat"))
	_check("a Knight can't wear the Wizard Hat, and it says why", Equipment.slots[ItemData.Slot.HEAD] == "knight_helmet" and "Only for: Wizard" in _screen._about.get_parsed_text())
	await _click(_screen._gear[0])
	_check("click what you wear: back in the bag", not Equipment.slots.has(ItemData.Slot.HEAD) and _find("knight_helmet") != null)
	await _click(_screen._quick[0])
	_check("click an apple: the screen closes and you eat it", not _screen.visible and not get_tree().paused and _player.is_using_item)
	await _seconds(2.5)
	_check("  one left, and it works", Inventory.count("apple") == 1 and Buffs.has("apple"))


func _pages() -> void:
	Inventory.items.clear()
	Inventory.add("boar_pelt", 23)
	Inventory.add("parcel")
	Inventory.add("car_keys")
	_screen.open()
	await _frames(3)
	_check("23 pelts: 10, 10 and 3", _amounts("boar_pelt") == [10, 10, 3])
	_check("one page: both arrows are off", _screen._back.disabled and _screen._next.disabled and _screen._page_label.text == "1 / 1")
	_check("quest items aren't in the bag", _find("parcel") == null and _screen._quest_count.text == "2")
	await _click(_screen._quest_title)
	_check("their own page shows them", _find("parcel") != null and _find("car_keys") != null and _find("boar_pelt") == null)
	await _click(_screen._bag_title)
	Inventory.add("boar_pelt", 1000)
	await _frames(2)
	_check("1023 pelts fit: 103 squares on 5 pages", Inventory.stacks().size() == 103 and _screen._page_label.text == "1 / 5")
	await _click(_screen._next)
	_check("the right arrow: page 2", _screen.page == 1 and _screen._page_label.text == "2 / 5")
	for i in 3:
		await _click(_screen._next)
	_check("the last page: 7 squares, no further", _screen.page == 4 and _filled() == 7 and _screen._next.disabled)
	await _click(_screen._back)
	_check("the left arrow: page 4", _screen.page == 3)
	for i in 1:
		await _click(_screen._next)
	Inventory.remove("boar_pelt", 1000)
	await _frames(2)
	_check("the pages you don't need go", _screen.page == 0 and _screen._page_label.text == "1 / 1")
	var saved := Inventory.to_save_data()
	Inventory.from_save_data(saved)
	_check("saves hold it all", Inventory.count("boar_pelt") == 23 and Inventory.count("parcel") == 1)
	_screen.close()


func _quick_slots() -> void:
	Inventory.items.clear()
	for i in 4:
		QuickSlots.clear_slot(i)
	for id: String in ["beer", "magic_burger", "energy_drink", "silk_road_smokes", "mana_potion"]:
		Inventory.add(id, 12 if id == "beer" else 3)
	_screen.open()
	await _frames(3)
	_check("12 beers: 10 in the quick slot, 2 in the bag", _screen._quick[0].amount == 10 and _amounts("beer") == [2])
	await _point(_find("mana_potion"))
	await _key(KEY_2)
	_check("point at the potion, press 2: in quick slot 2", QuickSlots.slots[1] == "mana_potion" and _screen.visible and _find("mana_potion") == null)
	_check("  the burgers are back in the bag", _find("magic_burger") != null)
	_screen._quick[3]._drop_data(Vector2.ZERO, _find("magic_burger"))
	await _frames(2)
	_check("drag the burgers to 4", QuickSlots.slots[3] == "magic_burger")
	_screen._quick[0]._drop_data(Vector2.ZERO, _screen._quick[3])
	await _frames(2)
	_check("drag 4 to 1: they swap", QuickSlots.slots[0] == "magic_burger" and QuickSlots.slots[3] == "beer")
	await _click(_screen._quick[0], MOUSE_BUTTON_RIGHT)
	_check("right-click: out of the slot, back in the bag", QuickSlots.slots[0] == "" and _find("magic_burger") != null)
	_screen.close()


func _drop() -> void:
	Inventory.items.clear()
	for id: String in ["kings_sword", "wolf_coat"]:
		Inventory.add(id)
	Inventory.add("boar_pelt", 13)
	_screen.open()
	await _frames(3)
	await _click(_find("boar_pelt"), MOUSE_BUTTON_RIGHT)
	var things := _room.get_children().filter(func(n: Node) -> bool: return n is Pickup)
	_check("right-click: a stack of 10 on the ground", Inventory.count("boar_pelt") == 3 and things.size() == 1 and (things[0] as Pickup).amount == 10)
	await _click(_find("kings_sword"), MOUSE_BUTTON_RIGHT)
	_check("what no shop sells stays with you", Inventory.has("kings_sword") and "Can't drop" in _screen._about.get_parsed_text())
	_screen.close()
	await _frames(5)
	if things.size() == 1:
		var p := things[0] as Pickup
		_check("  it lies in front of you, on the floor (%.1f m)" % p.global_position.distance_to(_player.global_position), p.global_position.distance_to(_player.global_position) < 1.5 and absf(p.global_position.y) < 0.3 and p.prompt == "Take Boar Pelt x10")
		p.interact(_player)
		await _frames(2)
		_check("  E takes all 10 back", Inventory.count("boar_pelt") == 13 and not is_instance_valid(p))


func _tabs() -> void:
	Inventory.remove("personal_orb", Inventory.count("personal_orb"))
	var quests: CanvasLayer = _player.get_node("HUD/QuestLog")
	var spells: CanvasLayer = _player.get_node("SpellBook")
	var orb: OrbUI = _player.get_node("OrbUI")
	await _key(KEY_C)
	await _key(KEY_E)
	_check("E: the quests", quests.visible and not _screen.visible and get_tree().paused)
	await _key(KEY_E)
	_check("E: your spells", spells.visible and not quests.visible and get_tree().paused)
	await _key(KEY_E)
	_check("no orb yet: round to the character screen", _screen.visible and not orb.is_open())
	Inventory.add("personal_orb")
	await _key(KEY_Q)
	_check("with the orb, Q: the orb", orb.is_open() and not _screen.visible)
	await _key(KEY_E)
	await _click(_screen._tabs[1])
	_check("clicking a tab works too", quests.visible and not _screen.visible)
	quests.close()
	await _frames(2)
	_check("closed: the game goes on, and Q is your weapon again", not get_tree().paused and _player.get_node("MenuTabs").now() == -1)
	await _key(KEY_C)
	await _key(KEY_X)
	_check("X: wait asks first", _screen.asking_wait())
	_screen.answer_wait(false)
	_screen.close()


## Borders by how rare it is, names by whose it is.
func _rarity() -> void:
	Inventory.items.clear()
	var sorts := {"rag_legs": "Trash", "boar_pelt": "Common", "knight_helmet": "Uncommon", "wolf_coat": "Rare", "broodmother_veil": "Epic", "kings_sword": "Legendary"}
	for id: String in sorts:
		Inventory.add(id)
	Inventory.add("wizard_hat")
	Inventory.add("parcel")
	_screen.open()
	await _frames(3)
	for id: String in sorts:
		await _point(_find(id))
		var item := Database.get_item(id)
		_check("%s: %s" % [item.display_name, sorts[id]], _screen._about_kind.text.begins_with(sorts[id]) and _find(id)._frame.rarity == item.rarity)
	for pair: Array in [["knight_helmet", 1], ["wizard_hat", 2], ["broodmother_veil", 3]]:
		await _point(_find(pair[0]))
		_check("%s: its class's colour" % pair[0], _screen._about_name.get_theme_color("font_color") == ItemData.CLASS_COLORS[pair[1]])
	await _point(_find("kings_sword"))
	await _shot("rarity")
	_screen.close()
	var shop: CanvasLayer = _player.get_node("ShopUI")
	shop.open(load("res://data/shops/hunters_shed.tres"))
	await _frames(5)
	await _shot("shop")
	shop.close()
	_screen.open()
	await _frames(3)
	await _point(_find("wolf_coat"))
	_check("anyone's coat: the usual gold", _screen._about_name.get_theme_color("font_color") == Color("ffd866"))
	_screen.show_quest_items(true)
	_check("quest items have no rarity", _find("parcel")._frame.rarity == -1)
	_screen.close()


## The same things as in docs/bag_idea.png, for the picture.
func _full_house() -> void:
	Inventory.items.clear()
	for i in 4:
		QuickSlots.clear_slot(i)
	for pair: Array in [["beer", 3], ["energy_drink", 1], ["magic_burger", 2], ["silk_road_smokes", 5], ["hunters_armor", 1], ["boar_boots", 1],
			["knight_helmet", 1], ["mana_potion", 4], ["well_water", 2], ["boar_pelt", 13], ["wolf_pelt", 2], ["boar_tusk", 6], ["car_keys", 1], ["personal_orb", 1]]:
		Inventory.add(pair[0], pair[1])
	Inventory.add("knight_gauntlets")
	Inventory.add("knight_sword")
	Equipment.equip("knight_gauntlets")
	Equipment.equip("knight_sword")
	PlayerStats.money = 128
	for id: String in ["beer", "beer", "beer", "energy_drink", "magic_burger", "magic_burger", "silk_road_smokes", "mana_potion", "well_water", "rage_juice", "big_brain_brew", "well_rested", "charmed", "hangover", "sugar_crash"]:
		Buffs.add(id)
	_screen.open()
	await _point(_find("hunters_armor"))
	await _seconds(0.3)
	await _shot("bag")
	await _click(_screen._quest_title)
	await _seconds(0.1)
	await _shot("quest_items")
	await _click(_screen._bag_title)
	Inventory.add("deer_pelt", 400)
	await _click(_screen._next)
	await _point(_screen._buffs_grid.get_child(0))
	await _seconds(0.1)
	await _shot("page2")
	var inside := Rect2(_screen._board.global_position, _screen._board.size)
	var window := Rect2(Vector2.ZERO, _screen._board.get_viewport_rect().size)
	_check("it fits on the screen", window.encloses(inside))
	_screen.close()
	await _frames(3)
	await _shot("hud")


# --- Hands -----------------------------------------------------------------------------------------

func _find(id: String) -> ItemSlot:
	for s: ItemSlot in _screen._bag:
		if s.id == id:
			return s
	return null


func _amounts(id: String) -> Array:
	return _screen._bag.filter(func(s: ItemSlot) -> bool: return s.id == id).map(func(s: ItemSlot) -> int: return s.amount)


func _filled() -> int:
	return _screen._bag.filter(func(s: ItemSlot) -> bool: return s.id != "").size()


func _point(what: Control) -> void:
	if what == null:
		_check("(there was something to point at)", false)
		return
	var e := InputEventMouseMotion.new()
	e.position = what.get_global_rect().get_center()
	e.global_position = e.position
	get_viewport().push_input(e, true)
	await _frames(2)


func _click(what: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	if what == null:
		_check("(there was something to click)", false)
		return
	await _point(what)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = what.get_global_rect().get_center()
		e.global_position = e.position
		get_viewport().push_input(e, true)
		await _frames(1)
	await _frames(2)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _shot(file: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + file + ".png")


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
