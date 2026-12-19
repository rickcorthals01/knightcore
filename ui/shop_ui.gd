extends CanvasLayer
## The shop window: what the shop sells, the price, how many you have, and Buy.
## Pauses the game while open. E or Esc closes it. Some shops buy too (ShopData.buys): then what you have
## of it stands below, with Sell all.

var _shop: ShopData
var _in_car := false
var _title: Label
var _purse: Label
var _rows: VBoxContainer
var _opened_frame: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	var style := UIStyle.panel_style()
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 16
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size.x = 420
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_title = UIStyle.label("", 20, UIStyle.GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_purse = UIStyle.label("", 15, UIStyle.GOLD)
	top.add_child(_purse)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	col.add_child(_rows)
	var close := UIStyle.label("[Esc] Close", 12, UIStyle.TEXT_DIM)
	close.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(close)
	PlayerStats.money_changed.connect(func(_s: int) -> void: _refresh_if_open())
	EventBus.item_changed.connect(func(_id: String, _n: int) -> void: _refresh_if_open())


## in_car: at the drive-through, where a shop may sell extra things.
func open(shop: ShopData, in_car: bool = false) -> void:
	_shop = shop
	_in_car = in_car
	_opened_frame = Engine.get_process_frames()
	visible = true
	UIManager.open_menu(self, true)
	_refresh()


func close() -> void:
	visible = false
	UIManager.close_menu(self)
	_shop = null


func is_open() -> bool:
	return visible


## Buys one. Returns false if you can't afford it.
func buy(item_id: String) -> bool:
	var item := Database.get_item(item_id)
	if item == null or not PlayerStats.spend(item.price):
		return false
	Inventory.add(item_id)
	return true


## Sells all you have of it. Returns the silver.
func sell(item_id: String) -> int:
	var n := Inventory.count(item_id)
	if n == 0 or not item_id in _shop.buys:
		return 0
	var silver := Database.get_item(item_id).price * n
	Inventory.remove(item_id, n)
	PlayerStats.earn(silver)
	return silver


func _refresh_if_open() -> void:
	if visible and _shop:
		_refresh()


func _refresh() -> void:
	_title.text = _shop.display_name
	_purse.text = ModifierText.money(PlayerStats.money)
	for child in _rows.get_children():
		child.queue_free()
	for item_id: String in _shop.for_sale(_in_car):
		var item := Database.get_item(item_id)
		if item == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_rows.add_child(row)
		var item_name := UIStyle.label(item.display_name, 15, item.name_color(UIStyle.TEXT))
		item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_name.tooltip_text = item.description
		item_name.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(_with_picture(item, item_name))
		var owned := Inventory.count(item_id)
		var owned_label := UIStyle.label("x%d" % owned if owned > 0 else "", 13, UIStyle.TEXT_DIM)
		owned_label.custom_minimum_size.x = 36
		row.add_child(owned_label)
		var price := UIStyle.label(ModifierText.money(item.price), 15, UIStyle.GOLD)
		price.custom_minimum_size.x = 90
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(price)
		var b := UIStyle.button("Buy")
		b.disabled = not PlayerStats.can_afford(item.price)
		b.tooltip_text = "Not enough silver" if b.disabled else ""
		b.pressed.connect(func() -> void: buy(item_id))
		row.add_child(b)
	var yours: Array = _shop.buys.filter(func(id: String) -> bool: return Inventory.has(id))
	if not _shop.buys.is_empty():
		_rows.add_child(UIStyle.label("Sell", 15, UIStyle.GOLD))
	if not _shop.buys.is_empty() and yours.is_empty():
		_rows.add_child(UIStyle.label("Nothing to sell", 13, UIStyle.TEXT_DIM))
	for item_id: String in yours:
		var item := Database.get_item(item_id)
		var n := Inventory.count(item_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_rows.add_child(row)
		var called := UIStyle.label("%d %s" % [n, item.display_name], 15, item.name_color(UIStyle.TEXT))
		called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_with_picture(item, called))
		var worth := UIStyle.label(ModifierText.money(item.price * n), 15, UIStyle.GOLD)
		worth.custom_minimum_size.x = 90
		worth.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(worth)
		var b := UIStyle.button("Sell")
		b.pressed.connect(func() -> void: sell(item_id))
		row.add_child(b)


func _with_picture(item: ItemData, called: Label) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	box.add_child(BagStyle.framed(item, 34.0))
	box.add_child(called)
	return box


func _unhandled_input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
