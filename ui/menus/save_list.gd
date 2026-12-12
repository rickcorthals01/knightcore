class_name SaveList
extends VBoxContainer
## The list of saves, newest first: a picture, "Day 3, Evening · Get a job, bum" and the date.
## mode "load": click to load. mode "save": a "New save" row first; click a save to save over it.
## Each row has a Delete button (asks once).

signal done  # a save was loaded or made

var mode: String = "load"
var _rows: VBoxContainer
var _status: Label
var _confirm_delete: String = ""


func _init(list_mode: String = "load") -> void:
	mode = list_mode


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	add_child(UIStyle.header("Save" if mode == "save" else "Load"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 6)
	scroll.add_child(_rows)
	_status = UIStyle.label("", 13, UIStyle.TEXT_DIM)
	add_child(_status)
	refresh()


func refresh() -> void:
	for c in _rows.get_children():
		c.queue_free()
	if mode == "save":
		var why := SaveSystem.why_cant_save()
		var b := UIStyle.button("New save" if why == "" else why)
		b.custom_minimum_size = Vector2(0, 40)
		b.disabled = why != ""
		b.pressed.connect(func() -> void: _save(""))
		_rows.add_child(b)
	var saves := SaveSystem.list_saves()
	if saves.is_empty() and mode == "load":
		_rows.add_child(UIStyle.label("Empty", 14, UIStyle.TEXT_DIM))
	for meta: Dictionary in saves:
		_rows.add_child(_row(meta))


func _row(meta: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(128, 72)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if FileAccess.file_exists(meta.thumb):
		var img := Image.load_from_file(meta.thumb)
		if img:
			pic.texture = ImageTexture.create_from_image(img)
	row.add_child(pic)
	var main := UIStyle.button("")
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var kind := "Autosave  ·  " if meta.kind == "auto" else ""
	main.text = "%s\n%s%s" % [SaveSystem.describe(meta), kind, SaveSystem.date_text(meta)]
	if mode == "save":
		main.disabled = SaveSystem.why_cant_save() != ""
		main.pressed.connect(func() -> void: _save(meta.path))
	else:
		main.pressed.connect(func() -> void: _load(meta.path))
	row.add_child(main)
	var del := UIStyle.button("Delete")
	del.custom_minimum_size = Vector2(80, 0)
	del.pressed.connect(func() -> void:
		if _confirm_delete == meta.path:
			SaveSystem.delete_save(meta.path)
			_confirm_delete = ""
			_status.text = "Deleted"
			refresh()
		else:
			_confirm_delete = meta.path
			del.text = "Sure?")
	row.add_child(del)
	return row


func _save(path: String) -> void:
	# Hide the menu for a frame so the picture shows the game, not the menu.
	var layer := _menu_layer()
	if layer:
		layer.visible = false
	await RenderingServer.frame_post_draw
	var made := SaveSystem.save_to(path, "manual")
	if layer:
		layer.visible = true
	_status.text = "Saved" if made != "" else "Save failed"
	refresh()
	if made != "":
		done.emit()


func _load(path: String) -> void:
	if SaveSystem.load_save(path):
		done.emit()
	else:
		_status.text = "Can't load this save"


func _menu_layer() -> CanvasLayer:
	var n: Node = self
	while n and not n is CanvasLayer:
		n = n.get_parent()
	return n as CanvasLayer
