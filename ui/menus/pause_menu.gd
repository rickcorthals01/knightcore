class_name PauseMenu
extends CanvasLayer
## Esc in game: Resume, Save, Load, Options, Main menu, Quit. Pauses the game.
## Esc again goes back (from a sub-page to the buttons, then back to the game).

var _page_holder: PanelContainer
var _buttons: VBoxContainer
var _sure: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 25
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BOTH
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	var left := PanelContainer.new()
	left.add_theme_stylebox_override("panel", UIStyle.panel_style())
	row.add_child(left)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	_buttons.custom_minimum_size = Vector2(200, 0)
	left.add_child(_buttons)
	_buttons.add_child(UIStyle.header("Paused"))
	_add("Resume", close)
	_add("Save", func() -> void: _show(SaveList.new("save")))
	_add("Load", func() -> void: _show(SaveList.new("load")))
	_add("Options", func() -> void: _show(OptionsPanel.new()))
	_add("Main menu", func() -> void: _ask("menu", "Main menu", func() -> void:
		close()
		get_tree().change_scene_to_file(SaveSystem.MAIN_MENU)))
	_add("Quit", func() -> void: _ask("quit", "Quit", func() -> void: get_tree().quit()))
	_page_holder = PanelContainer.new()
	_page_holder.add_theme_stylebox_override("panel", UIStyle.panel_style())
	_page_holder.visible = false
	row.add_child(_page_holder)


func _add(text: String, action: Callable) -> void:
	var b := UIStyle.button(text)
	b.name = text.replace(" ", "")
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", UIStyle.px(16))
	b.pressed.connect(action)
	_buttons.add_child(b)


## Main menu and Quit ask once ("Sure? Unsaved progress is lost").
func _ask(key: String, text: String, action: Callable) -> void:
	var b := _buttons.get_node(text.replace(" ", "")) as Button
	if _sure == key:
		action.call()
		return
	_reset_sure()
	_sure = key
	b.text = "Sure? Unsaved progress is lost"


func _reset_sure() -> void:
	_sure = ""
	(_buttons.get_node("Mainmenu") as Button).text = "Main menu"
	(_buttons.get_node("Quit") as Button).text = "Quit"


func _show(page: Control) -> void:
	_reset_sure()
	for c in _page_holder.get_children():
		c.queue_free()
	_page_holder.add_child(page)
	_page_holder.visible = true
	if page is SaveList:
		(page as SaveList).done.connect(func() -> void:
			if (page as SaveList).mode == "save":
				return
			close())


func open() -> void:
	if visible:
		return
	visible = true
	_reset_sure()
	_page_holder.visible = false
	UIManager.open_menu(self, true)


func close() -> void:
	if not visible:
		return
	visible = false
	for c in _page_holder.get_children():
		c.queue_free()
	UIManager.close_menu(self)


func is_open() -> bool:
	return visible


## The page shown (for tests): "", "save", "load" or "options".
func page_name() -> String:
	if not _page_holder.visible or _page_holder.get_child_count() == 0:
		return ""
	var p := _page_holder.get_child(_page_holder.get_child_count() - 1)
	if p is SaveList:
		return (p as SaveList).mode
	return "options"


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		if _page_holder.visible:
			_page_holder.visible = false
		else:
			close()
		get_viewport().set_input_as_handled()
