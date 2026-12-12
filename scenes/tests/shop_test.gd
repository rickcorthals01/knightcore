extends Node
## Test of money and shops (Phase 6). Runs headless:
##   godot --headless --path . res://scenes/tests/shop_test.tscn

var _failures: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	var player: Node = room.get_node("Player")
	var shop_ui: CanvasLayer = player.get_node("ShopUI")
	var hud: CanvasLayer = player.get_node("HUD")
	await _frames(3)

	# Money.
	_check("you start with 0 silver", PlayerStats.money == 0)
	_check("can't spend what you don't have", not PlayerStats.spend(5) and PlayerStats.money == 0)
	PlayerStats.earn(120)
	_check("earn", PlayerStats.money == 120)
	_check("spend", PlayerStats.spend(20) and PlayerStats.money == 100)
	_check("money never goes below 0", _set_money(-5) == 0)
	_check("100 silver shows as 1 gold", ModifierText.money(100) == "1 gold")
	_check("120 silver shows as 1 gold 20 silver", ModifierText.money(120) == "1 gold 20 silver")
	_check("15 silver", ModifierText.money(15) == "15 silver")

	# Prices.
	_check("burger 10", Database.get_item("magic_burger").price == 10)
	_check("smokes 15", Database.get_item("silk_road_smokes").price == 15)
	_check("beer 5", Database.get_item("beer").price == 5)

	# What each shop sells.
	_check("MagicBurger sells burgers", (room.get_node("MagicBurger") as ShopCounter).shop.stock == ["magic_burger"])
	_check("MysticalEast sells smokes, beer and energy drinks", (room.get_node("MysticalEast") as ShopCounter).shop.stock == ["silk_road_smokes", "beer", "energy_drink"])
	_check("energy drink costs about a beer (6)", Database.get_item("energy_drink").price == 6)
	_check("burger heals over time", Database.get_buff("magic_burger").modifiers.get("health_regen", 0.0) > 0.0)
	_check("beer gives Energy and Mana regen", Database.get_buff("beer").modifiers.get("energy_regen", 0.0) > 0.0 and Database.get_buff("beer").modifiers.get("mana_regen", 0.0) > 0.0)
	_check("Tavern bar sells beer", (room.get_node("TavernBar") as ShopCounter).shop.stock == ["beer"])

	# Broke at MysticalEast.
	var mystical: ShopCounter = room.get_node("MysticalEast")
	_check("counter prompt is the shop name", mystical.prompt == "MysticalEast")
	mystical.interact(player)
	await _frames(2)
	_check("E on the counter opens the shop", shop_ui.is_open())
	_check("the shop pauses the game", get_tree().paused)
	_check("shop shows 3 items", _rows(shop_ui).size() == 3)
	_check("broke: Buy disabled", _buy_button(shop_ui, 0).disabled and _buy_button(shop_ui, 1).disabled)
	_check("broke: buying fails", not shop_ui.buy("beer") and Inventory.count("beer") == 0)

	# With silver.
	PlayerStats.earn(20)
	await _frames(2)
	_check("purse shows 20 silver", shop_ui._purse.text == "20 silver")
	_check("20 silver: smokes and beer affordable", not _buy_button(shop_ui, 0).disabled and not _buy_button(shop_ui, 1).disabled)
	_buy_button(shop_ui, 0).pressed.emit()
	await _frames(2)
	_check("bought smokes: 5 silver left", PlayerStats.money == 5 and Inventory.count("silk_road_smokes") == 1)
	_check("5 silver: smokes too expensive now", _buy_button(shop_ui, 0).disabled and not _buy_button(shop_ui, 1).disabled)
	_check("bought items go in a quick slot", QuickSlots.slot_of("silk_road_smokes") >= 0)
	_check("owned count shows", (_rows(shop_ui)[0].get_child(1) as Label).text == "x1")
	shop_ui.buy("beer")
	_check("bought beer: 0 silver left", PlayerStats.money == 0 and Inventory.count("beer") == 1)
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	shop_ui._unhandled_input(esc)
	await _frames(2)
	_check("Esc closes the shop and unpauses", not shop_ui.is_open() and not get_tree().paused)

	# MagicBurger.
	PlayerStats.earn(10)
	(room.get_node("MagicBurger") as ShopCounter).interact(player)
	await _frames(2)
	_check("MagicBurger: 1 item", _rows(shop_ui).size() == 1)
	_check("burger buy", shop_ui.buy("magic_burger") and PlayerStats.money == 0)
	shop_ui.close()

	# A closed shop.
	var closed := ShopCounter.new()
	var data := ShopData.new()
	data.display_name = "Job Center"
	data.venue = "job_center"  # Closed all of day 1.
	closed.shop = data
	room.add_child(closed)
	Clock.day = 1
	closed.interact(player)
	await _frames(2)
	_check("closed: shop doesn't open", not shop_ui.is_open())
	_check("closed: 'Closed' notice", hud.notice_text() == "Closed")

	# Save and load.
	PlayerStats.earn(250)
	var data_saved: Dictionary = JSON.parse_string(JSON.stringify(PlayerStats.to_save_data()))
	PlayerStats.money = 0
	PlayerStats.from_save_data(data_saved)
	_check("save/load: money", PlayerStats.money == 250)

	print("ALL PASSED" if _failures == 0 else "FAILED", ": %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _set_money(v: int) -> int:
	PlayerStats.money = v
	return PlayerStats.money


func _rows(shop_ui: CanvasLayer) -> Array:
	return shop_ui._rows.get_children().filter(func(r: Node) -> bool: return not r.is_queued_for_deletion())


func _buy_button(shop_ui: CanvasLayer, i: int) -> Button:
	return _rows(shop_ui)[i].get_child(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1
