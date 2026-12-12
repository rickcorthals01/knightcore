class_name JobDesk
extends Interactable
## The Job Center desk. The clerk behind it hands out the jobs; the desk only says if it's open.

func _ready() -> void:
	prompt = "Jobs"


func interact(player: Node) -> void:
	player.get_node("HUD").notify("Talk to the clerk" if OpeningHours.is_open("job_center") else "Closed")
