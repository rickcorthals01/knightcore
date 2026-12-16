class_name MapUI
extends CanvasLayer
## The map you read at a map board (GDD §28). E or Esc closes it. Pauses the game while open.

var view: MapView
var _title: Label
var _opened := 0


static func open(player: Node, map: StreetMap) -> MapUI:
	var ui := player.get_node_or_null("MapUI") as MapUI
	if ui == null:
		ui = MapUI.new()
		ui.name = "MapUI"
		player.add_child(ui)
	ui.view.map = map
	ui.view.you = player as Node3D
	ui.view.queue_redraw()
	ui._title.text = map.title
	ui._opened = Engine.get_process_frames()
	ui.visible = true
	UIManager.open_menu(ui, true)
	return ui


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	_title = UIStyle.label("", 22, UIStyle.TEXT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_title)
	row.add_child(UIStyle.label("Red arrow: you    !: quest    [E] Close", 12, UIStyle.TEXT_DIM))
	view = MapView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.clip_contents = true
	col.add_child(view)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() <= _opened:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	visible = false
	UIManager.close_menu(self)
