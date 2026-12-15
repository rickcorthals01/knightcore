class_name WorkshopUI
extends CanvasLayer
## The workshop's menu (Phase 30): four upgrades with three levels each, and paint. Pauses the game.

const PAINTS := {"Stock": Car.STOCK_PAINT, "Red": Color(0.62, 0.12, 0.1), "Blue": Color(0.15, 0.25, 0.6), "Green": Color(0.15, 0.4, 0.18),
	"Yellow": Color(0.8, 0.65, 0.12), "Orange": Color(0.8, 0.35, 0.08), "Purple": Color(0.35, 0.14, 0.5), "Pink": Color(0.85, 0.4, 0.6),
	"White": Color(0.85, 0.85, 0.88), "Black": Color(0.1, 0.1, 0.12)}

var _car: Car
var _bench: WorkshopBench
var _title: Label
var _purse: Label
var _rows: VBoxContainer
var _opened_frame := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size.x = 460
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
	var bye := UIStyle.label("[Esc] Close", 12, UIStyle.TEXT_DIM)
	bye.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(bye)


func open(car: Car, bench: WorkshopBench) -> void:
	_car = car
	_bench = bench
	_opened_frame = Engine.get_process_frames()
	visible = true
	UIManager.open_menu(self, true)
	_refresh()


func close() -> void:
	visible = false
	UIManager.close_menu(self)
	_car = null


func _unhandled_input(event: InputEvent) -> void:
	if visible and Engine.get_process_frames() != _opened_frame and (event.is_action_pressed("pause") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()


## Your first car, brought over for free.
func bring_car() -> bool:
	if not _bench.can_bring():
		return false
	_car = _bench.bring()
	_refresh()
	return true


func buy_repair() -> bool:
	if _car == null or _car.health >= 100.0 or not PlayerStats.spend(_car.repair_price()):
		return false
	_car.repair()
	_refresh()
	return true


## Buys the next level. False: at the top, or too expensive.
func buy_upgrade(what: String) -> bool:
	var price := _car.upgrade_price(what, _bench.venue)
	if price <= 0 or not PlayerStats.spend(price):
		return false
	_car.upgrades[what] = _car.upgrade(what) + 1
	_refresh()
	return true


func buy_paint(colour: String) -> bool:
	if _car.paint.is_equal_approx(PAINTS[colour]) or not PlayerStats.spend(Car.PAINT_PRICE):
		return false
	_car.repaint(PAINTS[colour])
	_refresh()
	return true


func _refresh() -> void:
	_title.text = _car.display_name if _car else "Workshop"
	_purse.text = ModifierText.money(PlayerStats.money)
	for child in _rows.get_children():
		child.queue_free()
	if _bench.can_bring():
		var bring := UIStyle.button("Bring my car")
		bring.pressed.connect(bring_car)
		_rows.add_child(bring)
	if _car == null:
		return
	if _car.health < 100.0:
		var fix := UIStyle.button("Repair (%s)" % ModifierText.money(_car.repair_price()))
		fix.disabled = not PlayerStats.can_afford(_car.repair_price())
		fix.pressed.connect(buy_repair)
		_rows.add_child(fix)
	for what: String in Car.UPGRADES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_rows.add_child(row)
		var title := UIStyle.label(Car.UPGRADES[what], 15)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		row.add_child(UIStyle.label("%d/%d" % [_car.upgrade(what), Car.upgrade_max(what, _bench.venue)], 15, UIStyle.TEXT_DIM))
		var price := _car.upgrade_price(what, _bench.venue)
		var b := UIStyle.button(ModifierText.money(price) if price > 0 else "Max")
		b.custom_minimum_size.x = 120
		b.disabled = price <= 0 or not PlayerStats.can_afford(price)
		b.pressed.connect(buy_upgrade.bind(what))
		row.add_child(b)
	_rows.add_child(UIStyle.label("Paint (%s)" % ModifierText.money(Car.PAINT_PRICE), 15, UIStyle.GOLD))
	var grid := GridContainer.new()
	grid.columns = 5
	_rows.add_child(grid)
	for colour: String in PAINTS:
		var b := UIStyle.button(colour)
		b.custom_minimum_size.x = 84
		b.add_theme_color_override("font_color", (PAINTS[colour] as Color).lightened(0.45))
		b.disabled = _car.paint.is_equal_approx(PAINTS[colour]) or not PlayerStats.can_afford(Car.PAINT_PRICE)
		b.pressed.connect(buy_paint.bind(colour))
		grid.add_child(b)
