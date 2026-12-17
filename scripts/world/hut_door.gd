class_name HutDoor
extends Interactable
## The door of the hut in the Mud Swamps. Who lives there isn't decided yet (GDD §33.2), so nobody opens.


func _init() -> void:
	prompt = "Knock"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 2.3, 0.3)
	col.shape = shape
	add_child(col)
	var k := OrcKit.new(self, "Door")
	for i in 4:
		k.box(Vector3(-0.5 + i * 0.335, 0, 0), Vector3(0.31, 2.3 - 0.08 * (i % 2), 0.12), "dark")
	for y: float in [-0.7, 0.65]:
		k.box(Vector3(0, y, 0.08), Vector3(1.3, 0.14, 0.05), "iron")
	k.ball(Vector3(0.45, -0.05, 0.12), Vector3.ONE * 0.08, "yellow", 6, 4)
	k.done()


func interact(player: Node) -> void:
	var hud := player.get_node_or_null("HUD")
	if hud:
		hud.notify("Nobody's home.")
