class_name MagpieNest
extends Interactable
## Shiny things the magpies stole (Mud Swamps). You can take them once.

const FLAG := "swamp_nest_taken"
const SILVER := 120
var _shiny: Node3D


func _init() -> void:
	prompt = "Take the shiny things"
	reach = 3.0
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.95
	shape.height = 0.7
	col.shape = shape
	col.position.y = 0.1
	add_child(col)
	_shiny = Node3D.new()
	add_child(_shiny)
	var k := OrcKit.new(_shiny, "Shiny")
	var gold := OrcKit.glow(Color(1.0, 0.75, 0.25), 0.5)
	var silver := OrcKit.glow(Color(0.8, 0.9, 1.0), 0.45)
	for i in 22:
		var d := Vector2.from_angle(i * 2.4) * 0.17 * sqrt(i)
		k.log_(Vector3(d.x, 0.12 + 0.02 * (i % 4), d.y), Vector3(d.x + 0.015, 0.16 + 0.02 * (i % 4), d.y), 0.1, ["gold", "silver"][i % 2], -1.0, 8)
	k.log_(Vector3(-0.4, 0.15, 0.2), Vector3(0.3, 0.42, 0.45), 0.03, "silver")  # a spoon
	k.ball(Vector3(-0.42, 0.14, 0.19), Vector3(0.1, 0.05, 0.13), "silver", 7, 4)
	k.box(Vector3(0.35, 0.3, -0.3), Vector3(0.3, 0.42, 0.04), "silver", Vector3(0.5, 0.7, 0))  # a mirror
	k.done({"gold": gold, "silver": silver})


func _ready() -> void:
	_shiny.visible = can_interact(null)


func can_interact(_player: Node) -> bool:
	return not GameState.get_flag(FLAG)


func interact(player: Node) -> void:
	if not can_interact(player):
		return
	GameState.set_flag(FLAG, true)
	_shiny.visible = false
	PlayerStats.earn(SILVER)
	var hud := player.get_node_or_null("HUD")
	if hud:
		hud.notify("+%s" % ModifierText.money(SILVER))
