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


# --- The bag's pages (GDD §46): endless, as many as you need ----------------------------------------

## This many of the same thing in one square. Clothes and weapons never stack.
const STACK := 10


## What's in each square, in order: [item id, how many]. The first stack of something in a quick slot
## is in that slot, not here. Quest items have a list of their own.
func stacks(quest: bool = false) -> Array[Array]:
	var ids: Array = items.keys().filter(func(id: String) -> bool:
		var item := Database.get_item(id)
		return item != null and item.quest_item == quest)
	# Clothes and weapons, then things to eat and drink, then the rest; what you found first comes first.
	var kinds := [[], [], []]
	for id: String in ids:
		var item := Database.get_item(id)
		kinds[0 if item.slot != ItemData.Slot.NONE else (1 if item.use_style != ItemData.UseStyle.NONE else 2)].append(id)
	var out: Array[Array] = []
	for id: String in kinds[0] + kinds[1] + kinds[2]:
		var left := count(id)
		var most := STACK if Database.get_item(id).slot == ItemData.Slot.NONE else 1
		if QuickSlots.slot_of(id) >= 0:
			left -= STACK
		while left > 0:
			out.append([id, mini(left, most)])
			left -= most
	return out
