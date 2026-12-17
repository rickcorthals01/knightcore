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
## The view moves a tiny bit along when you hit someone.
var hit_nudge: bool = true
## false = hold the crouch key, true = press once to toggle.
var toggle_crouch: bool = false
## 0..1
var volume: float = 0.8
var music_volume: float = 0.7
var fullscreen: bool = false
## The retro look: people and everything you can use are pixelated; the world around them is smooth
## (GDD §30, PixelLook).
var retro_look: bool = true
## The main menu shows the world live; off = the still picture (for slow computers).
var moving_menu: bool = true


const _KEYS := ["mouse_sensitivity", "gamepad_look_speed", "invert_y", "field_of_view", "head_bob", "hit_nudge", "toggle_crouch", "volume", "music_volume", "fullscreen", "retro_look", "moving_menu"]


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
	for arg in OS.get_cmdline_args():  # tests never change your own settings
		if "scenes/tests/" in arg or arg.begins_with("tools/") or "res://tools/" in arg:
			return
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
	apply_music()
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and (fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(want)
	_apply_retro()
	changed.emit()


## (The Music bus is there once a level has started.)
func apply_music() -> void:
	var i := AudioServer.get_bus_index("Music")
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(music_volume, 0.0001)))
		AudioServer.set_bus_mute(i, music_volume <= 0.001)


var _pixels: PixelLook


## The world is always sharp; with the retro look on, people and things you can use are pixelated (PixelLook).
func _apply_retro() -> void:
	var root := get_tree().root
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = 1.0
	if _pixels == null:
		_pixels = PixelLook.new()
		_pixels.name = "PixelLook"
		add_child(_pixels)
	_pixels.switch(retro_look)
