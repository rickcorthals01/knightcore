extends CanvasLayer
## Character screen (C): what you're wearing, gear in your bag, your 6 stats, and active buffs.
## Kept deliberately light: details (item bonuses, where a stat comes from, buff descriptions)
## are in hover tooltips, not on screen.
## Pauses the game while open. Phase 8 adds a 3D view of your character.

var _equipment_col: VBoxContainer
var _stats_col: VBoxContainer
var _buffs_col: VBoxContainer
var _time_label: Label
var _preview: CharacterPreview
## Wait (skip one stage of the day): asks first, so it can't be spammed.
var wait_button: Button
var _ask: PanelContainer
var _ask_text: Label
var _ask_yes: Button
var _ask_no: Button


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
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 70
	panel.offset_right = -70
	panel.offset_top = 50
	panel.offset_bottom = -50
	add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	var title_row := HBoxContainer.new()
	outer.add_child(title_row)
	var title := UIStyle.label("Character", 22, UIStyle.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	_time_label = UIStyle.label("", 14, UIStyle.TEXT_DIM)
	_time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_time_label)
	wait_button = UIStyle.button("Wait")
	wait_button.pressed.connect(ask_wait)
	title_row.add_child(wait_button)
	title_row.add_child(UIStyle.label("[C] Close", 12, UIStyle.TEXT_DIM))
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 28)
	outer.add_child(cols)
	_preview = CharacterPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_stretch_ratio = 0.9
	cols.add_child(_preview)
	_equipment_col = _column(cols, 1.15)
	_stats_col = _column(cols, 1.0)
	_buffs_col = _column(cols, 1.0)
	_build_ask()
	PlayerStats.stats_changed.connect(_refresh)
	EventBus.item_changed.connect(func(_id: String, _n: int) -> void: _refresh())


func _column(parent: Control, ratio: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = ratio
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 5)
	scroll.add_child(col)
	return col


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("character_screen"):
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		if _ask.visible:
			answer_wait(false)
		else:
			close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	visible = true
	_refresh()
	UIManager.open_menu(self, true)


func close() -> void:
	visible = false
	_ask.visible = false
	UIManager.close_menu(self)


func _refresh() -> void:
	if _preview:
		_preview.refresh()
	if not visible:
		return
	_time_label.text = "Day %d, %s" % [Clock.day, Clock.stage_name()]
	_fill_equipment()
	_fill_stats()
	_fill_buffs()


func _clear(col: Control) -> void:
	for child in col.get_children():
		col.remove_child(child)
		child.queue_free()


# --- Equipment and bag ----------------------------------------------------------

func _fill_equipment() -> void:
	_clear(_equipment_col)
	_equipment_col.add_child(UIStyle.header("Equipment"))
	for slot: int in Equipment.SLOT_NAMES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_equipment_col.add_child(row)
		var slot_label := UIStyle.label(Equipment.SLOT_NAMES[slot], 13, UIStyle.TEXT_DIM)
		slot_label.custom_minimum_size.x = 62
		row.add_child(slot_label)
		var item := Equipment.get_equipped(slot)
		if item == null:
			var empty := "Empty"
			if slot in Equipment.CLASS_LOCKED_SLOTS and GameState.player_class == GameState.PlayerClass.NONE:
				empty = "Empty (no class)"
			var l := UIStyle.label(empty, 13, UIStyle.TEXT_DIM.darkened(0.3))
			row.add_child(l)
			continue
		row.add_child(_item_name(item))
		var b := UIStyle.button("Take off")
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(func() -> void: Equipment.unequip(slot))
		row.add_child(b)

	_equipment_col.add_child(_gap())
	_equipment_col.add_child(UIStyle.header("Gear"))
	var any := false
	for item_id: String in Inventory.items:
		var item := Database.get_item(item_id)
		if item == null or item.slot == ItemData.Slot.NONE:
			continue
		any = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_equipment_col.add_child(row)
		row.add_child(_item_name(item, Inventory.count(item_id)))
		var reason := Equipment.why_cant_equip(item)
		var b := UIStyle.button("Wear")
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		b.disabled = reason != ""
		b.tooltip_text = reason
		b.pressed.connect(func() -> void: Equipment.equip(item_id))
		row.add_child(b)
	if not any:
		var l := UIStyle.label("Empty", 12, UIStyle.TEXT_DIM)
		_equipment_col.add_child(l)

	_equipment_col.add_child(_gap())
	_equipment_col.add_child(UIStyle.header("Items"))
	var any_food := false
	for item_id: String in Inventory.items:
		var item := Database.get_item(item_id)
		if item == null or item.use_style == ItemData.UseStyle.NONE:
			continue
		any_food = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_equipment_col.add_child(row)
		row.add_child(_item_name(item, Inventory.count(item_id)))
		# Buttons 1-4 put it in that quick slot. The slot it's in now is highlighted.
		for slot in QuickSlots.SLOT_COUNT:
			var b := UIStyle.button(str(slot + 1))
			b.custom_minimum_size.x = 26
			b.tooltip_text = "Quick slot %d" % (slot + 1)
			if QuickSlots.slots[slot] == item_id:
				b.add_theme_color_override("font_color", UIStyle.GOLD)
				b.add_theme_color_override("font_disabled_color", UIStyle.GOLD)
				b.disabled = true
			b.pressed.connect(func() -> void:
				QuickSlots.assign(slot, item_id)
				_refresh())
			row.add_child(b)
	if not any_food:
		_equipment_col.add_child(UIStyle.label("Empty", 12, UIStyle.TEXT_DIM))


## Item name; hover for its description and bonuses.
func _item_name(item: ItemData, amount: int = 1) -> Label:
	var title := item.display_name + ("  x%d" % amount if amount > 1 else "")
	var l := UIStyle.label(title, 13)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var effects := ModifierText.lines(item.modifiers, item.multipliers)
	var tip := PackedStringArray()
	if item.description != "":
		tip.append(item.description)
	if not effects.is_empty():
		tip.append(", ".join(effects))
	l.tooltip_text = "\n".join(tip)
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	return l


# --- Stats ----------------------------------------------------------------------

func _fill_stats() -> void:
	_clear(_stats_col)
	_stats_col.add_child(UIStyle.header("Stats"))
	_stat_row("Class", ["None", "Knight", "Wizard", "Witch"][GameState.player_class], UIStyle.TEXT, "")
	if Training.rank() != "":
		_stat_row("Rank", Training.rank(), UIStyle.GOLD)
	if GameState.get_flag("templar_bane"):
		_stat_row("Title", "Templar-Bane", UIStyle.GOLD)
	for stat in PlayerStats.STAT_NAMES:
		var base := float(PlayerStats.BASE_STATS[stat])
		var value := PlayerStats.get_stat(stat)
		var b: Dictionary = PlayerStats.breakdown.get(stat, {})
		var tip := "Base %s, gear %s, buffs %s" % [ModifierText.number(base), _signed(float(b.get("gear", 0.0))), _signed(float(b.get("buffs", 0.0)))]
		_stat_row(ModifierText.label(stat), ModifierText.number(value), _compare(value, base), tip)
	_stats_col.add_child(_gap())
	_stat_row("Purse", ModifierText.money(PlayerStats.money), UIStyle.GOLD)
	# Training: each mentor, lessons done, and whether one's ready today.
	var mentors := Training.mentors().filter(func(m: Dictionary) -> bool: return m.id in Training.opened)
	if not mentors.is_empty():
		_stats_col.add_child(_gap())
		_stats_col.add_child(UIStyle.header("Training"))
		for m: Dictionary in mentors:
			var n := Training.lessons_done(m.id)
			var total: int = m.lessons.size()
			var state := "Done" if n >= total else ("%d/%d, ready" % [n, total] if Training.lesson_ready(m.id) else "%d/%d" % [n, total])
			_stat_row(m.name, state, UIStyle.GOOD if Training.lesson_ready(m.id) else UIStyle.TEXT)


func _stat_row(stat_label: String, value: String, color: Color, tip: String = "") -> void:
	var row := HBoxContainer.new()
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_STOP if tip != "" else Control.MOUSE_FILTER_IGNORE
	_stats_col.add_child(row)
	var l := UIStyle.label(stat_label, 13, UIStyle.TEXT_DIM)
	l.custom_minimum_size.x = 130
	row.add_child(l)
	row.add_child(UIStyle.label(value, 13, color))


func _compare(value: float, base: float) -> Color:
	if value > base + 0.001:
		return UIStyle.GOOD
	if value < base - 0.001:
		return UIStyle.BAD
	return UIStyle.TEXT


func _signed(v: float) -> String:
	return ("+" if v >= 0.0 else "-") + ModifierText.number(absf(v))


# --- Buffs ----------------------------------------------------------------------

func _fill_buffs() -> void:
	_clear(_buffs_col)
	_buffs_col.add_child(UIStyle.header("Buffs"))
	var groups := Buffs.grouped()
	if groups.is_empty():
		_buffs_col.add_child(UIStyle.label("None", 12, UIStyle.TEXT_DIM))
	for g: Dictionary in groups:
		var data: BuffData = g.data
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		box.tooltip_text = data.description
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		_buffs_col.add_child(box)
		var title := data.display_name + ("  x%d" % g.count if g.count > 1 else "")
		var time_left := ""
		if is_finite(g.remaining):
			time_left = ModifierText.duration(g.remaining) + " left"
		elif data.walk_distance > 0.0:
			time_left = "%d m to walk" % ceili(data.walk_distance - float(g.progress))
		var row := HBoxContainer.new()
		box.add_child(row)
		var name_label := UIStyle.label(title, 14, UIStyle.BAD if data.is_debuff else UIStyle.GOLD)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(UIStyle.label(time_left, 12, UIStyle.TEXT_DIM))
		var now := Buffs.effects(data)
		var effects := ModifierText.lines(now[0], now[1])
		if data.id == Buffs.WELL_RESTED:
			effects.append("+10% Buff effects")
		var note := ""
		if data.max_effective_stacks > 0 and g.count > data.max_effective_stacks:
			note = "  (only %d count)" % data.max_effective_stacks
		var fx := UIStyle.label(", ".join(effects) + ("  each" if g.count > 1 else "") + note, 11, UIStyle.TEXT)
		fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(fx)
		box.add_child(_gap(4))


func _gap(height: float = 10.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	return c


# --- Waiting ---------------------------------------------------------------------------------------

func _build_ask() -> void:
	_ask = PanelContainer.new()
	_ask.add_theme_stylebox_override("panel", UIStyle.panel_style())
	_ask.set_anchors_preset(Control.PRESET_CENTER)
	_ask.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ask.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ask.visible = false
	add_child(_ask)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_ask.add_child(box)
	_ask_text = UIStyle.label("", 16, UIStyle.TEXT)
	_ask_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_ask_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_ask_yes = UIStyle.button("Yes")
	_ask_yes.pressed.connect(func() -> void: answer_wait(true))
	row.add_child(_ask_yes)
	_ask_no = UIStyle.button("No")
	_ask_no.pressed.connect(func() -> void: answer_wait(false))
	row.add_child(_ask_no)


## The Wait button: asks first (or says why not: at night, in a fight, ...). Night (Night and
## Midnight) can't be skipped: sleep or wait it out.
func ask_wait() -> void:
	var why := SaveSystem.why_cant_save()
	if why == "Nowhere to save":
		why = ""
	if why == "" and Clock.stage >= Clock.Stage.NIGHT:
		why = "Not at night. Sleep or wait it out."  # night can't be skipped (2026-12-12)
	_ask_text.text = why if why != "" else "Do you want to stay here and wait a while?"
	_ask_yes.visible = why == ""
	_ask_no.text = "No" if why == "" else "OK"
	_ask.visible = true


## Yes: one stage of the day goes by.
func answer_wait(yes: bool) -> void:
	_ask.visible = false
	if yes:
		Clock.skip_stages(1)
		_refresh()


func asking_wait() -> bool:
	return _ask.visible
