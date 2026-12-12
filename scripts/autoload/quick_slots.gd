extends Node
## Quick slots 1-4: each holds a consumable (by item id). Press the number to use it.
## A slot keeps its item even at 0, so it's ready again when you buy more.

signal slots_changed

const SLOT_COUNT := 4

var slots: Array[String] = ["", "", "", ""]


func _ready() -> void:
	EventBus.item_changed.connect(_on_item_changed)


## Puts an item in a slot (and takes it out of any other slot).
func assign(slot: int, item_id: String) -> void:
	for i in SLOT_COUNT:
		if slots[i] == item_id:
			slots[i] = ""
	slots[slot] = item_id
	slots_changed.emit()


func clear_slot(slot: int) -> void:
	slots[slot] = ""
	slots_changed.emit()


func slot_of(item_id: String) -> int:
	return slots.find(item_id)


func _on_item_changed(item_id: String, new_count: int) -> void:
	# A new consumable goes into the first empty slot automatically.
	var item := Database.get_item(item_id)
	if new_count > 0 and item and item.use_style != ItemData.UseStyle.NONE and slot_of(item_id) < 0:
		var empty := slots.find("")
		if empty >= 0:
			slots[empty] = item_id
	slots_changed.emit()


func to_save_data() -> Dictionary:
	return {"slots": Array(slots)}


func from_save_data(data: Dictionary) -> void:
	var saved: Array = data.get("slots", [])
	for i in SLOT_COUNT:
		slots[i] = String(saved[i]) if i < saved.size() else ""
	slots_changed.emit()
