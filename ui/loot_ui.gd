class_name LootUI
extends CanvasLayer
## The loot window (GDD §47): what's on a body, a line each, beside the crosshair. Click a line to take it,
## E takes everything, Esc closes it. The game goes on meanwhile: walk off or get hit and it closes.

const WIDE := 330.0
const ROW := 46.0
## Walk this far off and it closes.
const TOO_FAR := 4.0

var _loot: Loot
var _title: Label
var _rows: VBoxContainer
var _opened_frame := -1
var _health := 0.0
var _player: Node3D


## The player's loot window (made the first time).
static func of(player: Node) -> LootUI:
	var ui := player.get_node_or_null("LootUI") as LootUI
	if ui == null:
		ui = LootUI.new()
		ui.name = "LootUI"
		player.add_child(ui)
	return ui


func _ready() -> void:
	_player = get_parent() as Node3D
	layer = 10
	visible = false
	var panel := PanelContainer.new()
	var style := BagStyle.flat(Color(0.07, 0.058, 0.047, 0.94), BagStyle.GOLD, 3.0)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_left = 70
	panel.offset_right = 70 + WIDE
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	_title = BagStyle.title("", 32)
	col.add_child(_title)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	col.add_child(_rows)
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 6)
	for k: Array in [["E", "Take all"], ["Esc", "Close"]]:
		keys.add_child(BagStyle.key(k[0]))
		keys.add_child(BagStyle.text(k[1] + "   ", 21, BagStyle.DIM))
	col.add_child(keys)


func open(loot: Loot) -> void:
	if visible:
		close()
	_loot = loot
	_loot.is_open = true
	_loot.changed.connect(_refresh)
	_loot.tree_exiting.connect(close)
	_health = PlayerStats.health
	_opened_frame = Engine.get_process_frames()
	visible = true
	UIManager.open_menu(self, false)
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	if is_instance_valid(_loot):
		_loot.is_open = false
		_loot.changed.disconnect(_refresh)
		_loot.tree_exiting.disconnect(close)
	_loot = null
	UIManager.close_menu(self)


func is_open() -> bool:
	return visible


## One button per line.
func rows() -> Array:
	return _rows.get_children()


func _refresh() -> void:
	if _loot.is_empty():
		close()
		return
	_title.text = _loot.title
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	if _loot.silver > 0:
		_line(null, "S", ModifierText.money(_loot.silver), 1, BagStyle.TITLE).pressed.connect(_loot.take_silver)
	for i in _loot.things.size():
		var item := Database.get_item(_loot.things[i][0])
		_line(item.picture(), item.icon_text, item.display_name, _loot.things[i][1], item.name_color(BagStyle.LETTERS), item).pressed.connect(_loot.take.bind(i))


func _line(picture: Texture2D, letters: String, words: String, amount: int, color: Color, item: ItemData = null) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = ROW
	var plain := BagStyle.flat(Color(0.12, 0.1, 0.08), BagStyle.EDGE, 1.0)
	var lit := BagStyle.flat(Color(0.2, 0.16, 0.11), BagStyle.GOLD, 2.0)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, plain if state == "normal" else lit)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	var square := Control.new()
	square.custom_minimum_size = Vector2.ONE * (ROW - 8)
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(square)
	if picture:
		var framed := BagStyle.framed(item, ROW - 8) if item else ItemPictures.rect(picture, 1.0) as Control
		square.add_child(framed)
		framed.set_anchors_preset(Control.PRESET_FULL_RECT)
	elif letters == "S":
		square.add_child(_coin())
	else:
		var l := BagStyle.text(letters, 20, BagStyle.DIM)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		square.add_child(l)
	var called := BagStyle.text(words, 25, color)
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.clip_text = true
	row.add_child(called)
	if amount > 1:
		row.add_child(BagStyle.text("x%d " % amount, 23, BagStyle.DIM))
	_rows.add_child(b)
	return b


## A round silver coin.
func _coin() -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.72, 0.74, 0.78)
	s.border_color = Color(0.42, 0.44, 0.5)
	s.set_border_width_all(3)
	s.set_corner_radius_all(12)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = Vector2(7, 7)
	p.size = Vector2(24, 24)
	return p


func _process(_delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(_loot) or _player.global_position.distance_to(_loot.global_position) > TOO_FAR * maxf(1.0, _loot._size()) or _player.get("is_dead"):
		close()
		return
	if PlayerStats.health < _health - 1.0:  # a blow, not something wearing off
		close()
		return
	_health = PlayerStats.health


func _unhandled_input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed("interact"):
		_loot.take_all()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
