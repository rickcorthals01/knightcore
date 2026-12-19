class_name ItemSlot
extends Control
## One square of the bag screen: a picture, how many, and the key it's on. Click, right-click, point at it,
## or drag it to another one (CharacterScreen decides what that does).

signal clicked(slot: ItemSlot)
signal right_clicked(slot: ItemSlot)
signal pointed(slot: ItemSlot)
signal left(slot: ItemSlot)
signal dropped(from: ItemSlot, to: ItemSlot)

## "bag", "gear", "quick" or "buff", and which one.
var kind := ""
var index := 0
## What's in it now ("" = empty) and how many.
var id := ""
var amount := 0
## Takes things you drag onto it.
var takes_drops := false

var _frame: ItemFrame
var _back: Control
var _picture: TextureRect
var _letters: Label
var _count: Label
var _key: Label

static var _leather: GradientTexture2D


func _init(slot_kind: String, number: int, side: float, edge: Color = BagStyle.EDGE) -> void:
	kind = slot_kind
	index = number
	size = Vector2.ONE * side * BagStyle.K
	custom_minimum_size = size
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := BagStyle.fade(PackedColorArray([Color(0.19, 0.15, 0.115), Color(0.06, 0.05, 0.04)]), PackedFloat32Array([0.0, 1.0]), true, Vector2(0.5, 0.5), Vector2(1.05, 0.5))
	if _leather == null:
		_leather = back.texture
	back.texture = _leather
	add_child(back)
	_back = back
	_picture = ItemPictures.rect(null, side * 0.12 * BagStyle.K)
	add_child(_picture)
	_letters = BagStyle.text("", side * 0.24)
	_letters.set_anchors_preset(Control.PRESET_FULL_RECT)
	_letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letters.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_letters)
	_frame = ItemFrame.new()
	_frame.edge = edge
	add_child(_frame)
	_count = _corner(Control.PRESET_BOTTOM_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT, BagStyle.LETTERS)
	_count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_count.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_count.offset_right = -5
	_count.offset_bottom = -1
	_key = _corner(Control.PRESET_TOP_LEFT, HORIZONTAL_ALIGNMENT_LEFT, Color(1.0, 0.88, 0.54))
	_key.position = Vector2(5, 1)
	mouse_entered.connect(grab_focus)
	mouse_exited.connect(release_focus)
	focus_entered.connect(func() -> void: _light(true))
	focus_exited.connect(func() -> void: _light(false))


func _corner(preset: Control.LayoutPreset, side: HorizontalAlignment, color: Color) -> Label:
	var l := BagStyle.text("", 19, color)
	l.horizontal_alignment = side
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	add_child(l)
	l.set_anchors_preset(preset)
	return l


## Puts a picture in it. No picture: a few letters instead.
func show_thing(thing: String, picture: Texture2D, letters: String, count_text: String = "", faded: bool = false) -> void:
	id = thing
	_picture.texture = picture
	_letters.text = letters if picture == null else ""
	_count.text = count_text
	_frame.show_item(Database.get_item(thing) if kind != "buff" and thing != "" else null)
	_picture.modulate.a = 0.35 if faded else 1.0
	_count.modulate.a = 0.6 if faded else 1.0
	_frame.modulate.a = 0.4 if faded else 1.0


func clear() -> void:
	amount = 0
	show_thing("", null, "")


func set_key(words: String) -> void:
	_key.text = words


func _light(on: bool) -> void:
	_frame.lit = on
	_frame.queue_redraw()
	_back.modulate = Color(1.7, 1.7, 1.7) if on else Color.WHITE
	if on:
		pointed.emit(self)
	else:
		left.emit(self)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and Rect2(Vector2.ZERO, size).has_point(event.position):
		if event.button_index == MOUSE_BUTTON_LEFT and not get_viewport().gui_is_drag_successful():
			accept_event()
			clicked.emit(self)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			right_clicked.emit(self)
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		clicked.emit(self)


func _get_drag_data(_at: Vector2) -> Variant:
	if id == "" or kind not in ["bag", "quick"]:
		return null
	var hold := Control.new()
	var pic := ItemPictures.rect(_picture.texture)
	hold.add_child(pic)
	pic.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pic.size = size
	pic.position = -size * 0.5
	set_drag_preview(hold)
	return self


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return takes_drops and data is ItemSlot and data != self


func _drop_data(_at: Vector2, data: Variant) -> void:
	dropped.emit(data as ItemSlot, self)
