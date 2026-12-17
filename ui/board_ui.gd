class_name BoardUI
extends CanvasLayer
## The quest board's window: today's three quests with their pay, and Take, Hand in or Quit.
## Pauses the game while open and is gone when it closes.

var hub := ""
var _rows: VBoxContainer
var _opened_frame := -1


func _ready() -> void:
	name = "BoardUI"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_opened_frame = Engine.get_process_frames()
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
	panel.custom_minimum_size.x = 460
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var title := UIStyle.label("Quests", 20, UIStyle.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	col.add_child(_rows)
	var shut := UIStyle.label("[Esc] Close", 12, UIStyle.TEXT_DIM)
	shut.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(shut)
	UIManager.open_menu(self, true)
	_refresh()


func close() -> void:
	UIManager.close_menu(self)
	queue_free()


## The buttons showing now, e.g. ["Quit", "Take", "Take"] (for tests).
func buttons() -> Array:
	return _rows.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.get_parent().is_queued_for_deletion())


func _refresh() -> void:
	for c in _rows.get_children():
		c.queue_free()
	var mine := HubQuests.taken(hub)
	var shown := 0
	if not mine.is_empty():
		var done := HubQuests.is_done(hub)
		_row("%s  %d/%d" % [mine.title, HubQuests.progress(hub), mine.count], mine.pay, "Hand in" if done else "Quit", _finish if done else _quit)
		shown += 1
	for q: Dictionary in HubQuests.offers(hub):
		if q.id == mine.get("id", ""):
			continue
		_row(q.title, q.pay, "Take", _take.bind(q.id)).disabled = not mine.is_empty()
		shown += 1
	if shown == 0:
		_rows.add_child(UIStyle.label("New quests tomorrow", 15))


func _take(id: String) -> void:
	HubQuests.take(hub, id)
	_refresh()


func _quit() -> void:
	HubQuests.quit(hub)
	_refresh()


func _finish() -> void:
	var paid := HubQuests.hand_in(hub)
	get_parent().get_node("HUD").notify("+%s" % ModifierText.money(paid))
	_refresh()


func _row(text: String, pay: int, what: String, then: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_rows.add_child(row)
	var l := UIStyle.label(text, 15)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var price := UIStyle.label(ModifierText.money(pay), 15, UIStyle.GOLD)
	price.custom_minimum_size.x = 90
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(price)
	var b := UIStyle.button(what)
	b.custom_minimum_size.x = 84
	b.pressed.connect(then)
	row.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
