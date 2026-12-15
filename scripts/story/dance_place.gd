class_name DancePlace
extends Node3D
## The one free place in the circle on Dancing Hill: a ring of light on the ground. Stand on it and
## press E: first your gear comes off (all but head and weapon), then it starts.

const RADIUS := 1.1
const KEEP_ON := [ItemData.Slot.HEAD, ItemData.Slot.WEAPON]

signal taken

var prompt := "Dance"
var reach := 3.0
## The dances want your gear off; the altar doesn't.
var undress := true
## What you took off here, to put back on afterwards: item ids.
var _clothes: Array[String] = []


func _ready() -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.9
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.35, 0.5)
	ring.material_override = mat
	ring.scale.y = 0.3
	add_child(ring)


static func gear_on() -> bool:
	return Equipment.slots.keys().any(func(s: int) -> bool: return not s in KEEP_ON)


func stood_on_by(player: Node3D) -> bool:
	var d := player.global_position - global_position
	return visible and Vector2(d.x, d.z).length() < RADIUS and absf(d.y) < 2.0


func can_interact(player: Node) -> bool:
	prompt = "Undress" if undress and gear_on() else ("Dance" if undress else "Kneel")
	return stood_on_by(player)


func interact(player: Node) -> void:
	if not can_interact(player):
		return
	if prompt == "Undress":
		take_off()
	else:
		taken.emit()


func take_off() -> void:
	for slot: int in Equipment.slots.keys():
		if not slot in KEEP_ON:
			_clothes.append(Equipment.slots[slot])
			Equipment.unequip(slot)


## Back into what you took off here (unless something else is on by now).
func put_back_on() -> void:
	for id: String in _clothes:
		var item := Database.get_item(id)
		if item and not Equipment.slots.has(item.slot):
			Equipment.equip(id)
	_clothes.clear()
