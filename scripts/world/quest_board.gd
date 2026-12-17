class_name QuestBoard
extends Interactable
## A hub's quest board (GDD §36): press E to see today's quests, take one or hand it in.

var hub := ""


static func make(hub_: String) -> QuestBoard:
	var b := QuestBoard.new()
	b.name = "QuestBoard"
	b.hub = hub_
	b.prompt = "Quests"
	b.reach = 3.0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 2.6, 0.35)
	col.shape = shape
	col.position.y = 1.3
	b.add_child(col)
	var k := OrcKit.new(b, "Board")
	for x: float in [-1.45, 1.45]:
		k.log_(Vector3(x, -0.4, 0), Vector3(x, 2.75, 0), 0.11, "dark", 0.1)
	for i in 5:
		k.box(Vector3(0, 0.85 + i * 0.33, 0), Vector3(2.8, 0.36, 0.1), "wood", Vector3(0, 0, 0.008 * (i % 3 - 1)))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0, 2.8, s * 0.28), Vector3(3.5, 0.08, 0.66), "dark", Vector3(s * 0.5, 0, 0))
	for p: Array in [[-0.95, 1.75, 0.05, "sack"], [0.0, 1.5, -0.06, "bone"], [0.92, 1.72, 0.03, "sack"], [-0.5, 1.12, -0.09, "bone"], [0.62, 1.05, 0.1, "sack"]]:
		k.box(Vector3(p[0], p[1], 0.075), Vector3(0.52, 0.66, 0.02), p[3], Vector3(0, 0, p[2]))
		k.ball(Vector3(p[0], float(p[1]) + 0.26, 0.1), Vector3.ONE * 0.035, "red", 6, 4)
		for i in 4:
			k.box(Vector3(p[0], float(p[1]) + 0.12 - i * 0.1, 0.087), Vector3(0.36 - 0.06 * (i % 2), 0.025, 0.005), "black", Vector3(0, 0, p[2]))
	k.done()
	return b


func interact(player: Node) -> void:
	var ui := BoardUI.new()
	ui.hub = hub
	player.add_child(ui)
