class_name DeliveryPoint
extends Interactable
## Where a delivery job's parcel goes. Only shows "Deliver" while you have that job and the
## parcel. Its node name is the job's place (e.g. "JobDropGasStation").

func _ready() -> void:
	prompt = "Deliver"


func can_interact(_player: Node) -> bool:
	var j := QuestManager.job()
	return j != null and j.kind == JobData.Kind.DELIVER and j.place == name \
		and not QuestManager.job_is_done() and Inventory.has(j.item_id)


func interact(player: Node) -> void:
	var j := QuestManager.job()
	Inventory.remove(j.item_id)
	QuestManager.add_job_progress()
	player.get_node("HUD").notify("Delivered")
