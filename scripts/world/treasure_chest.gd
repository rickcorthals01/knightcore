class_name TreasureChest
extends Interactable
## An old chest with silver in it. You can open it once; after that it stays open and empty.

var silver := 0
var flag := ""
var _lid: Node3D


static func make(flag_: String, silver_: int) -> TreasureChest:
	var c := TreasureChest.new()
	c.name = "TreasureChest"
	c.flag = flag_
	c.silver = silver_
	c.prompt = "Open"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.25, 0.95, 0.85)
	col.shape = shape
	col.position.y = 0.47
	c.add_child(col)
	var k := OrcKit.new(c, "Chest")
	k.box(Vector3(0, 0.3, 0), Vector3(1.15, 0.6, 0.75), "wood")
	for x: float in [-0.45, 0.0, 0.45]:
		k.box(Vector3(x, 0.3, 0), Vector3(0.1, 0.63, 0.79), "iron")
	k.box(Vector3(0, 0.59, 0), Vector3(1.0, 0.03, 0.6), "black")
	k.done()
	c._lid = Node3D.new()
	c._lid.position = Vector3(0, 0.6, -0.37)
	c.add_child(c._lid)
	var l := OrcKit.new(c._lid, "Lid")
	l.box(Vector3(0, 0.1, 0.37), Vector3(1.17, 0.2, 0.77), "wood")
	l.box(Vector3(0, 0.24, 0.37), Vector3(1.17, 0.1, 0.5), "wood")
	for x: float in [-0.45, 0.0, 0.45]:
		l.box(Vector3(x, 0.15, 0.37), Vector3(0.1, 0.32, 0.8), "iron")
	l.box(Vector3(0, 0.02, 0.78), Vector3(0.2, 0.26, 0.06), "yellow")
	l.done()
	return c


func _ready() -> void:
	if GameState.get_flag(flag):
		_lid.rotation.x = -1.9


func can_interact(_player: Node) -> bool:
	return not GameState.get_flag(flag)


func interact(player: Node) -> void:
	if GameState.get_flag(flag):
		return
	GameState.set_flag(flag, true)
	PlayerStats.earn(silver)
	create_tween().tween_property(_lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var hud := player.get_node_or_null("HUD")
	if hud:
		hud.notify("+%s" % ModifierText.money(silver))
