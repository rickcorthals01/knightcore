class_name FightRoomMenu
extends CanvasLayer
## F2 in the fight room: pick enemies, weapons and helpers. Pauses; the fight starts when you close it.

var room: FightRoom

var _count := 1
var _counts: Dictionary = {}
var _toggles: Dictionary = {}
var _weapons: GridContainer
var _status: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.anchor_bottom = 1.0
	panel.offset_left = 16
	panel.offset_top = 16
	panel.offset_bottom = -16
	panel.offset_right = 16 + 520
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(UIStyle.label("FIGHT ROOM  [F2] Fight", 16, UIStyle.BAD))
	_status = UIStyle.label("", 12, UIStyle.TEXT_DIM)
	col.add_child(_status)

	col.add_child(UIStyle.header("How many"))
	var grid := _grid(col, 6)
	for c: int in [1, 2, 3, 4, 5, 7]:
		_counts[c] = _button(grid, str(c), func() -> void:
			_count = c
			_show())
	col.add_child(UIStyle.header("Enemies"))
	grid = _grid(col, 3)
	for e: Array in FightRoom.ENEMIES:
		_button(grid, e[0], func() -> void:
			room.add(e[1], 1 if e[1] == "giant_boar" else _count)
			_show())
	grid = _grid(col, 3)
	_button(grid, "Remove all", func() -> void:
		room.clear()
		_show.call_deferred())

	col.add_child(UIStyle.header("You"))
	grid = _grid(col, 2)
	_toggles["all"] = _button(grid, "", func() -> void:
		PlayerCombat.all_moves = not PlayerCombat.all_moves
		_show())
	_toggles["health"] = _button(grid, "", func() -> void:
		room.endless_health = not room.endless_health
		_show())
	_toggles["power"] = _button(grid, "", func() -> void:
		room.endless_power = not room.endless_power
		_show())
	_button(grid, "Refill all", func() -> void: PlayerStats.refill())
	_weapons = _grid(col, 3)
	grid = _grid(col, 1)
	_button(grid, "Leave", func() -> void: room.leave())


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var f2 := key != null and key.pressed and not key.echo and (key.physical_keycode == KEY_F2 or key.keycode == KEY_F2)
	if f2 and not visible and not UIManager.is_menu_open() and not room.player.is_dead:
		open()
		get_viewport().set_input_as_handled()
	elif visible and (f2 or event.is_action_pressed("pause")):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	if visible:
		return
	visible = true
	UIManager.open_menu(self, true)
	_show()


func close() -> void:
	if not visible:
		return
	visible = false
	UIManager.close_menu(self)
	room.start()


func _show() -> void:
	_status.text = "Enemies: %d" % room.living()
	for c: int in _counts:
		_mark(_counts[c], c == _count)
	_toggles["all"].text = "All weapons and spells: %s" % _on(PlayerCombat.all_moves)
	_toggles["health"].text = "Endless Health: %s" % _on(room.endless_health)
	_toggles["power"].text = "Endless Energy, Mana: %s" % _on(room.endless_power)
	for b in _weapons.get_children():
		b.queue_free()
	var combat: PlayerCombat = room.player.combat
	for w in combat.available_weapons():
		var b := _button(_weapons, PlayerCombat.weapon_name(w), func() -> void:
			combat.set_weapon(w)
			_show())
		_mark(b, combat.weapon == w)


static func _on(yes: bool) -> String:
	return "on" if yes else "off"


func _mark(b: Button, on: bool) -> void:
	b.modulate = Color(1.0, 0.85, 0.45) if on else Color.WHITE


func _grid(parent: Control, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 4)
	parent.add_child(g)
	return g


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := UIStyle.button(text)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)
	return b
