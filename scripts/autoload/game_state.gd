extends Node
## Story progress, the chosen class, and free-form story flags.

enum PlayerClass { NONE, KNIGHT, WIZARD, WITCH }

signal appearance_changed

var player_name: String = "HumbleHero"
var player_class: PlayerClass = PlayerClass.NONE
## Free-form story flags, e.g. flags["tessa_got_cigs"] = true. Read and written by dialogue.
var flags: Dictionary = {}
## The character creator's choice (see Looks).
var appearance: Dictionary = Looks.default_choice()


func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value
	EventBus.story_flag_changed.emit(flag, value)


func set_player_class(new_class: PlayerClass) -> void:
	player_class = new_class
	EventBus.player_class_changed.emit(new_class)


## Saves the character creator's choice.
func set_appearance(choice: Dictionary) -> void:
	appearance = choice.duplicate()
	appearance_changed.emit()


func to_save_data() -> Dictionary:
	return {"player_name": player_name, "player_class": player_class, "flags": flags, "appearance": appearance}


func from_save_data(data: Dictionary) -> void:
	player_name = data.get("player_name", "HumbleHero")
	player_class = int(data.get("player_class", PlayerClass.NONE)) as PlayerClass
	flags = data.get("flags", {})
	appearance = data.get("appearance", Looks.default_choice())
	appearance_changed.emit()
