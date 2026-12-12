class_name VenueDoor
extends Interactable
## A door that shuts while its venue is closed (OpeningHours), e.g. the Job Center on day 1.
## It never shuts on you: while you're inside the building it stays open until you leave.

@export var venue: String = ""
## The building this door belongs to, and its floor size (local x, z), to tell if you're inside.
var building: Node3D
var building_size: Vector2 = Vector2.ZERO

var is_shut: bool = false
var _mesh: MeshInstance3D
var _col: CollisionShape3D
var _timer: float = 0.0


func _ready() -> void:
	prompt = "Door"
	for c in get_children():
		if c is MeshInstance3D:
			_mesh = c
		elif c is CollisionShape3D:
			_col = c
	refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.5
		refresh()


## Shuts or opens the door to match the opening hours.
func refresh() -> void:
	var shut := not OpeningHours.is_open(venue)
	if shut and _player_inside():
		shut = false
	if shut == is_shut and _mesh and _mesh.visible == shut:
		return
	is_shut = shut
	if _mesh:
		_mesh.visible = shut
	if _col:
		_col.set_deferred("disabled", not shut)


func can_interact(_player: Node) -> bool:
	return is_shut


func interact(player: Node) -> void:
	player.get_node("HUD").notify("Closed")


func _player_inside() -> bool:
	if building == null:
		return false
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null:
		return false
	var l := building.to_local(p.global_position)
	return absf(l.x) < building_size.x * 0.5 and absf(l.z) < building_size.y * 0.5
