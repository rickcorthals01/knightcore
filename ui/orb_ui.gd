class_name OrbUI
extends CanvasLayer
## Your personal orb (beat 12 on): Tab holds it up. Messages only for now (GDD §17): a list of
## threads, and a reply where a thread has one. Beat 13's three texts are here; replying to
## Archibald or EnergyKnight locks your class. Replying to the unknown number (the witches) only
## gives you a lead to the Coven.
##
## What's in it comes from story flags, so it needs no save data of its own: a thread shows once its
## flag is set, "orb_replied_<id>" marks your reply, "orb_read_<id>" that you've seen it.

## [id, from, the flag that brings it, their messages, your reply, their answer to it, what replying does]
const THREADS := [
	["archibald", "Archibald", "b12_done",
		["Splendid night. Roberto says you're a natural. Roberto says that about everyone.",
			"If you want in, text me. Robes, wisdom, questionable hygiene. The full package."],
		"I'm in. Make me a wizard.", ["Excellent. Wear something you don't mind setting on fire."], "wizard"],
	["energyknight", "EnergyKnight", "b12_done",
		["BRO", "guild reopens tmrw. knights. energy drinks. honour or whatever", "u in??"],
		"I'm in. Make me a knight.", ["LETS GOOOO", "see u tmrw morning at the Knight Hall", "bring ur own energy drinks. jk. unless"], "knight"],
	["unknown", "Unknown", "b12_done",
		["What they are telling you is a lie. Destroy all these evil men, join us."],
		"Who is this?", ["Take the Creepy Path. Find the Coven. Come alone."], "witch_lead"],
]

var _list: VBoxContainer
var _messages: VBoxContainer
var _reply_row: HBoxContainer
var _title: Label
var _badge: Label
var _open_thread := ""
## The thread whose class choice is being asked about (YES or NO), "" = none.
var _asking := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build()
	_badge = UIStyle.label("", 13, UIStyle.GOLD)
	_badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)  # above the hotbar
	_badge.offset_left = -200
	_badge.offset_right = -24
	_badge.offset_top = -82
	_badge.offset_bottom = -64
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var under := CanvasLayer.new()  # below every menu
	under.layer = 1
	add_child(under)
	under.add_child(_badge)
	_root().visible = false
	EventBus.story_flag_changed.connect(func(_f: String, _v: Variant) -> void: _refresh_badge())
	_refresh_badge()


func _root() -> Control:
	return get_node("Root")


## True once you have the orb.
static func has_orb() -> bool:
	return Inventory.has("personal_orb")


## The threads you can see now.
static func visible_threads() -> Array:
	return THREADS.filter(func(t: Array) -> bool: return GameState.get_flag(t[2]))


static func unread() -> int:
	return visible_threads().filter(func(t: Array) -> bool: return not GameState.get_flag("orb_read_" + t[0])).size()


## Can you still reply to this thread? Not twice, and not once your class is locked.
static func can_reply(id: String) -> bool:
	return not GameState.get_flag("orb_replied_" + id) and GameState.player_class == GameState.PlayerClass.NONE


## Replies on a thread (the story and the tests call this too).
static func reply(id: String) -> void:
	if not can_reply(id):
		return
	for t: Array in THREADS:
		if t[0] != id:
			continue
		GameState.set_flag("orb_replied_" + id)
		match t[6]:
			"wizard": GameState.set_player_class(GameState.PlayerClass.WIZARD)
			"knight": GameState.set_player_class(GameState.PlayerClass.KNIGHT)
			"witch_lead": GameState.set_flag("witch_lead")


func is_open() -> bool:
	return _root().visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("orb_menu"):
		if is_open():
			close()
		elif has_orb() and not UIManager.is_menu_open():
			open()
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_root().visible = true
	_badge.visible = false
	var threads := visible_threads()
	if _open_thread == "" and not threads.is_empty():
		_open_thread = threads[0][0]
	_fill()
	UIManager.open_menu(self, true)


func close() -> void:
	_asking = ""
	_root().visible = false
	UIManager.close_menu(self)
	_refresh_badge()


func _refresh_badge() -> void:
	if _badge == null:
		return
	var n := unread() if has_orb() else 0
	_badge.text = "[Tab] %d new" % n if n > 0 else ""
	_badge.visible = n > 0 and not is_open()


# --- Building it -------------------------------------------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -410
	panel.offset_right = 410
	panel.offset_top = -260
	panel.offset_bottom = 260
	root.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	var top := HBoxContainer.new()
	outer.add_child(top)
	var name_label := UIStyle.label("Orb", 22, UIStyle.TEXT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	top.add_child(UIStyle.label("[Tab] Close", 12, UIStyle.TEXT_DIM))
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	outer.add_child(cols)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 220
	_list.add_theme_constant_override("separation", 6)
	cols.add_child(_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	cols.add_child(right)
	_title = UIStyle.header("")
	right.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_messages = VBoxContainer.new()
	_messages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_messages.add_theme_constant_override("separation", 6)
	scroll.add_child(_messages)
	_reply_row = HBoxContainer.new()
	right.add_child(_reply_row)


func _fill() -> void:
	for col: Control in [_list, _messages, _reply_row]:
		for c in col.get_children():
			col.remove_child(c)
			c.queue_free()
	var threads := visible_threads()
	if threads.is_empty():
		_title.text = "No messages"
		return
	for t: Array in threads:
		var dot := "" if GameState.get_flag("orb_read_" + t[0]) or t[0] == _open_thread else "  •"
		var b := UIStyle.button(String(t[1]) + dot)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			_open_thread = t[0]
			_asking = ""
			_fill())
		_list.add_child(b)
	for t: Array in threads:
		if t[0] != _open_thread:
			continue
		GameState.set_flag("orb_read_" + t[0])
		_title.text = t[1]
		for line: String in t[3]:
			_messages.add_child(_bubble(line, false))
		if GameState.get_flag("orb_replied_" + t[0]):
			_messages.add_child(_bubble(t[4], true))
			for line: String in t[5]:
				_messages.add_child(_bubble(line, false))
		elif can_reply(t[0]):
			if _asking == t[0]:
				_ask(t)
				continue
			var b := UIStyle.button("Reply: " + String(t[4]))
			b.name = "Reply"
			b.pressed.connect(func() -> void:
				if t[6] in ["wizard", "knight"]:
					_asking = t[0]
				else:
					reply(t[0])
				_fill())
			_reply_row.add_child(b)


## Choosing a class is for good, so it asks first.
func _ask(t: Array) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	_reply_row.add_child(box)
	var warning := UIStyle.label("This choice cannot be undone. Are you sure you want to select %s as your class?" % String(t[6]).capitalize(), 15, UIStyle.BAD)
	warning.name = "Warning"
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(warning)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for yes: bool in [true, false]:
		var b := UIStyle.button("YES" if yes else "NO")
		b.name = "Yes" if yes else "No"
		b.pressed.connect(func() -> void:
			_asking = ""
			if yes:
				reply(t[0])
			_fill())
		row.add_child(b)


func _bubble(text: String, mine: bool) -> Label:
	var l := UIStyle.label(text, 14, UIStyle.GOLD if mine else UIStyle.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if mine else HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
