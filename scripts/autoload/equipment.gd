extends Node
## What the player is wearing. Equipping takes the item out of your bag; unequipping puts it back.

signal equipment_changed

## These slots only take gear for your class, so they stay empty until you pick one.
const CLASS_LOCKED_SLOTS: Array[int] = [ItemData.Slot.HEAD, ItemData.Slot.HANDS]
const STARTING_OUTFIT: Array[String] = ["rag_chestpiece", "rag_legs", "cheap_belt", "broken_boots"]
const SLOT_NAMES := {
	ItemData.Slot.HEAD: "Head", ItemData.Slot.HANDS: "Hands", ItemData.Slot.CHEST: "Chest",
	ItemData.Slot.LEGS: "Legs", ItemData.Slot.BELT: "Belt", ItemData.Slot.BOOTS: "Boots",
	ItemData.Slot.WEAPON: "Weapon",
}

## Slot (ItemData.Slot) -> item id.
var slots: Dictionary = {}
## Item id -> the colour you dyed it (GDD §44). Not here: its own colour.
var dyes: Dictionary = {}


func _ready() -> void:
	EventBus.player_class_changed.connect(_on_class_changed)
	reset_to_starting_outfit()


func reset_to_starting_outfit() -> void:
	slots.clear()
	for item_id in STARTING_OUTFIT:
		var item := Database.get_item(item_id)
		if item:
			slots[item.slot] = item_id
	equipment_changed.emit()


func get_equipped(slot: int) -> ItemData:
	return Database.get_item(slots.get(slot, ""))


## Returns "" if the item can be worn, or the reason it can't.
func why_cant_equip(item: ItemData) -> String:
	if item == null:
		return "Unknown item."
	if item.slot == ItemData.Slot.NONE:
		return "Can't wear"
	var player_class := int(GameState.player_class)
	if item.slot in CLASS_LOCKED_SLOTS and player_class == GameState.PlayerClass.NONE:
		return "Needs a class"
	if not item.allowed_classes.is_empty() and not player_class in item.allowed_classes:
		return "Only for: " + ", ".join(item.allowed_classes.map(_class_name))
	if GameState.get_flag("witch_maiden") and item.allowed_classes.is_empty():
		return "Corrupted gear only"
	if item.slot in CLASS_LOCKED_SLOTS and item.allowed_classes.is_empty():
		return "Head and hands gear must name a class (data error)."
	return ""


## Wears an item from your bag. Whatever was in that slot goes back into the bag.
func equip(item_id: String) -> bool:
	var item := Database.get_item(item_id)
	if why_cant_equip(item) != "" or not Inventory.has(item_id):
		return false
	Inventory.remove(item_id)
	if slots.has(item.slot):
		Inventory.add(slots[item.slot])
	slots[item.slot] = item_id
	equipment_changed.emit()
	return true


func unequip(slot: int) -> bool:
	if not slots.has(slot):
		return false
	Inventory.add(slots[slot])
	slots.erase(slot)
	equipment_changed.emit()
	return true


## Gives an item a colour of your own; a = 0 takes it off again.
func dye(item_id: String, color: Color) -> void:
	if color.a <= 0.0:
		dyes.erase(item_id)
	else:
		dyes[item_id] = color
	equipment_changed.emit()


## Every equipped item's [modifiers, multipliers].
func collect_modifiers() -> Array[Array]:
	var out: Array[Array] = []
	for slot: int in slots:
		var item := get_equipped(slot)
		if item:
			out.append([item.modifiers, item.multipliers])
	return out


func _on_class_changed(_new_class: int) -> void:
	# Take off anything the new class can't wear.
	for slot: int in slots.keys():
		if why_cant_equip(get_equipped(slot)) != "":
			unequip(slot)


func _class_name(c: int) -> String:
	return String(GameState.PlayerClass.keys()[c]).capitalize()


func to_save_data() -> Dictionary:
	var out := {}
	for slot: int in slots:
		out[str(slot)] = slots[slot]
	var dyed := {}
	for id: String in dyes:
		dyed[id] = (dyes[id] as Color).to_html()
	return {"slots": out, "dyes": dyed}


func from_save_data(data: Dictionary) -> void:
	slots.clear()
	dyes.clear()
	var dyed: Dictionary = data.get("dyes", {})
	for id: String in dyed:
		dyes[id] = Color.html(dyed[id])
	var saved: Dictionary = data.get("slots", {})
	for key: String in saved:
		if Database.get_item(saved[key]):
			slots[int(key)] = String(saved[key])
	equipment_changed.emit()
