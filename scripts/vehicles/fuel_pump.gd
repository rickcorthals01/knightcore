class_name FuelPump
extends Interactable
## A gas pump: press E to fill the car parked beside it. A full tank costs Car.FULL_TANK_PRICE silver.

const CAR_RANGE := 4.5  # the car has to be parked right at the pump


func _ready() -> void:
	prompt = "Refuel"


func interact(player: Node) -> void:
	var hud: Node = player.get_node("HUD")
	var c := nearest_car(self, CAR_RANGE)
	if c == null:
		hud.notify("No car")
		return
	if c.fuel >= 0.99:
		hud.notify("Full")
		return
	var price := c.refuel_price()
	if not PlayerStats.spend(price):
		hud.notify("Not enough silver")
		return
	c.refuel(1.0)
	hud.notify("Refuelled")


## The closest car to `from` within `range_m` metres that nobody is driving, or null.
static func nearest_car(from: Node3D, range_m: float) -> Car:
	var best: Car = null
	var best_d := range_m
	for c: Car in from.get_tree().get_nodes_in_group("cars"):
		var d := c.global_position.distance_to(from.global_position)
		if d < best_d and c.driver == null:
			best = c
			best_d = d
	return best
