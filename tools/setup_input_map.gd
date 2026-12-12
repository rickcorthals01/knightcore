extends SceneTree
## One-off tool: writes Knightcore's input actions into project.godot.
## Run from the project folder with:
##   godot --headless --script res://tools/setup_input_map.gd
## Safe to run again; it overwrites these actions with the defaults below.

const DEADZONE := 0.2


func _key(physical_keycode: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = physical_keycode
	return e


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


func _pad_button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _pad_axis(axis: JoyAxis, direction: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = direction
	return e


func _init() -> void:
	var actions := {
		# Movement
		"move_forward": [_key(KEY_W), _pad_axis(JOY_AXIS_LEFT_Y, -1.0)],
		"move_back": [_key(KEY_S), _pad_axis(JOY_AXIS_LEFT_Y, 1.0)],
		"move_left": [_key(KEY_A), _pad_axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [_key(KEY_D), _pad_axis(JOY_AXIS_LEFT_X, 1.0)],
		"sprint": [_key(KEY_SHIFT), _pad_button(JOY_BUTTON_LEFT_STICK)],
		"crouch": [_key(KEY_CTRL), _pad_button(JOY_BUTTON_RIGHT_STICK)],
		"jump": [_key(KEY_SPACE), _pad_button(JOY_BUTTON_A)],
		# Camera (gamepad; the mouse is handled directly in code)
		"look_left": [_pad_axis(JOY_AXIS_RIGHT_X, -1.0)],
		"look_right": [_pad_axis(JOY_AXIS_RIGHT_X, 1.0)],
		"look_up": [_pad_axis(JOY_AXIS_RIGHT_Y, -1.0)],
		"look_down": [_pad_axis(JOY_AXIS_RIGHT_Y, 1.0)],
		# Actions
		"interact": [_key(KEY_E), _pad_button(JOY_BUTTON_X)],
		"attack": [_mouse(MOUSE_BUTTON_LEFT), _pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)],
		"block": [_mouse(MOUSE_BUTTON_RIGHT), _pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)],
		"car_enter_exit": [_key(KEY_F), _pad_button(JOY_BUTTON_Y)],
		"handbrake": [_key(KEY_SPACE), _pad_button(JOY_BUTTON_B)],
		"orb_menu": [_key(KEY_TAB), _pad_button(JOY_BUTTON_BACK)],
		"pause": [_key(KEY_ESCAPE), _pad_button(JOY_BUTTON_START)],
		"character_screen": [_key(KEY_C), _pad_button(JOY_BUTTON_DPAD_UP)],
		"quick_slot_1": [_key(KEY_1), _pad_button(JOY_BUTTON_DPAD_LEFT)],
		"quick_slot_2": [_key(KEY_2), _pad_button(JOY_BUTTON_DPAD_DOWN)],
		"quick_slot_3": [_key(KEY_3), _pad_button(JOY_BUTTON_DPAD_RIGHT)],
		"quick_slot_4": [_key(KEY_4), _pad_button(JOY_BUTTON_RIGHT_SHOULDER)],
		"switch_weapon": [_key(KEY_Q), _pad_button(JOY_BUTTON_LEFT_SHOULDER)],
		"debug_menu": [_key(KEY_F1)],
	}
	for action: String in actions:
		ProjectSettings.set_setting("input/" + action, {"deadzone": DEADZONE, "events": actions[action]})
	var err := ProjectSettings.save()
	print("Input map written: %d actions (%s)" % [actions.size(), error_string(err)])
	quit()
