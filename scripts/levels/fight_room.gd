class_name FightRoom
extends Node3D
## A walled yard high above the world for trying out fights (GDD §40.11). F1 > Fight room takes you there;
## F2 (or the board) picks enemies. Nothing in here counts: no quests, no drops, no silver lost, no saves.

## Where it hangs: far above everything.
const PLACE := Vector3(-300, 400, -300)
const HALF := 28.0
const START := Vector3(0, 0.1, 20)
## Where the wall room's row of walls has its middle.
const WALLS_X := 0.0

## name -> what make() builds
const ENEMIES := [["Goblin", "goblin"], ["Orc", "orc"], ["Templar", "templar"], ["Templar Captain", "captain"],
	["Thug", "thug"], ["Hospital Guard", "guard"], ["Loverboy", "loverboy"], ["Mildred", "mildred"], ["Mother Morwen", "morwen"],
	["Wolf", "wolf"], ["Boar", "boar"], ["Tusker", "tusker"], ["Giant Boar", "giant_boar"],
	["Small Elemental", "puddle"], ["Elemental", "elemental"], ["Big Elemental", "big_elemental"],
	["Spider", "spider"], ["Broodmother", "broodmother"], ["Snake", "snake"], ["Leech", "leech"], ["Crocodile", "crocodile"],
	["Slug", "slug"], ["Demon", "demon"], ["Leadhead", "leadhead"], ["Succubus", "succubus"]]

static var here: FightRoom

var player: Node3D
var menu: FightRoomMenu
## Health, and Energy and Mana, never run out.
var endless_health := false
var endless_power := false

var _came_from := Transform3D.IDENTITY
var _was_knockout := false
var _ready_to_go: Array[NPC] = []


## Takes you there (or back to the start of it).
static func enter(who: Node3D) -> FightRoom:
	if who.get("car"):
		who.call("exit_car")
	if not is_instance_valid(here):
		here = FightRoom.new()
		here.name = "FightRoom"
		here.player = who
		who.get_parent().add_child(here)
		here.global_position = PLACE
		here._came_from = who.global_transform
		here._was_knockout = who.knockout_only
		who.knockout_only = true
		who.knocked_out.connect(here._knocked_out)
	here._to_start()
	who.get_node("HUD").notify("F2: enemies")
	return here


static func is_open() -> bool:
	return is_instance_valid(here)


func leave() -> void:
	if menu:
		menu.close()
	clear()
	PlayerCombat.all_moves = false
	player.knocked_out.disconnect(_knocked_out)
	player.knockout_only = _was_knockout
	player.global_transform = _came_from
	player.velocity = Vector3.ZERO
	PlayerStats.refill()
	var streamer := get_tree().get_first_node_in_group("region_streamer")
	if streamer:
		streamer.update_now()
	here = null
	queue_free()


func _exit_tree() -> void:
	if here == self or here == null:
		PlayerCombat.all_moves = false
		here = null


func _to_start() -> void:
	player.global_position = to_global(START)
	player.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO


## F1 > Wall room: one of every kind of wall, with all weapons and spells (GDD §43.6).
func to_walls() -> void:
	PlayerCombat.all_moves = true
	player.global_position = to_global(Vector3(WALLS_X, 0.1, HALF - 5.0))
	player.rotation = Vector3(0, PI, 0)
	player.get_node("HUD").notify("Q: weapons and spells")


func _knocked_out() -> void:
	clear()
	_to_start()


# --- Enemies -------------------------------------------------------------------------------------

static func make(kind: String) -> NPC:
	var n: NPC
	match kind:
		"goblin": n = People.goblin()
		"orc": n = People.orc()
		"templar": n = People.templar()
		"captain": n = People.templar_captain()
		"thug": n = People.squat_thug(randi() % 3)
		"guard": n = People.hospital_guard()
		"loverboy": n = People.loverboy()
		"mildred": n = People.mildred()
		"morwen": n = People.morwen()
		"giant_boar": n = GiantBoar.make()
		_: n = People.animal(kind)
	n.practice = true
	n.story_person = false
	n.dialogue = null
	if not n is GiantBoar:
		n.team = "hostile"
	n.can_die = true
	n.sight = 80.0
	n.aggressive = true
	return n


## Puts them in front of you. They start when the menu closes.
func add(kind: String, count: int) -> void:
	for i in count:
		var n := make(kind)
		n.aggressive = false
		add_child(n)
		var a := PI + (i - (count - 1) * 0.5) * 0.42
		var at := player.global_position + player.global_basis * Vector3(sin(a), 0, cos(a)) * (9.0 if count > 1 or kind != "giant_boar" else 14.0)
		var l := to_local(at)
		l.x = clampf(l.x, -HALF + 3.0, HALF - 3.0)
		l.z = clampf(l.z, -HALF + 3.0, HALF - 3.0)
		l.y = 0.15
		n.position = l
		var to := player.global_position - n.global_position
		n.global_rotation.y = atan2(-to.x, -to.z)
		_ready_to_go.append(n)


func start() -> void:
	for n in _ready_to_go:
		if is_instance_valid(n):
			n.aggressive = true
	_ready_to_go.clear()


func clear() -> void:
	_ready_to_go.clear()
	for c in get_children():
		if c is NPC:
			c.queue_free()
		elif String(c.name).contains("Ragdoll") or c is Bolt:
			c.queue_free()
	GiantBoar.mend_stones(get_tree())


func living() -> int:
	return get_children().filter(func(c: Node) -> bool: return c is NPC and not (c as NPC).is_down() and not c.is_queued_for_deletion()).size()


# --- The place -----------------------------------------------------------------------------------

func _ready() -> void:
	var k := OrcKit.new(self, "Yard")
	k.box(Vector3(0, -0.5, 0), Vector3(HALF * 2.0 + 2.0, 1.0, HALF * 2.0 + 2.0), "sack", 0.0, true)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (HALF + 0.5), 2.5, 0), Vector3(1.0, 6.0, HALF * 2.0 + 2.0), "stone", 0.0, true)
		k.box(Vector3(0, 2.5, s * (HALF + 0.5)), Vector3(HALF * 2.0 + 2.0, 6.0, 1.0), "stone", 0.0, true)
		for i in 9:
			k.log_(Vector3(s * (HALF - 0.1), 0, -24.0 + i * 6.0), Vector3(s * (HALF - 0.1), 6.0, -24.0 + i * 6.0), 0.3, "dark", 0.24, 8)
			k.log_(Vector3(-24.0 + i * 6.0, 0, s * (HALF - 0.1)), Vector3(-24.0 + i * 6.0, 6.0, s * (HALF - 0.1)), 0.3, "dark", 0.24, 8)
	for p: Vector3 in [Vector3(-9, 0, -4), Vector3(9, 0, -4), Vector3(-14, 0, 12), Vector3(14, 0, 12)]:  # posts for boars to run into
		k.log_(p, p + Vector3(0, 4.5, 0), 0.5, "wood", 0.42, 9)
		k.solid_round(p, 0.5, 4.5)
	k.done()
	_walls()
	for i in 4:  # and stones the Giant Boar can break
		var a := TAU * (i + 0.5) / 4.0
		var stone := Node3D.new()
		stone.name = "Stone%d" % i
		stone.add_to_group("meadow_stones")
		stone.position = Vector3(cos(a) * 19.0, 0, sin(a) * 17.0 - 2.0)
		add_child(stone)
		var ks := OrcKit.new(stone, "BigStone")
		ks.stone(Vector3(0, 1.0, 0), Vector3(2.8, 6.0, 2.4), i * 0.9)
		ks.solid_round(Vector3(0, -0.2, 0), 1.2, 4.0)
		ks.done()
	for x: float in [-1.0, 1.0]:  # light at night
		for z: float in [-1.0, 1.0]:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.78, 0.5)
			lamp.light_energy = 1.6
			lamp.omni_range = 26.0
			lamp.position = Vector3(x * 18.0, 5.5, z * 18.0)
			add_child(lamp)
	var board := Board.new()
	board.room = self
	board.position = Vector3(4.0, 0, 17.0)
	board.rotation.y = -0.5
	add_child(board)
	menu = FightRoomMenu.new()
	menu.name = "FightRoomMenu"
	menu.room = self
	add_child(menu)


## One of everything you can hit, along the wall behind the start.
func _walls() -> void:
	var pond := ShaderMaterial.new()
	pond.shader = load("res://assets/shaders/pond.gdshader")
	pond.set_shader_parameter("pond_tex", load(WorldLook.TEX % "pond"))
	var row := [["Stone", WorldLook.material("stone_wall", 3.0)], ["Plaster", WorldLook.material("plaster", 2.5)], ["Wood", WorldLook.material("planks", 2.0)],
		["Tree", WorldLook.material("bark", 2.0)], ["Metal", OrcKit.look("iron")], ["Earth", WorldLook.material("dirt", 2.5)],
		["Cloth", OrcKit.look("hide")], ["Bush", WorldLook.material("hedge", 2.0)], ["Glass", ShopKit.pane()], ["Water", pond]]
	for i in row.size():
		var x := WALLS_X + (i - (row.size() - 1) * 0.5) * 4.6
		var water: bool = row[i][0] == "Water"
		var body := StaticBody3D.new()
		body.name = "Wall%s" % row[i][0]
		body.set_meta("mat", row[i][1])
		body.position = Vector3(x, 0.08 if water else 1.6, HALF - (2.2 if water else 0.75))
		add_child(body)
		var shape := BoxShape3D.new()
		shape.size = Vector3(3.6, 0.16, 3.6) if water else Vector3(3.8, 3.2, 0.5)
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)
		WorldLook.mesh(body, WorldLook.slab(shape.size), Vector3.ZERO, row[i][1])
		var text := Label3D.new()
		text.text = row[i][0]
		text.font_size = 64
		text.pixel_size = 0.006
		text.modulate = Color(0.95, 0.88, 0.65)
		text.outline_size = 12
		text.position = Vector3(x, 3.6, HALF - 1.1)
		text.rotation.y = PI
		add_child(text)


func _process(_delta: float) -> void:
	if player == null or player.is_dead:
		return
	if endless_health:
		PlayerStats.health = PlayerStats.max_health
	if endless_power:
		PlayerStats.energy = PlayerStats.max_energy
		PlayerStats.mana = PlayerStats.max_mana
	if player.global_position.y < PLACE.y - 5.0:  # knocked over the wall
		_to_start()


## The board by the start: the same menu as F2.
class Board:
	extends StaticBody3D

	var room: FightRoom
	var prompt := "Pick enemies"
	var reach := 3.0

	func _ready() -> void:
		name = "EnemyBoard"
		var k := OrcKit.new(self, "Board")
		k.log_(Vector3(-0.7, 0, 0), Vector3(-0.7, 2.1, 0), 0.07, "dark")
		k.log_(Vector3(0.7, 0, 0), Vector3(0.7, 2.1, 0), 0.07, "dark")
		k.box(Vector3(0, 1.5, 0), Vector3(1.5, 0.95, 0.07), "wood")
		k.done()
		var text := Label3D.new()
		text.text = "ENEMIES\n[F2]"
		text.font_size = 64
		text.pixel_size = 0.004
		text.modulate = Color(0.95, 0.88, 0.65)
		text.outline_size = 10
		text.position = Vector3(0, 1.5, 0.05)
		add_child(text)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.6, 2.1, 0.2)
		col.shape = shape
		col.position.y = 1.05
		add_child(col)

	func can_interact(_who: Node) -> bool:
		return true

	func interact(_who: Node) -> void:
		room.menu.open()
