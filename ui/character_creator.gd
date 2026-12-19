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
## The Witch's ritual (Phase 27) opens it on the female body: her hair styles, no beard.
var female := false
const FEMALE_HAIR := [1, 2, 4, 6]  # indexes into Looks.HAIR
const BEARD_KEYS := ["beard", "beard_color"]
var _lines: Dictionary = {}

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
		_lines[key] = line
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
	female = int(choice.get("body", 0)) == 1
	_show_rows()
	visible = true
	_update()
	UIManager.open_menu(self, true)


## Opens it on the female body (the ritual): her hair, her faces, no beard.
func open_female() -> void:
	open()
	female = true
	choice["body"] = 1
	choice["beard"] = 0
	if not int(choice.get("hair", 0)) in FEMALE_HAIR:
		choice["hair"] = 2  # long
	_show_rows()
	_update()


func _show_rows() -> void:
	for k: String in BEARD_KEYS:
		if _lines.has(k):
			(_lines[k] as Control).visible = not female


## Next (+1) or previous (-1) option for one choice.
func step(key: String, by: int) -> void:
	if female and key == "hair":
		var i := FEMALE_HAIR.find(int(choice.get("hair", 2)))
		choice["hair"] = FEMALE_HAIR[posmod(maxi(i, 0) + by, FEMALE_HAIR.size())]
		_update()
		return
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
		var names: Array = Looks.HAIR_NAMES if key == "hair" else row[1]
		(_values[key] as Label).text = names[int(choice.get(key, 0)) % names.size()]
	_preview.show_look(choice)
	_preview.model.wear(Equipment.slots, Equipment.dyes)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		finish()
