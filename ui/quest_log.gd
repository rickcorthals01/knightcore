class_name QuestLog
extends CanvasLayer
## The quest log (L, GDD §37): your active and completed quests. Click one to read who gave it, what to do
## now and what you've done so far; track or untrack it, or make it the primary one of its type.
## Pauses the game while open.

const GROUPS := [["main", "Main"], ["side", "Side"], ["job", "Jobs"], ["date", "Dates"]]

## "active" or "completed", and the quest you're reading.
var tab := "active"
var selected := ""
var _tabs: Dictionary = {}
var _list: VBoxContainer
var _page: VBoxContainer
var _buttons: HBoxContainer
var _quitting := false


func _ready() -> void:
	name = "QuestLog"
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
	var top := HBoxContainer.new()
	outer.add_child(top)
	var title := UIStyle.label("Quests", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UIStyle.label("[L] Close", 12, UIStyle.TEXT_DIM))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	outer.add_child(tabs)
	for t: String in ["active", "completed"]:
		var b := UIStyle.button("")
		b.pressed.connect(show_tab.bind(t))
		tabs.add_child(b)
		_tabs[t] = b
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	outer.add_child(cols)
	_list = _column(cols, 0.5)
	_list.add_theme_constant_override("separation", 2)
	cols.add_child(VSeparator.new())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	_page = _column(right, 1.0)
	_page.add_theme_constant_override("separation", 4)
	(_page.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 10)
	right.add_child(_buttons)


func _column(parent: Control, ratio: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = ratio
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	return col


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quest_log"):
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
	selected = ""
	show_tab("active")
	UIManager.open_menu(self, true)


func close() -> void:
	visible = false
	UIManager.close_menu(self)


func show_tab(t: String) -> void:
	tab = t
	selected = ""
	refresh()


func select(id: String) -> void:
	selected = id
	_quitting = false
	refresh()


## The ids in the list now, from the top (also for tests).
func ids() -> Array:
	var out: Array = []
	if tab == "active":
		for g: Array in GROUPS:
			for e: Dictionary in QuestManager.entries():
				if e.type == g[0]:
					out.append(e.id)
	else:
		var done := QuestInfo.completed()
		out = done.main + done.side
	return out


## The buttons under the quest, by name.
func button(text: String) -> Button:
	for b: Button in _buttons.get_children():
		if b.text == text and not b.is_queued_for_deletion():
			return b
	return null


## Everything the open page says.
func page_text() -> String:
	return "\n".join(_page.get_children().filter(func(l: Node) -> bool: return l is Label and not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text))


func refresh() -> void:
	for box: Control in [_list, _page, _buttons]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var done := QuestInfo.completed()
	_tabs.active.text = "Active (%d)" % QuestManager.entries().size()
	_tabs.completed.text = "Completed (%d)" % (done.main.size() + done.side.size())
	for t: String in _tabs:
		(_tabs[t] as Button).add_theme_color_override("font_color", UIStyle.GOLD if t == tab else UIStyle.TEXT_DIM)
	var all := ids()
	if not selected in all:
		selected = all[0] if not all.is_empty() else ""
	if tab == "active":
		_fill_active()
	else:
		_fill_completed(done)
	if selected != "":
		_fill_page(selected)
	elif all.is_empty():
		_list.add_child(UIStyle.label("Empty", 14, UIStyle.TEXT_DIM))


# --- The list ------------------------------------------------------------------------------------

func _fill_active() -> void:
	for g: Array in GROUPS:
		var mine := QuestManager.entries().filter(func(e: Dictionary) -> bool: return e.type == g[0])
		if mine.is_empty():
			continue
		_heading(_list, g[1])
		for e: Dictionary in mine:
			_row(e.id, e.title, count_of(e), true)


func _fill_completed(done: Dictionary) -> void:
	for g: Array in [["main", "Main"], ["side", "Side"]]:
		if not done[g[0]].is_empty():
			_heading(_list, g[1])
		for id: String in done[g[0]]:
			_row(id, QuestInfo.of(id).title, "", false)
	var jobs: Array = []
	for id: String in QuestManager.jobs_done:
		if Database.get_job(id):
			jobs.append([Database.get_job(id).title, int(QuestManager.jobs_done[id])])
	for hub: String in HubQuests.HUBS:
		if HubQuests.finished(hub) > 0:
			jobs.append([HubQuests.HUBS[hub].name, HubQuests.finished(hub)])
	if not jobs.is_empty():
		_heading(_list, "Jobs")
	for j: Array in jobs:
		var l := HBoxContainer.new()
		var n := UIStyle.label("    " + j[0], 14, UIStyle.TEXT_DIM)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(n)
		l.add_child(UIStyle.label("%d " % j[1], 14, UIStyle.TEXT_DIM))
		_list.add_child(l)


## How far you are, behind the name: "12/20", "Hand in".
static func count_of(e: Dictionary) -> String:
	for l: String in e.now:
		if l.begins_with("Hand in"):
			return "Hand in"
		var r := RegEx.create_from_string("\\d+/\\d+").search(l)
		if r:
			return r.get_string()
	return ""


func _heading(box: Control, text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	box.add_child(gap)
	box.add_child(UIStyle.label(text, 15, UIStyle.GOLD))


func _row(id: String, title: String, count: String, dot: bool) -> void:
	var b := UIStyle.button("")
	b.name = "Quest_" + id
	b.custom_minimum_size.y = 34
	b.pressed.connect(select.bind(id))
	if id == selected:
		b.add_theme_stylebox_override("normal", b.get_theme_stylebox("hover"))
	else:
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_list.add_child(b)
	var line := HBoxContainer.new()
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	line.offset_right = -10
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 10)
	b.add_child(line)
	if dot:
		var d := Control.new()
		d.custom_minimum_size = Vector2(18, 18)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.draw.connect(func() -> void:
			QuestTracker.diamond(d, d.size * 0.5, QuestInfo.type_of(id), QuestManager.is_primary(id), QuestManager.is_tracked(id)))
		line.add_child(d)
	var l := UIStyle.label(title, 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.clip_text = true
	line.add_child(l)
	var c := UIStyle.label(count, 13, UIStyle.TEXT_DIM)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(c)


# --- The quest you're reading ----------------------------------------------------------------------

func _fill_page(id: String) -> void:
	var info := QuestInfo.of(id)
	var done := tab == "completed"
	_text(info.get("title", ""), 22)
	if info.has("giver"):
		_text("From: %s" % info.giver, 13, UIStyle.TEXT_DIM)
	var e: Dictionary = {}
	if done:
		if QuestManager.finished_on.has(id):
			_text("Day %d" % int(QuestManager.finished_on[id][0]), 13, UIStyle.TEXT_DIM)
	else:
		for x: Dictionary in QuestManager.entries():
			if x.id == id:
				e = x
		_heading(_page, "Now")
		for l: String in e.now:
			_text(l, 15)
		if not e.at.is_empty():
			_text(_where(e.at[0]), 13, UIStyle.TEXT_DIM)
	var steps := QuestInfo.so_far(id)
	if not steps.is_empty():
		_heading(_page, "Steps" if done else "So far")
		for l: String in steps:
			_text(l, 14, UIStyle.TEXT_DIM)
	if info.get("reward", "") != "":
		_heading(_page, "Reward")
		_text(info.reward if done or e.type == "job" else "?", 14)
	if not done and e.type != "date":
		_fill_buttons(e)


func _where(at: Vector3) -> String:
	var cam := get_viewport().get_camera_3d()
	var place := QuestInfo.place_name(at)
	return "%s, %d m" % [place, roundi(cam.global_position.distance_to(at))] if cam else place


func _text(text: String, size: int, color: Color = UIStyle.TEXT) -> void:
	var l := UIStyle.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page.add_child(l)


func _fill_buttons(e: Dictionary) -> void:
	var id: String = e.id
	if _quitting:
		_button("Quit this quest?", func() -> void: pass).disabled = true
		_button("Yes", _quit.bind(id))
		_button("No", select.bind(id))
		return
	var tracked := QuestManager.is_tracked(id)
	_button("Untrack" if tracked else "Track", func() -> void:
		QuestManager.set_tracked(id, not tracked)
		refresh())
	_button("Primary", func() -> void:
		QuestManager.set_primary(id)
		refresh()).disabled = QuestManager.is_primary(id)
	if e.type == "job":
		_button("Quit", func() -> void:
			_quitting = true
			refresh())


func _button(text: String, then: Callable) -> Button:
	var b := UIStyle.button(text)
	b.pressed.connect(then)
	_buttons.add_child(b)
	return b


func _quit(id: String) -> void:
	_quitting = false
	QuestManager.quit_quest(id)
	refresh()
