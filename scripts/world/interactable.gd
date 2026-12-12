class_name Interactable
extends StaticBody3D
## Something the player can look at and use with E (interact). Extend this script and override
## interact(). Phase 5 builds on this for talking to people.

## Shown under the crosshair while you look at it, e.g. "Sleep" becomes "[E] Sleep".
@export var prompt: String = "Use"
## How close you need to be, in metres.
@export var reach: float = 2.5


## Return false to hide the prompt (e.g. a closed shop).
func can_interact(_player: Node) -> bool:
	return true


func interact(_player: Node) -> void:
	pass
