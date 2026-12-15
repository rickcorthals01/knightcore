class_name SpellBook
extends CanvasLayer
## The spell book (B, Phase 26): everything you can fight with on the left (weapons, and spells once
## you know any), your Q cycle on the right (up to 4). Click a known one to put it in the cycle,
## click a cycle slot to take it out. Pauses the game while open.

var _known_col: VBoxContainer
var _cycle_col: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(620, 380)
	panel.offset_left = -310
	panel.offset_right = 310
	panel.offset_top = -190
	panel.offset_bottom = 190
	add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	var title_row := HBoxContainer.new()
	outer.add_child(title_row)
	var title := UIStyle.label("Spell Book", 22, UIStyle.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	title_row.add_child(UIStyle.label("[B] Close", 12, UIStyle.TEXT_DIM))
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 28)
	outer.add_child(cols)
	_known_col = _column(cols, "Known")
	_cycle_col = _column(cols, "Q cycle (max 4)")


func _column(parent: Control, heading: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	col.add_child(UIStyle.label(heading, 16, UIStyle.GOLD))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	col.add_child(list)
	return list


func _combat() -> PlayerCombat:
	var p := get_parent()
	return p.get_node_or_null("Combat") as PlayerCombat if p else null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("spell_book"):
		if visible:
			close()
		elif not UIManager.is_menu_open():
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	GameState.set_flag("book_opened")
	refresh()
	UIManager.open_menu(self, true)


func close() -> void:
	visible = false
	UIManager.close_menu(self)


func refresh() -> void:
	var c := _combat()
	if c == null:
		return
	for col: Control in [_known_col, _cycle_col]:
		for child in col.get_children():
			col.remove_child(child)
			child.queue_free()
	var cyc := c.cycle()
	for w: String in c.available_weapons():
		var b := UIStyle.button(PlayerCombat.WEAPON_NAMES.get(w, w))
		b.name = "Known_" + w
		b.disabled = w in cyc or cyc.size() >= PlayerCombat.CYCLE_SIZE
		b.pressed.connect(add.bind(w))
		_known_col.add_child(b)
	for i in PlayerCombat.CYCLE_SIZE:
		if i < cyc.size():
			var b := UIStyle.button("%d. %s" % [i + 1, PlayerCombat.WEAPON_NAMES.get(cyc[i], cyc[i])])
			b.name = "Slot_" + cyc[i]
			b.tooltip_text = "Take out"
			b.disabled = cyc.size() <= 1  # always something in your hands
			b.pressed.connect(remove.bind(cyc[i]))
			_cycle_col.add_child(b)
		else:
			_cycle_col.add_child(UIStyle.label("%d. Empty" % (i + 1), 14, UIStyle.TEXT_DIM))


## Puts a known weapon or spell into the cycle (if there's room).
func add(w: String) -> void:
	var c := _combat()
	var list: Array = c.cycle().duplicate()
	if w in list or list.size() >= PlayerCombat.CYCLE_SIZE:
		return
	list.append(w)
	c.set_cycle(list)
	refresh()


## Takes one out of the cycle (never the last).
func remove(w: String) -> void:
	var c := _combat()
	var list: Array = c.cycle().duplicate()
	if list.size() <= 1:
		return
	list.erase(w)
	c.set_cycle(list)
	refresh()
