extends Node
## Player-adjustable settings, saved to user://settings.cfg. The Options menu edits these.

signal changed

const SETTINGS_PATH := "user://settings.cfg"

## Degrees the camera turns per pixel of mouse movement.
var mouse_sensitivity: float = 0.12
## Degrees per second at full stick tilt.
var gamepad_look_speed: float = 160.0
var invert_y: bool = false
var field_of_view: float = 75.0
var head_bob: bool = true
## false = hold the crouch key, true = press once to toggle.
var toggle_crouch: bool = false
## 0..1
var volume: float = 0.8
var fullscreen: bool = false
## The retro look: the 3D world (and your arms) render at RETRO_LINES lines and are scaled up with
## blocky pixels. The HUD, text and menus stay sharp.
var retro_look: bool = true
const RETRO_LINES := 360.0

const _KEYS := ["mouse_sensitivity", "gamepad_look_speed", "invert_y", "field_of_view", "head_bob", "toggle_crouch", "volume", "fullscreen", "retro_look"]


func _ready() -> void:
	load_settings()
	apply()
	get_tree().root.size_changed.connect(_apply_retro)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for key: String in _KEYS:
		set(key, cfg.get_value("settings", key, get(key)))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key: String in _KEYS:
		cfg.set_value("settings", key, get(key))
	cfg.save(SETTINGS_PATH)


## Changes one setting, applies it and saves.
func change(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	save_settings()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and (fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(want)
	_apply_retro()
	changed.emit()


## Low-resolution 3D: about RETRO_LINES lines tall whatever the window size, nearest-neighbour upscale.
func _apply_retro() -> void:
	var root := get_tree().root
	if retro_look:
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
		root.scaling_3d_scale = clampf(RETRO_LINES / maxf(float(root.size.y), 1.0), 0.1, 1.0)
	else:
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale = 1.0
