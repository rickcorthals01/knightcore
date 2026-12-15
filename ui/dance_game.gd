class_name DanceGame
extends CanvasLayer
## The dance (Phase 28, Dancing Hill and the séances): press the direction shown before its time runs
## out. Enough right steps and you've danced; too few and it starts over. Nothing else to lose.
## Await play(steps, need).

signal finished

const ACTIONS := ["move_forward", "move_left", "move_back", "move_right"]
## Seconds per step: from slow to quick over the dance.
const SLOW := 1.5
const QUICK := 0.9
const BETWEEN := 0.15

var steps := 12
var need := 7
var step := 0
var hits := 0
## The action to press now ("" between steps).
var wanted := ""
var playing := false
var _time := 0.0
var _pause := 0.0
var _rng := RandomNumberGenerator.new()
var _key: Label
var _count: Label
var _bar: ProgressBar


func _ready() -> void:
	layer = 6
	visible = false
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -130
	panel.offset_right = 130
	panel.offset_top = 60
	panel.offset_bottom = 230
	add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	_key = UIStyle.label("", 64, UIStyle.GOLD)
	_count = UIStyle.label("", 16, UIStyle.TEXT)
	for l: Label in [_key, _count]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 10
	col.add_child(_key)
	col.add_child(_bar)
	col.add_child(_count)


func play(step_count: int, needed: int) -> void:
	steps = step_count
	need = needed
	visible = true
	UIManager.open_menu(self, false)
	_begin()
	await finished


func _begin() -> void:
	step = 0
	hits = 0
	playing = true
	_rest(0.8)


func _rest(seconds: float) -> void:
	wanted = ""
	_pause = seconds
	_count.text = "%d/%d" % [hits, need]


func _process(delta: float) -> void:
	if not playing or get_tree().paused:
		return
	if wanted == "":
		_pause -= delta
		if _pause <= 0.0:
			_next()
		return
	_time -= delta
	_bar.value = 100.0 * _time / _step_time()
	if _time <= 0.0:
		_result(false)


func _step_time() -> float:
	return lerpf(SLOW, QUICK, float(step) / maxi(1, steps - 1))


func _next() -> void:
	if step >= steps:
		_end()
		return
	wanted = ACTIONS[_rng.randi() % ACTIONS.size()]
	_time = _step_time()
	_key.text = _key_name(wanted)
	_key.modulate = Color.WHITE


## The key bound to an action (so it's right on other keyboards and after rebinding).
func _key_name(action: String) -> String:
	for e: InputEvent in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k := e as InputEventKey
			if k.keycode == KEY_NONE and DisplayServer.get_name() != "headless":
				return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k.physical_keycode))
			return OS.get_keycode_string(k.keycode if k.keycode != KEY_NONE else k.physical_keycode)
	return action


func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	for a: String in ACTIONS:
		if event.is_action_pressed(a):
			press(a)
			get_viewport().set_input_as_handled()
			return


func press(action: String) -> void:
	if wanted != "":
		_result(action == wanted)


func _result(hit: bool) -> void:
	if hit:
		hits += 1
	_key.modulate = Color(0.5, 1.0, 0.5) if hit else Color(1.0, 0.4, 0.4)
	step += 1
	_rest(BETWEEN)


func _end() -> void:
	if hits < need:
		_begin()
		_key.text = "Again"
		return
	playing = false
	visible = false
	UIManager.close_menu(self)
	finished.emit()
