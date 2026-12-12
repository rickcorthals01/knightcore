class_name CharacterCreator
extends CanvasLayer
## Make your character: hair, hair colour, beard, beard colour, face. Presets only, no sliders.
## Opens when a new game starts, and later at Camelot Cuts.

signal finished

## Option -> [label, names list, choice key].
const ROWS := [
	["Hair", Looks.PLAYER_HAIR_NAMES, "hair"],
	["Hair colour", Looks.COLOR_NAMES, "hair_color"],
	["Beard", Looks.BEARD_NAMES, "beard"],
	["Beard colour", Looks.COLOR_NAMES, "beard_color"],
	["Face", Looks.FACE_NAMES, "face"],
]

var choice: Dictionary = {}

var _preview: CharacterPreview
var _values: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 15
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 140
	panel.offset_right = -140
	panel.offset_top = 60
	panel.offset_bottom = -60
	add_child(panel)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	panel.add_child(cols)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 14)
	cols.add_child(left)
	left.add_child(UIStyle.label("Your character", 22, UIStyle.TEXT))
	for row: Array in ROWS:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var name_label := UIStyle.label(row[0], 15, UIStyle.TEXT_DIM)
		name_label.custom_minimum_size.x = 130
		line.add_child(name_label)
		var key: String = row[2]
		var prev := UIStyle.button("<")
		prev.pressed.connect(step.bind(key, -1))
		line.add_child(prev)
		var value := UIStyle.label("", 15, UIStyle.TEXT)
		value.custom_minimum_size.x = 110
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_child(value)
		_values[key] = value
		var next := UIStyle.button(">")
		next.pressed.connect(step.bind(key, 1))
		line.add_child(next)
		left.add_child(line)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(spacer)
	var done := UIStyle.button("Done")
	done.pressed.connect(finish)
	left.add_child(done)
	_preview = CharacterPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_stretch_ratio = 1.2
	cols.add_child(_preview)


func open() -> void:
	choice = GameState.appearance.duplicate()
	visible = true
	_update()
	UIManager.open_menu(self, true)


## Next (+1) or previous (-1) option for one choice.
func step(key: String, by: int) -> void:
	var count: int = 0
	for row: Array in ROWS:
		if row[2] == key:
			count = (row[1] as Array).size()
	choice[key] = posmod(int(choice.get(key, 0)) + by, count)
	_update()


## Saves the look and closes.
func finish() -> void:
	GameState.set_appearance(choice)
	GameState.set_flag("made_character")
	visible = false
	UIManager.close_menu(self)
	finished.emit()


func _update() -> void:
	for row: Array in ROWS:
		var key: String = row[2]
		(_values[key] as Label).text = (row[1] as Array)[int(choice.get(key, 0))]
	_preview.show_look(choice)
	_preview.model.wear(Equipment.slots)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		finish()
