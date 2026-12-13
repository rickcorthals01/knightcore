class_name CottageHatch
extends Interactable
## A trapdoor or a ladder (Phase 27): E calls `use` with the player. `allowed` can say no.

var use: Callable
var allowed: Callable


func can_interact(_player: Node) -> bool:
	return allowed.is_null() or allowed.call()


func interact(player: Node) -> void:
	if use.is_valid():
		use.call(player)
