class_name ShopCounter
extends Interactable
## A shop counter: look at it and press E to open the shop. Buy only.

@export var shop: ShopData


func _ready() -> void:
	prompt = shop.display_name if shop else "Shop"


func can_interact(_player: Node) -> bool:
	return shop != null


func interact(player: Node) -> void:
	if not OpeningHours.is_open(shop.venue):
		player.get_node("HUD").notify("Closed")
		return
	player.get_node("ShopUI").open(shop)
