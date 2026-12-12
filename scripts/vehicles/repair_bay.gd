class_name RepairBay
extends Interactable
## Globby's patches up a car parked in or by the workshop, for silver.
## (A stand-in until the City's Car Workshop.)

const CAR_RANGE := 10.0
## Whose opening hours it keeps (Globby's in Smalltowne, the Workshop in the City).
@export var venue: String = "globbys"


func _ready() -> void:
	prompt = "Repair"


func interact(player: Node) -> void:
	var hud: Node = player.get_node("HUD")
	if not OpeningHours.is_open(venue):
		hud.notify("Closed")
		return
	var c := FuelPump.nearest_car(self, CAR_RANGE)
	if c == null:
		hud.notify("No car")
		return
	if c.health >= 100.0:
		hud.notify("No damage")
		return
	if not PlayerStats.spend(c.repair_price()):
		hud.notify("Not enough silver")
		return
	c.repair()
	hud.notify("Repaired")
