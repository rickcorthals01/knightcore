extends Interactable
## A bed you can sleep in. In Smalltowne that's a room at the Tavern: 10 silver a night.
## The story flag "room_paid" makes the next night free (EnergyKnight pays in beat 3).

## Silver per night. 0 = free.
@export var price: int = 0


func _ready() -> void:
	_update_prompt()


func can_interact(_player: Node) -> bool:
	_update_prompt()
	return true


func _update_prompt() -> void:
	var free: bool = price == 0 or GameState.get_flag("room_paid")
	prompt = "Sleep" if free else "Sleep (%s)" % ModifierText.money(price)


func interact(player: Node) -> void:
	if GameState.get_flag("room_paid"):
		GameState.set_flag("room_paid", false)
	elif not PlayerStats.spend(price):
		player.get_node("HUD").notify("Not enough silver")
		return
	Sleeping.sleep(player)
