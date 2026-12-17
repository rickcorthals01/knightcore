class_name Ladder
extends Interactable
## Press E to climb: at the bottom you go up, at the top you go down. Animals can't follow.

const TIME := 0.9

## Where you stand, in the ladder's parent's space.
var bottom := Vector3.ZERO
var top := Vector3.ZERO
var _busy := false


func _ready() -> void:
	prompt = "Climb"
	reach = 3.2


func can_interact(player: Node) -> bool:
	return not _busy and player.get("car") == null


func interact(player: Node) -> void:
	var who := player as CharacterBody3D
	var space := get_parent() as Node3D
	var a := space.to_global(bottom)
	var b := space.to_global(top)
	var up := who.global_position.y < (a.y + b.y) * 0.5
	var over := Vector3(a.x, b.y + 0.2, a.z)  # next to the platform, just as high
	_busy = true
	who.set_physics_process(false)
	who.velocity = Vector3.ZERO
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(who, "global_position", over, TIME if up else TIME * 0.35)
	t.tween_property(who, "global_position", b if up else a, TIME * 0.35 if up else TIME)
	await t.finished
	if is_instance_valid(who):
		who.set_physics_process(true)
	_busy = false
