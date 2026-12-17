class_name OptionsPanel
extends VBoxContainer
## Options: look sensitivity, invert, field of view, head bob, toggle crouch, volume, fullscreen.
## Every change applies and saves at once.


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	add_child(UIStyle.header("Options"))
	_slider("Mouse sensitivity", "mouse_sensitivity", 0.03, 0.4, 0.01)
	_slider("Field of view", "field_of_view", 60.0, 100.0, 1.0)
	_slider("Volume", "volume", 0.0, 1.0, 0.05)
	_slider("Music", "music_volume", 0.0, 1.0, 0.05)
	_toggle("Invert look", "invert_y")
	_toggle("Head bob", "head_bob")
	_toggle("Hits move the view", "hit_nudge")
	_toggle("Toggle crouch", "toggle_crouch")
	_toggle("Retro look", "retro_look")
	_toggle("Moving menu", "moving_menu")
	_toggle("Fullscreen", "fullscreen")


func _slider(text: String, key: String, lo: float, hi: float, step: float) -> void:
	var row := HBoxContainer.new()
	var l := UIStyle.label(text, 14)
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = GameSettings.get(key)
	s.custom_minimum_size = Vector2(240, 24)
	s.focus_mode = Control.FOCUS_NONE
	var v := UIStyle.label(_fmt(key, s.value), 14, UIStyle.TEXT_DIM)
	v.custom_minimum_size = Vector2(60, 0)
	s.value_changed.connect(func(x: float) -> void:
		v.text = _fmt(key, x)
		GameSettings.change(key, x))
	row.add_child(s)
	row.add_child(v)
	add_child(row)


func _fmt(key: String, x: float) -> String:
	match key:
		"field_of_view": return "%d°" % roundi(x)
		"volume", "music_volume": return "%d%%" % roundi(x * 100.0)
	return "%.2f" % x


func _toggle(text: String, key: String) -> void:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = GameSettings.get(key)
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_color_override("font_color", UIStyle.TEXT)
	c.add_theme_font_size_override("font_size", UIStyle.px(14))
	c.toggled.connect(func(on: bool) -> void: GameSettings.change(key, on))
	add_child(c)
