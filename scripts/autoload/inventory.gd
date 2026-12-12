extends Node
## Item counts by id, e.g. {"cigarette": 5}. Item definitions come in Phase 3 (data/items/).

var items: Dictionary = {}


func has(item_id: String, amount: int = 1) -> bool:
	return count(item_id) >= amount


func count(item_id: String) -> int:
	return int(items.get(item_id, 0))


func add(item_id: String, amount: int = 1) -> void:
	items[item_id] = count(item_id) + amount
	EventBus.item_changed.emit(item_id, count(item_id))


func remove(item_id: String, amount: int = 1) -> bool:
	if not has(item_id, amount):
		return false
	items[item_id] = count(item_id) - amount
	if count(item_id) <= 0:
		items.erase(item_id)
	EventBus.item_changed.emit(item_id, count(item_id))
	return true


func to_save_data() -> Dictionary:
	return {"items": items}


func from_save_data(data: Dictionary) -> void:
	items = {}
	var saved: Dictionary = data.get("items", {})
	for item_id: String in saved:
		items[item_id] = int(saved[item_id])
