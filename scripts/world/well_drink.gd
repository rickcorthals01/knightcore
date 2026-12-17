class_name WellDrink
extends Interactable
## Drinking from the Mana Well: your Mana is full. Once per part of the day.

const FLAG := "well_sip"


func _ready() -> void:
	prompt = "Drink"
	reach = 2.8


static func _now() -> int:
	return Clock.day * 10 + int(Clock.stage)


static func can_drink() -> bool:
	return int(GameState.flags.get(FLAG, -1)) != _now()


func interact(player: Node) -> void:
	var hud := player.get_node_or_null("HUD")
	if not can_drink():
		if hud:
			hud.notify("One sip each.")
		return
	GameState.flags[FLAG] = _now()
	PlayerStats.mana = PlayerStats.max_mana
	if hud:
		hud.notify("Mana full")
