extends CanvasLayer
## Character screen (C), as in docs/bag_idea.png (GDD §46): what you wear round your character, your bag with
## endless pages (the arrows), your 4 quick slots, your stats and your buffs. Point at anything to read about it
## in the box at the bottom. Pauses the game while open. Q and E go to the quests, spells and orb (MenuTabs).

const COLUMNS := 6
const PAGE := 24
## The squares round you: left side, then right side. The last one is your bag.
const GEAR: Array[int] = [ItemData.Slot.HEAD, ItemData.Slot.CHEST, ItemData.Slot.HANDS, ItemData.Slot.BELT,
	ItemData.Slot.LEGS, ItemData.Slot.BOOTS, ItemData.Slot.WEAPON]
const CLASSES := ["No class", "Knight", "Wizard", "Witch"]

## Wait (skip one stage of the day): asks first, so it can't be spammed.
var wait_button: Button
## Which page of the bag, and whether it's the quest items you're looking at.
var page := 0
var quest_page := false

var _board: Control
var _preview: CharacterPreview
var _time_label: Label
var _silver: Label
var _tabs: Array[Button] = []
var _gear: Array[ItemSlot] = []
var _bag: Array[ItemSlot] = []
var _quick: Array[ItemSlot] = []
var _bag_title: Button
var _quest_title: Button
var _quest_count: Label
var _page_label: Label
var _back: Button
var _next: Button
var _about: RichTextLabel
var _about_name: Label
var _about_kind: Label
var _pointed: Control
var _you: Label
var _stats_col: VBoxContainer
var _buffs_grid: GridContainer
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
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_CENTER)
	_board.custom_minimum_size = _u(1552, 844)
	_board.size = _u(1552, 844)
	_board.position = -_board.size * 0.5
	_board.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	add_child(_board)
	_build_frame()
	_build_top()
	_build_you()
	_build_bag()
	_build_about()
	_build_stats()
	_build_foot()
	_build_ask()
	var tabs := MenuTabs.new()
	tabs.name = "MenuTabs"
	get_parent().add_child.call_deferred(tabs)
	PlayerStats.stats_changed.connect(_refresh)
	Equipment.equipment_changed.connect(_refresh)
	QuickSlots.slots_changed.connect(_refresh)
	EventBus.item_changed.connect(func(_id: String, _n: int) -> void: _refresh())


# --- Building it (places and sizes are the drawing's) --------------------------------------------

func _u(x: float, y: float) -> Vector2:
	return Vector2(x, y) * BagStyle.K


func _put(node: Control, x: float, y: float, w: float = 0.0, h: float = 0.0, parent: Control = null) -> Control:
	(parent if parent else _board).add_child(node)
	node.position = _u(x, y)
	if w > 0.0:
		node.size = _u(w, h)
	return node


func _build_frame() -> void:
	_board.add_child(BagStyle.fade(PackedColorArray([Color("a8854c"), Color("4a3720"), Color("8c6d3c"), Color("33261a")]),
		PackedFloat32Array([0.0, 0.3, 0.55, 1.0]), false, Vector2.ZERO, Vector2.ONE))
	var inside := Control.new()
	inside.clip_contents = true
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(inside, 10, 10, 1532, 824)
	inside.add_child(BagStyle.fade(PackedColorArray([Color("3a2c20"), Color("1f1813"), Color("130e0b")]),
		PackedFloat32Array([0.0, 0.75, 1.0]), true, Vector2(0.3, 0.2), Vector2(1.15, 0.6)))


func _build_top() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(8 * BagStyle.K))
	_put(row, 34, 22, 900, 44)
	row.add_child(BagStyle.key(_key_name(KEY_Q)))
	for i in MenuTabs.TABS.size():
		var b := Button.new()
		b.text = MenuTabs.TABS[i][1]
		BagStyle.bare(b, null, 28, Color(0.725, 0.67, 0.53))
		var on := i == 0
		var back := BagStyle.flat(Color("6a4a22") if on else Color("2b2018"), BagStyle.GOLD if on else Color("57432a"), 2.5)
		back.content_margin_left = 22 * BagStyle.K
		back.content_margin_right = 22 * BagStyle.K
		back.content_margin_top = 3
		back.content_margin_bottom = 3
		var over := back.duplicate() as StyleBoxFlat
		over.border_color = BagStyle.GOLD
		for state: String in ["normal", "pressed", "disabled"]:
			b.add_theme_stylebox_override(state, back)
		b.add_theme_stylebox_override("hover", over)
		if on:
			b.add_theme_color_override("font_color", Color("ffe08a"))
		b.pressed.connect(func() -> void: get_parent().get_node("MenuTabs").show_tab(i))
		row.add_child(b)
		_tabs.append(b)
	row.add_child(BagStyle.key(_key_name(KEY_E)))
	var right := HBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", roundi(30 * BagStyle.K))
	_put(right, 950, 28, 568, 34)
	_time_label = BagStyle.text("", 25)
	right.add_child(_time_label)
	_silver = BagStyle.text("", 25, Color("ffd866"))
	right.add_child(_silver)


func _build_you() -> void:
	for i in 8:
		var s := _slot("gear", i, 84)
		_put(s, 34 if i < 4 else 390, 84 + 98 * (i % 4))
		_gear.append(s)
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", BagStyle.flat(Color("57432a"), Color("57432a"), 2))
	_put(back, 128, 84, 252, 634)
	var room := Control.new()
	room.clip_contents = true
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(room, 2, 2, 248, 630, back)
	room.add_child(BagStyle.fade(PackedColorArray([Color("4b3a2a"), Color("1d1612")]), PackedFloat32Array([0.0, 1.0]), true, Vector2(0.5, 0.5), Vector2(1.1, 0.8)))
	_preview = CharacterPreview.new()
	_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	room.add_child(_preview)
	_preview.step_back(45.0)  # so your hands fit in
	# Your class, rank and title; point at them for your training.
	_you = BagStyle.text("", 23)
	_you.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_you.mouse_filter = Control.MOUSE_FILTER_STOP
	_put(_you, 34, 726, 440, 60)
	_you.mouse_entered.connect(func() -> void: _point_at(_you, _tell_training))
	_you.mouse_exited.connect(func() -> void: _leave(_you))


func _build_bag() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(26 * BagStyle.K))
	_put(row, 498, 76, 400, 56)
	_bag_title = Button.new()
	_bag_title.text = "Bag"
	_bag_title.pressed.connect(show_quest_items.bind(false))
	row.add_child(_bag_title)
	_quest_title = Button.new()
	_quest_title.text = "Quest items"
	_quest_title.pressed.connect(show_quest_items.bind(true))
	row.add_child(_quest_title)
	_quest_count = BagStyle.text("", 20, BagStyle.DIM)
	_quest_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_quest_count)
	var pages := HBoxContainer.new()
	pages.alignment = BoxContainer.ALIGNMENT_END
	pages.add_theme_constant_override("separation", roundi(12 * BagStyle.K))
	_put(pages, 832, 90, 200, 36)
	_back = _arrow("◀", -1)
	pages.add_child(_back)
	_page_label = BagStyle.text("", 22, BagStyle.DIM)
	pages.add_child(_page_label)
	_next = _arrow("▶", 1)
	pages.add_child(_next)
	for i in PAGE:
		var s := _slot("bag", i, 84)
		_put(s, 498 + 90 * (i % COLUMNS), 137 + 96 * (i / COLUMNS))
		_bag.append(s)
	_put(BagStyle.title("Quick slots", 32), 498, 548)
	for i in QuickSlots.SLOT_COUNT:
		var s := _slot("quick", i, 84, BagStyle.QUICK_EDGE)
		s.takes_drops = true
		s.set_key(str(i + 1))
		_put(s, 498 + 90 * (i + 2), 527)
		_quick.append(s)


func _arrow(sign_text: String, by: int) -> Button:
	var b := Button.new()
	b.text = sign_text
	BagStyle.bare(b, ThemeDB.fallback_font, 24, BagStyle.TITLE)
	b.pressed.connect(turn_page.bind(by))
	return b


func _build_about() -> void:
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", BagStyle.flat(Color(0.063, 0.051, 0.043, 0.95), BagStyle.GOLD, 2.5))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(box, 498, 629, 534, 153)
	_about_name = BagStyle.title("", 30, Color("ffd866"))
	_put(_about_name, 18, 8, 380, 40, box)
	_about_kind = BagStyle.text("", 22, BagStyle.DIM)
	_about_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_put(_about_kind, 300, 12, 216, 30, box)
	_about = RichTextLabel.new()
	_about.bbcode_enabled = true
	_about.scroll_active = false
	_about.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_about.add_theme_font_override("normal_font", BagStyle.serif())
	_about.add_theme_font_size_override("normal_font_size", roundi(21 * BagStyle.K))
	_about.add_theme_color_override("default_color", BagStyle.LETTERS)
	_put(_about, 18, 48, 500, 102, box)


func _build_stats() -> void:
	_put(BagStyle.title("Stats"), 1122, 78)
	_stats_col = VBoxContainer.new()
	_stats_col.add_theme_constant_override("separation", 0)
	_put(_stats_col, 1122, 128, 396, 230)
	_put(BagStyle.title("Buffs"), 1122, 370)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(scroll, 1122, 424, 404, 352)
	_buffs_grid = GridContainer.new()
	_buffs_grid.columns = 5
	_buffs_grid.add_theme_constant_override("h_separation", roundi(6 * BagStyle.K))
	_buffs_grid.add_theme_constant_override("v_separation", roundi(12 * BagStyle.K))
	scroll.add_child(_buffs_grid)


func _build_foot() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(34 * BagStyle.K))
	_put(row, 34, 790, 1480, 34)
	for k: Array in [["Click", "Wear or use"], ["Right-click", "Drop"], ["1-4", "Quick slot"], ["X", "Wait"], [_key_name(KEY_C), "Close"]]:
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", roundi(8 * BagStyle.K))
		row.add_child(one)
		one.add_child(BagStyle.key(k[0]))
		if k[1] in ["Wait", "Close"]:
			var b := Button.new()
			b.text = k[1]
			BagStyle.bare(b, BagStyle.serif(), 21, Color(0.796, 0.75, 0.643))
			b.pressed.connect(ask_wait if k[1] == "Wait" else close)
			one.add_child(b)
			if k[1] == "Wait":
				wait_button = b
		else:
			one.add_child(BagStyle.text(k[1], 21, Color(0.796, 0.75, 0.643)))


func _slot(kind: String, i: int, side: float, edge: Color = BagStyle.EDGE) -> ItemSlot:
	var s := ItemSlot.new(kind, i, side, edge)
	s.clicked.connect(_on_clicked)
	s.right_clicked.connect(_on_right_clicked)
	s.pointed.connect(func(which: ItemSlot) -> void: _point_at(which, _tell_slot.bind(which)))
	s.left.connect(_leave)
	s.dropped.connect(_on_dragged)
	return s


## What's printed on the key in that place on your keyboard (Q is A on an AZERTY one).
func _key_name(place: Key) -> String:
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(place)
	return OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(place))


# --- Opening, closing, keys ------------------------------------------------------------------------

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


func _input(event: InputEvent) -> void:
	if not visible or _ask.visible:
		return
	# 1-4: what you point at goes in that quick slot. (Before the squares see it: a pad's arrows do this too.)
	for i in QuickSlots.SLOT_COUNT:
		if event.is_action_pressed("quick_slot_%d" % (i + 1)):
			if _pointed is ItemSlot:
				to_quick_slot(i, _pointed as ItemSlot)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_X:
		ask_wait()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y and _pointed is ItemSlot:
		_on_right_clicked(_pointed as ItemSlot)
		get_viewport().set_input_as_handled()
	elif get_viewport().gui_get_focus_owner() == null and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") \
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
		_bag[0].grab_focus()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	visible = true
	page = 0
	quest_page = false
	_tell("", "", "")
	_refresh()
	UIManager.open_menu(self, true)


func close() -> void:
	visible = false
	_ask.visible = false
	_pointed = null
	get_viewport().gui_release_focus()
	UIManager.close_menu(self)


func show_quest_items(on: bool) -> void:
	quest_page = on
	page = 0
	_refresh()


## The arrows: the next or the one before.
func turn_page(by: int) -> void:
	page = clampi(page + by, 0, pages() - 1)
	_refresh()


## As many as it takes.
func pages() -> int:
	return maxi(1, ceili(Inventory.stacks(quest_page).size() / float(PAGE)))


# --- Filling it in ---------------------------------------------------------------------------------

func _refresh() -> void:
	if _preview:
		_preview.refresh()
	if not visible:
		return
	_time_label.text = "Day %d, %s" % [Clock.day, Clock.stage_name()]
	_silver.text = ModifierText.money(PlayerStats.money)
	var orb := _tabs[3]
	orb.disabled = not OrbUI.has_orb()
	orb.modulate.a = 0.45 if orb.disabled else 1.0
	_fill_gear()
	_fill_bag()
	_fill_stats()
	_fill_buffs()
	if _pointed is ItemSlot:
		_tell_slot(_pointed as ItemSlot)


func _fill_gear() -> void:
	for i in GEAR.size():
		var item := Equipment.get_equipped(GEAR[i])
		if item:
			_gear[i].show_thing(item.id, item.picture(), item.display_name.left(5))
		else:
			_gear[i].clear()
	_gear[7].show_thing("", ItemPictures.of("bag"), "")


func _fill_bag() -> void:
	page = clampi(page, 0, pages() - 1)
	var all := Inventory.stacks(quest_page)
	for i in PAGE:
		var n := page * PAGE + i
		if n < all.size():
			var item := Database.get_item(all[n][0])
			_bag[i].amount = all[n][1]
			_bag[i].show_thing(item.id, item.picture(), item.icon_text if item.icon_text != "" else item.display_name.left(5), str(all[n][1]) if int(all[n][1]) > 1 else "")
		else:
			_bag[i].clear()
	_page_label.text = "%d / %d" % [page + 1, pages()]
	_back.disabled = page == 0
	_next.disabled = page >= pages() - 1
	BagStyle.bare(_bag_title, null, 30 if quest_page else 40, Color("8d7c58") if quest_page else BagStyle.TITLE)
	BagStyle.bare(_quest_title, null, 40 if quest_page else 30, BagStyle.TITLE if quest_page else Color("8d7c58"))
	var n := Inventory.stacks(true).size()
	_quest_count.text = str(n) if n > 0 else ""
	for i in QuickSlots.SLOT_COUNT:
		var item := Database.get_item(QuickSlots.slots[i])
		if item == null:
			_quick[i].clear()
			continue
		var have := mini(Inventory.count(item.id), Inventory.STACK)
		_quick[i].amount = have
		_quick[i].show_thing(item.id, item.picture(), item.icon_text, str(have), have == 0)


func _fill_stats() -> void:
	for child in _stats_col.get_children():
		_stats_col.remove_child(child)
		child.queue_free()
	for stat: String in PlayerStats.STAT_NAMES:
		var base := float(PlayerStats.BASE_STATS[stat])
		var value := PlayerStats.get_stat(stat)
		var row := PanelContainer.new()
		var under := StyleBoxFlat.new()
		under.bg_color = Color(0, 0, 0, 0)
		under.border_color = Color("4a3a28")
		under.border_width_bottom = 1
		row.add_theme_stylebox_override("panel", under)
		row.custom_minimum_size.y = 36 * BagStyle.K
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		_stats_col.add_child(row)
		row.add_child(BagStyle.text(ModifierText.label(stat), 22))
		var number := BagStyle.text(ModifierText.number(value), 22, _compare(value, base))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		var b: Dictionary = PlayerStats.breakdown.get(stat, {})
		var from := "Base %s\nGear %s\nBuffs %s" % [ModifierText.number(base), _signed(float(b.get("gear", 0.0))), _signed(float(b.get("buffs", 0.0)))]
		row.mouse_entered.connect(func() -> void: _point_at(row, func() -> void: _tell(ModifierText.label(stat), ModifierText.number(value), from)))
		row.mouse_exited.connect(func() -> void: _leave(row))
	var who: String = CLASSES[GameState.player_class]
	if Training.rank() != "":
		who += ", " + Training.rank()
	_you.text = who + ("\nTemplar-Bane" if GameState.get_flag("templar_bane") else "")


func _fill_buffs() -> void:
	for child in _buffs_grid.get_children():
		if child == _pointed:
			_pointed = null
		_buffs_grid.remove_child(child)
		child.queue_free()
	var groups := Buffs.grouped()
	for i in groups.size():
		var data: BuffData = groups[i].data
		var s := _slot("buff", i, 70, BagStyle.BAD_EDGE if data.is_debuff else BagStyle.GOOD_EDGE)
		s.show_thing(data.id, data.picture(), data.icon_text, "x%d" % groups[i].count if groups[i].count > 1 else "")
		_buffs_grid.add_child(s)


func _compare(value: float, base: float) -> Color:
	if value > base + 0.001:
		return BagStyle.GOOD
	if value < base - 0.001:
		return BagStyle.BAD
	return BagStyle.LETTERS


func _signed(v: float) -> String:
	return ("+" if v >= 0.0 else "-") + ModifierText.number(absf(v))


# --- The box at the bottom: what you point at ------------------------------------------------------

func _point_at(what: Control, tell: Callable) -> void:
	_pointed = what
	tell.call()


func _leave(what: Control) -> void:
	if _pointed == what:
		_pointed = null
		_tell("", "", "")


func _tell(title: String, kind: String, words: String, color: Color = Color("ffd866")) -> void:
	_about_name.text = title
	_about_name.add_theme_color_override("font_color", color)
	_about_kind.text = kind
	_about.text = words


func _tell_slot(s: ItemSlot) -> void:
	if s.kind == "buff":
		_tell_buff(s.id)
		return
	if s.kind == "gear" and s.index == 7:
		_tell("Bag", "", "It never gets full.")
		return
	var item := Database.get_item(s.id)
	if item == null:
		_tell("", Equipment.SLOT_NAMES[GEAR[s.index]] if s.kind == "gear" else "", "")
		return
	if item.slot != ItemData.Slot.NONE:
		_tell(item.display_name, "%s, %s" % [item.rarity_name(), Equipment.SLOT_NAMES[item.slot]], _about_gear(item, s.kind == "gear"), item.name_color(Color("ffd866")))
		return
	var words := PackedStringArray()
	if item.description != "":
		words.append(item.description)
	if item.price > 0:
		words.append("[color=#b5a88c]Worth %s[/color]" % ModifierText.money(item.price))
	_tell(item.display_name, "Quest item" if item.quest_item else item.rarity_name(), "\n".join(words))


## Its numbers, and in green and red the difference with what you wear now.
func _about_gear(item: ItemData, worn: bool) -> String:
	var now := Equipment.get_equipped(item.slot)
	var parts := PackedStringArray()
	for which: String in ["modifiers", "multipliers"]:
		var its: Dictionary = item.get(which)
		var others: Dictionary = now.get(which) if now and not worn else {}
		var keys := its.keys()
		for k: String in others:
			if k not in keys:
				keys.append(k)
		var percent := which == "multipliers"
		for k: String in keys:
			var none := 1.0 if percent else 0.0
			var v := float(its.get(k, none))
			var change := v - float(others.get(k, none))
			var line := "%s %s" % [ModifierText.label(k), ("%s%%" % _signed((v - 1.0) * 100.0)) if percent else ModifierText.number(v)]
			if not worn and absf(change) > 0.001:
				var by := ("%s%%" % _signed(change * 100.0)) if percent else _signed(change)
				line += " [color=#%s]%s[/color]" % [(BagStyle.GOOD if change > 0.0 else BagStyle.BAD).to_html(false), by]
			parts.append(line)
	var why := "" if worn else Equipment.why_cant_equip(item)
	if why != "":
		parts.append("[color=#%s]%s[/color]" % [BagStyle.BAD.to_html(false), why])
	if parts.is_empty():
		return item.description
	# Three lines fit; more go next to each other.
	return "\n".join(parts) if parts.size() <= 3 else "     ".join(parts)


func _tell_buff(id: String) -> void:
	for g: Dictionary in Buffs.grouped():
		var data: BuffData = g.data
		if data.id != id:
			continue
		var time_left := ""
		if is_finite(g.remaining):
			time_left = ModifierText.duration(g.remaining) + " left"
		elif data.walk_distance > 0.0:
			time_left = "%d m to walk" % ceili(data.walk_distance - float(g.progress))
		var now := Buffs.effects(data)
		var effects := ModifierText.lines(now[0], now[1])
		if data.id == Buffs.WELL_RESTED:
			effects.append("+10% Buff effects")
		var words := ", ".join(effects) + (" each" if g.count > 1 and not effects.is_empty() else "")
		if data.max_effective_stacks > 0 and g.count > data.max_effective_stacks:
			words += " (only %d count)" % data.max_effective_stacks
		if data.description != "":
			words += ("\n" if words != "" else "") + "[color=#b5a88c]%s[/color]" % data.description
		_tell(data.display_name + (" x%d" % g.count if g.count > 1 else ""), time_left, words)


## Each mentor, lessons done, and whether one's ready today.
func _tell_training() -> void:
	var lines := PackedStringArray()
	for m: Dictionary in Training.mentors():
		if m.id not in Training.opened:
			continue
		var n := Training.lessons_done(m.id)
		var total: int = m.lessons.size()
		var ready_now := Training.lesson_ready(m.id)
		var state := "Done" if n >= total else "%d/%d%s" % [n, total, ", ready" if ready_now else ""]
		lines.append("%s [color=#%s]%s[/color]" % [m.name, (BagStyle.GOOD if ready_now else BagStyle.DIM).to_html(false), state])
	_tell("Training", "", "None" if lines.is_empty() else ("\n" if lines.size() <= 3 else "     ").join(lines))


# --- Clicking and dragging -------------------------------------------------------------------------

func _on_clicked(s: ItemSlot) -> void:
	if _ask.visible:
		return
	if s.kind == "gear":
		if s.index < GEAR.size():
			Equipment.unequip(GEAR[s.index])
		return
	var item := Database.get_item(s.id)
	if item == null or s.kind == "buff":
		return
	if item.slot != ItemData.Slot.NONE:
		Equipment.equip(item.id)
	elif item.use_style != ItemData.UseStyle.NONE and Inventory.has(item.id):
		close()
		get_parent().use_item(item.id)


func _on_right_clicked(s: ItemSlot) -> void:
	if _ask.visible:
		return
	if s.kind == "quick":
		QuickSlots.clear_slot(s.index)  # back in the bag
	elif s.kind == "bag" and s.id != "":
		if not get_parent().drop_item(s.id, s.amount):
			_about.text = "[color=#%s]Can't drop this%s[/color]" % [BagStyle.BAD.to_html(false), " here" if Database.get_item(s.id).can_drop() else ""]


## Only things you eat, drink or smoke go in a quick slot.
func to_quick_slot(i: int, from: ItemSlot) -> void:
	var item := Database.get_item(from.id)
	if item == null or item.use_style == ItemData.UseStyle.NONE or from.kind == "buff":
		return
	if from.kind == "quick" and from.index != i:
		# From one quick slot to another: they swap.
		var other := QuickSlots.slots[i]
		QuickSlots.slots[from.index] = other
		QuickSlots.slots[i] = item.id
		QuickSlots.slots_changed.emit()
	else:
		QuickSlots.assign(i, item.id)


func _on_dragged(from: ItemSlot, to: ItemSlot) -> void:
	to_quick_slot(to.index, from)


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
