extends Control
## The main menu: the title picture (TitleBackdrop), "Knightcore", and Continue, New game, Load, Options, Quit.

var _page_holder: PanelContainer
var _sure_new: bool = false
var _new_button: Button


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	add_child(TitleBackdrop.new())
	# A dark band on the left so the buttons read well over the picture.
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.anchor_bottom = 1.0
	shade.offset_right = 380
	add_child(shade)
	var title := UIStyle.label("Knightcore", 72, UIStyle.GOLD)
	title.add_theme_constant_override("outline_size", 12)
	title.position = Vector2(48, 48)
	add_child(title)
	var col := VBoxContainer.new()
	col.name = "Buttons"
	col.position = Vector2(56, 200)
	col.custom_minimum_size = Vector2(260, 0)
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	var latest := SaveSystem.latest_save()
	var cont := _add(col, "Continue", func() -> void: SaveSystem.load_save(latest))
	cont.disabled = latest == ""
	_new_button = _add(col, "New game", _new_game)
	_add(col, "Load", func() -> void: _show(SaveList.new("load")))
	_add(col, "Options", func() -> void: _show(OptionsPanel.new()))
	_add(col, "Quit", func() -> void: get_tree().quit())
	_page_holder = PanelContainer.new()
	_page_holder.add_theme_stylebox_override("panel", UIStyle.panel_style())
	_page_holder.position = Vector2(420, 120)
	_page_holder.visible = false
	add_child(_page_holder)


func _add(col: VBoxContainer, text: String, action: Callable) -> Button:
	var b := UIStyle.button(text)
	b.name = text.replace(" ", "")
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", UIStyle.px(18))
	b.pressed.connect(action)
	col.add_child(b)
	return b


func _new_game() -> void:
	# With saves around, ask once so a stray click doesn't start over.
	if SaveSystem.has_saves() and not _sure_new:
		_sure_new = true
		_new_button.text = "Sure? Start a new game"
		return
	SaveSystem.new_game()


func _show(page: Control) -> void:
	_sure_new = false
	_new_button.text = "New game"
	for c in _page_holder.get_children():
		c.queue_free()
	_page_holder.add_child(page)
	_page_holder.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if _page_holder.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_page_holder.visible = false
		get_viewport().set_input_as_handled()
