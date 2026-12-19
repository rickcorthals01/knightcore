extends CanvasLayer
## The in-game HUD, after the "Ignite the Depths" reference:
## bottom left: buff icons, then thin Health, Energy and Mana bars. No numbers, names or timers:
## the HUD stays quiet, and the character screen (C) has the details.
## Top centre: the enemy you're fighting (hidden until Phase 7 uses it). Centre: a crosshair dot.
## Also: the "[E] Sleep" prompt under the crosshair, a short notice when the time stage changes,
## and the fade to black for sleeping.
## Bottom right: quick slots 1-4 (what's in them and how many you have). Over the 3D view:
## the drunk screen effect.
##
## Every Control here must use MOUSE_FILTER_IGNORE, or it swallows mouse look
## (the captured mouse sits at the screen centre, right on the crosshair).

const BAR_WIDTH := 260.0
const ICON_SIZE := 38.0
## Behind an icon that's a picture.
const PICTURE_BACK := Color(0.13, 0.11, 0.17, 0.9)

var _crosshair: Control
var _health_bar: ProgressBar
var _energy_bar: ProgressBar
var _mana_bar: ProgressBar
var _buff_row: HBoxContainer
var _buff_icons: Dictionary = {}  # buff id -> the "x3" count label
var _enemy_box: VBoxContainer
var _enemy_name: Label
var _enemy_bar: ProgressBar
var _prompt: Label
var _stage_notice: Label
var _stage_tween: Tween
var _notice: Label
var _notice_tween: Tween
var _enemy_timer: float = 0.0
var _fade: ColorRect
var _last_day: int = -1
var _drunk_overlay: ColorRect
var _slot_row: HBoxContainer


func _ready() -> void:
	Training.ranked_up.connect(func(r: String) -> void: notify("Rank: %s" % r))
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_drunk_overlay = ColorRect.new()
	_drunk_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drunk_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/drunk.gdshader")
	_drunk_overlay.material = mat
	_drunk_overlay.visible = false
	root.add_child(_drunk_overlay)
	_edges = HurtEdges.new()
	root.add_child(_edges)
	_build_crosshair(root)
	_build_player_panel(root)
	_build_enemy_panel(root)
	_build_prompt_and_notice(root)
	_build_quick_slots(root)
	var tracker := QuestTracker.new()
	tracker.name = "QuestTracker"
	root.add_child(tracker)
	add_child(QuestLog.new())  # L
	Buffs.buffs_changed.connect(_rebuild_buffs)
	Clock.stage_changed.connect(_on_stage_changed)
	QuickSlots.slots_changed.connect(_rebuild_quick_slots)
	EventBus.dialogue_started.connect(func(_id: String) -> void: set_prompt(""))
	_rebuild_quick_slots()
	_last_day = Clock.day
	_rebuild_buffs()


var _edges: HurtEdges


## A red edge on the side a hit came from; amber: someone at your back is about to swing.
func hurt_from(turn: float, heavy: bool = false) -> void:
	_edges.show_from(turn, Color(0.75, 0.05, 0.03), 0.85 if heavy else 0.6)


func warn_from(turn: float) -> void:
	_edges.show_from(turn, Color(1.0, 0.65, 0.15), 0.7)


func _process(delta: float) -> void:
	if _enemy_timer > 0.0:
		_enemy_timer -= delta
		if _enemy_timer <= 0.0:
			hide_enemy()
	_crosshair.visible = MouseGrab.held()
	_set_bar(_health_bar, PlayerStats.health, PlayerStats.max_health)
	_set_bar(_energy_bar, PlayerStats.energy, PlayerStats.max_energy)
	_set_bar(_mana_bar, PlayerStats.mana, PlayerStats.max_mana)


## Shows the top-centre enemy bar. Call hide_enemy() when the fight ends.
func show_enemy(enemy_name: String, health: float, max_health: float) -> void:
	_enemy_box.visible = true
	_enemy_name.text = enemy_name
	_enemy_bar.max_value = max_health
	_enemy_bar.value = health


func hide_enemy() -> void:
	_enemy_box.visible = false


## Shows the enemy bar for a few seconds (hitting someone).
func flash_enemy(enemy_name: String, health: float, max_health: float) -> void:
	show_enemy(enemy_name, health, max_health)
	_enemy_timer = 4.0


## How drunk the screen looks, 0 (sober) to 1 (Wasted).
func set_drunk(amount: float) -> void:
	_drunk_overlay.visible = amount > 0.25
	if _drunk_overlay.visible:
		(_drunk_overlay.material as ShaderMaterial).set_shader_parameter("strength", amount)


## The Wizard Brew's colours (Brewed).
func set_brewed(on: bool) -> void:
	if on:
		_drunk_overlay.visible = true
	(_drunk_overlay.material as ShaderMaterial).set_shader_parameter("trippy", 1.0 if on else 0.0)


## The use prompt under the crosshair. Empty hides it.
func set_prompt(text: String) -> void:
	_prompt.text = "[E]  " + text if text != "" else ""


## Fades the screen to black (sleeping, blacking out). Works while the game is paused.
func fade_out(seconds: float) -> void:
	await _fade_to(1.0, seconds)


func fade_in(seconds: float) -> void:
	await _fade_to(0.0, seconds)


## Is the screen (partly) faded out?
func is_fading() -> bool:
	return _fade.color.a > 0.01


func _fade_to(alpha: float, seconds: float) -> void:
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade, "color:a", alpha, seconds)
	await tween.finished


## Briefly shows the new stage ("Evening"), or the day too when a new one starts ("Day 2, Sunrise").
## A short notice under the crosshair that fades by itself.
func notify(text: String) -> void:
	_notice.text = text
	if _notice_tween:
		_notice_tween.kill()
	_notice.modulate.a = 1.0
	_notice_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_notice_tween.tween_interval(maxf(1.5, text.length() * 0.06))
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, 0.6)


func notice_text() -> String:
	return _notice.text if _notice.modulate.a > 0.0 else ""


func _on_stage_changed(_stage: int) -> void:
	var text := Clock.stage_name()
	if Clock.day != _last_day:
		text = "Day %d, %s" % [Clock.day, text]
		_last_day = Clock.day
	_stage_notice.text = text
	if _stage_tween:
		_stage_tween.kill()
	_stage_notice.modulate.a = 0.0
	_stage_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_stage_tween.tween_property(_stage_notice, "modulate:a", 1.0, 0.8)
	_stage_tween.tween_interval(2.5)
	_stage_tween.tween_property(_stage_notice, "modulate:a", 0.0, 1.2)


## A big line in the middle of the screen for a while (e.g. "To be continued").
func show_banner(text: String, seconds: float = 4.0) -> void:
	_stage_notice.text = text
	if _stage_tween:
		_stage_tween.kill()
	_stage_notice.modulate.a = 0.0
	_stage_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_stage_tween.tween_property(_stage_notice, "modulate:a", 1.0, 0.8)
	_stage_tween.tween_interval(seconds)
	_stage_tween.tween_property(_stage_notice, "modulate:a", 0.0, 1.2)


func banner_text() -> String:
	return _stage_notice.text if _stage_notice.modulate.a > 0.0 or (_stage_tween and _stage_tween.is_running()) else ""


func _set_bar(bar: ProgressBar, value: float, max_value: float) -> void:
	bar.max_value = max_value
	bar.value = value


func _build_crosshair(root: Control) -> void:
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crosshair)
	for spec: Array in [[Color(0, 0, 0, 0.6), 6.0], [Color(1, 1, 1, 0.9), 4.0]]:
		var r := ColorRect.new()
		r.color = spec[0]
		r.size = Vector2(spec[1], spec[1])
		r.position = -r.size * 0.5
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crosshair.add_child(r)


func _build_player_panel(root: Control) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_left = 28
	box.offset_bottom = -26
	root.add_child(box)

	_buff_row = HBoxContainer.new()
	_buff_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_row.add_theme_constant_override("separation", 6)
	box.add_child(_buff_row)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)

	_health_bar = UIStyle.bar(UIStyle.HEALTH, Vector2(BAR_WIDTH, 10.0))
	box.add_child(_health_bar)
	_energy_bar = UIStyle.bar(UIStyle.ENERGY, Vector2(BAR_WIDTH, 6.0))
	box.add_child(_energy_bar)
	_mana_bar = UIStyle.bar(UIStyle.MANA, Vector2(BAR_WIDTH, 6.0))
	box.add_child(_mana_bar)


func _build_prompt_and_notice(root: Control) -> void:
	_prompt = UIStyle.label("", 14)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.offset_top = 26
	root.add_child(_prompt)

	_stage_notice = UIStyle.label("", 26, UIStyle.TEXT)
	_stage_notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_stage_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_stage_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_notice.offset_top = 110
	_stage_notice.modulate.a = 0.0
	root.add_child(_stage_notice)

	# Short notices under the crosshair ("Closed", "Not enough silver").
	_notice = UIStyle.label("", 18, UIStyle.TEXT)
	_notice.set_anchors_preset(Control.PRESET_CENTER)
	_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.offset_top = 60
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.modulate.a = 0.0
	root.add_child(_notice)

	# Last, so it covers everything.
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child.call_deferred(_fade)


func _build_quick_slots(root: Control) -> void:
	_slot_row = HBoxContainer.new()
	_slot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot_row.add_theme_constant_override("separation", 5)
	_slot_row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_slot_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_slot_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_slot_row.offset_right = -28
	_slot_row.offset_bottom = -26
	root.add_child(_slot_row)


## One small square per slot: the key number, the item, and how many you have.
func _rebuild_quick_slots() -> void:
	for child in _slot_row.get_children():
		child.queue_free()
	for i in QuickSlots.SLOT_COUNT:
		var item := Database.get_item(QuickSlots.slots[i])
		var have := Inventory.count(item.id) if item else 0
		var square := Panel.new()
		square.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		square.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = (PICTURE_BACK if item.picture() else item.icon_color.darkened(0.45)) if item and have > 0 else Color(0.06, 0.06, 0.07, 0.6)
		style.border_color = ItemFrame.color_of(item) if item and have > 0 else UIStyle.FRAME
		style.set_border_width_all(2)
		square.add_theme_stylebox_override("panel", style)
		square.modulate.a = 1.0 if item and have > 0 else 0.55
		_slot_row.add_child(square)
		var key := UIStyle.label(str(i + 1), 10, UIStyle.TEXT_DIM)
		key.position = Vector2(3, 0)
		square.add_child(key)
		if item:
			var letters := _icon_of(item.picture(), item.icon_text)
			letters.set_anchors_preset(Control.PRESET_FULL_RECT)
			square.add_child(letters)
			var count := UIStyle.label(str(have), 11, UIStyle.GOLD)
			count.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			count.grow_vertical = Control.GROW_DIRECTION_BEGIN
			count.offset_right = -2
			count.offset_bottom = 1
			square.add_child(count)


## A picture, or the letters if there's none yet.
func _icon_of(picture: Texture2D, text: String) -> Control:
	if picture:
		var pic := TextureRect.new()
		pic.texture = picture
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return pic
	var letters := UIStyle.label(text, 11)
	letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letters.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return letters


func _build_enemy_panel(root: Control) -> void:
	_enemy_box = VBoxContainer.new()
	_enemy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_enemy_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_enemy_box.offset_top = 22
	_enemy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_enemy_box)
	_enemy_name = UIStyle.label("", 15)
	_enemy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enemy_box.add_child(_enemy_name)
	_enemy_bar = UIStyle.bar(UIStyle.HEALTH, Vector2(420, 9))
	_enemy_box.add_child(_enemy_bar)
	_enemy_box.visible = false


# --- Buff icons ----------------------------------------------------------------
# One icon per kind of buff. Several copies (3 beers) show as one icon with "x3".

func _rebuild_buffs() -> void:
	for child in _buff_row.get_children():
		child.queue_free()
	_buff_icons.clear()
	for g: Dictionary in Buffs.grouped():
		var data: BuffData = g.data
		_buff_icons[data.id] = _make_icon(data)
	_update_counts()


func _make_icon(data: BuffData) -> Label:
	var square := Panel.new()
	square.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PICTURE_BACK if data.picture() else data.icon_color.darkened(0.25)
	# Buffs get a gold frame, debuffs a red one.
	style.border_color = UIStyle.BAD if data.is_debuff else UIStyle.GOLD.darkened(0.2)
	style.set_border_width_all(2)
	square.add_theme_stylebox_override("panel", style)
	_buff_row.add_child(square)
	var letters := _icon_of(data.picture(), data.icon_text)
	letters.set_anchors_preset(Control.PRESET_FULL_RECT)
	if data.picture() == null:
		letters.offset_bottom = -9  # Leave the bottom strip for the "x3" count.
	square.add_child(letters)
	var count := UIStyle.label("", 11, UIStyle.GOLD)
	count.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	count.grow_vertical = Control.GROW_DIRECTION_BEGIN
	count.offset_right = -2
	count.offset_bottom = 1
	square.add_child(count)
	return count


func _update_counts() -> void:
	for g: Dictionary in Buffs.grouped():
		var data: BuffData = g.data
		if _buff_icons.has(data.id):
			(_buff_icons[data.id] as Label).text = "x%d" % g.count if g.count > 1 else ""
