class_name Pickup
extends Interactable
## Something lying around to pick up with E: a mushroom for a job, the Templars' car keys.
## Gives item_id (if set) and sets flag (if set), then goes.

signal picked(pickup: Pickup)

@export var item_id: String = ""
@export var flag: String = ""
## How many you get.
@export var amount: int = 1


## A small box of `color` you can pick up. Add it to the level, then set its position.
static func make(item: String, color: Color, box_size: Vector3 = Vector3(0.25, 0.2, 0.25)) -> Pickup:
	var p := Pickup.new()
	p.item_id = item
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size + Vector3.ONE * 0.2  # a bit bigger, easier to look at
	col.shape = shape
	col.position.y = box_size.y * 0.5
	p.add_child(col)
	var mesh := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = box_size
	mesh.mesh = b
	mesh.position.y = box_size.y * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.3  # a little glow, so you can spot it
	mesh.material_override = mat
	p.add_child(mesh)
	return p


func _ready() -> void:
	add_to_group("teleportable")
	var item := Database.get_item(item_id)
	prompt = "Take " + (item.display_name if item else "it") + (" x%d" % amount if amount > 1 else "")
	collision_layer = 1
	collision_mask = 0


func interact(player: Node) -> void:
	if item_id != "":
		Inventory.add(item_id, amount)
		var item := Database.get_item(item_id)
		player.get_node("HUD").notify(item.display_name if item else item_id)
	if flag != "":
		GameState.set_flag(flag)
	picked.emit(self)
	queue_free()
