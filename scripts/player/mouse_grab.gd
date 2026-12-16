class_name MouseGrab
extends RefCounted
## The one place that locks and frees the mouse. While an automated test is running it only
## remembers it, and leaves the real mouse alone, so you can keep working on the other screen.

static var _held := false
static var _testing := -1


## Was the game started on one of the scenes in scenes/tests?
static func testing() -> bool:
	if _testing < 0:
		_testing = 0
		for a: String in OS.get_cmdline_args():
			if a.contains("scenes/tests/"):
				_testing = 1
	return _testing == 1


static func grab() -> void:
	if testing():
		_held = DisplayServer.get_name() != "headless"
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


static func free_mouse() -> void:
	_held = false
	if not testing():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


static func held() -> bool:
	return _held if testing() else Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## A test window takes no clicks, mouse moves or typing from you.
static func quiet_window(w: Window) -> void:
	if testing() and DisplayServer.get_name() != "headless":
		w.unfocusable = true
		w.mouse_passthrough = true
