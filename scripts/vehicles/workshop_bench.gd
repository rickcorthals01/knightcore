class_name WorkshopBench
extends Interactable
## The workshop's stand (Phase 30): park your car by it for upgrades, paint and repairs, or have
## your own first car brought over.

@export var venue: String = "globbys"
## Where your car is put when you call it back (beside the stand, its own space) and its facing.
var bring_spot := Vector3(0, 0.4, 6)
var bring_yaw := 0.0
## Where the next free place is if someone is parked there.
var bring_step := Vector3(0, 0, 5.5)


func _ready() -> void:
	prompt = "Workshop"


func interact(player: Node) -> void:
	var hud: Node = player.get_node("HUD")
	if not OpeningHours.is_open(venue):
		hud.notify("Closed")
		return
	var c := near_car()
	if c == null and Car.yours(get_tree()) == null:
		hud.notify("No car" if FuelPump.nearest_car(self, RepairBay.CAR_RANGE) == null else "Not your car")
		return
	var ui := player.get_node_or_null("WorkshopUI") as WorkshopUI
	if ui == null:
		ui = WorkshopUI.new()
		ui.name = "WorkshopUI"
		player.add_child(ui)
	ui.open(c, self)


## The closest of your cars parked here, or null.
func near_car() -> Car:
	var best: Car = null
	var best_d := RepairBay.CAR_RANGE
	for c: Car in get_tree().get_nodes_in_group("cars"):
		var d := c.global_position.distance_to(global_position)
		if d < best_d and c.driver == null and c.is_yours():
			best = c
			best_d = d
	return best


## Your own car isn't here: it can be brought over.
func can_bring() -> bool:
	var c := Car.yours(get_tree())
	return c != null and c.driver == null and c.global_position.distance_to(global_position) > RepairBay.CAR_RANGE


## Puts your first car by the stand, moving whatever is parked there.
func bring() -> Car:
	var c := Car.yours(get_tree())
	if c == null:
		return null
	var at := global_transform * bring_spot
	var step := 0
	while step < 4 and _taken(at, c):
		step += 1
		at = global_transform * (bring_spot + bring_step * step)
	c.place(at, global_rotation.y + bring_yaw)
	return c


func _taken(at: Vector3, mine: Car) -> bool:
	return get_tree().get_nodes_in_group("cars").any(func(c: Car) -> bool: return c != mine and c.global_position.distance_to(at) < 4.6)
