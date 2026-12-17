class_name GoblinToll
extends RoadEvent
## Two goblins and a plank across the road. Pay, refuse and fight, or drive through it. The price goes up.

const PRICES := [2, 5, 9]
const BOX := 6  # silver in their money box
const BREAK_SPEED := 5.0

var grub: NPC
var nib: NPC
## How it ended: "" (still closed), "paid", "poor", "broke" or "beat".
var ended := ""
var _bar: Node3D
var _block: StaticBody3D
var _greeted := false
var _cheated := false
var _noisy := false
var _fighting := false


func price() -> int:
	return int(PRICES[mini(visit, PRICES.size() - 1)]) + (1 if _noisy else 0)


func build() -> void:
	GameState.set_flag("toll_answer", "")
	GameState.set_flag("toll_price", price())
	grub = _goblin("Grub", -5.0)
	nib = _goblin("Nib", 5.0)
	var last := str(GameState.get_flag("toll_last", ""))
	var cues := {"paid": "toll_paid_before", "broke": "toll_broke_before", "beat": "toll_beat_before"}
	grub.dialogue_cue = "toll_first" if visit == 0 else str(cues.get(last, "toll_again"))
	nib.dialogue_cue = grub.dialogue_cue  # from your own lane you reach him, not Grub
	# The plank, on two trestles.
	var f := RoadPath.forward(s)
	_block = StaticBody3D.new()
	_block.add_to_group("road_block")
	add_child(_block)
	_block.global_transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), RoadPath.centre(s))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(7.6, 1.1, 0.16)
	col.shape = shape
	col.position.y = 0.65
	_block.add_child(col)
	var k := OrcKit.new(_block, "Trestles")
	for x: float in [-4.1, 4.1]:
		for z: float in [-0.35, 0.35]:
			k.log_(Vector3(x, 0.0, z), Vector3(x, 1.05, z * 0.2), 0.05, "dark")
		k.box(Vector3(x, 1.0, 0), Vector3(0.12, 0.1, 0.5), "dark")
	k.box(Vector3(way * 5.7, 0.2, way * 0.5), Vector3(0.45, 0.35, 0.35), "wood")  # the money box
	k.done()
	for side: float in [-4.6, 4.6]:
		lantern(spot(0.0, side), Color(1.0, 0.35, 0.12))
	_bar = Node3D.new()
	_bar.position = Vector3(-4.1, 1.08, 0)
	_block.add_child(_bar)
	var b := OrcKit.new(_bar, "Plank")
	b.box(Vector3(4.1, 0, 0), Vector3(8.3, 0.28, 0.07), "wood")
	if visit > 0:  # mended
		b.box(Vector3(6.2, 0, 0), Vector3(0.9, 0.16, 0.13), "dark", Vector3(0, 0, 0.5))
		b.box(Vector3(6.2, 0, 0), Vector3(0.9, 0.16, 0.14), "dark", Vector3(0, 0, -0.5))
	b.box(Vector3(4.1, -0.12, 0), Vector3(1.5, 0.52, 0.1), "sack")
	b.done()
	for z: float in [-1.0, 1.0]:
		var sign_ := Label3D.new()
		sign_.text = "TOLL  %d" % price()
		sign_.font_size = 110
		sign_.pixel_size = 0.0028
		sign_.modulate = Color(0.6, 0.05, 0.04)
		sign_.outline_size = 0
		sign_.position = Vector3(4.1, -0.12, z * 0.06)
		sign_.rotation.y = 0.0 if z > 0.0 else PI
		_bar.add_child(sign_)


func _goblin(called: String, side: float) -> NPC:
	var n := People.goblin()
	n.name = called
	n.npc_id = "toll_" + called.to_lower()
	n.display_name = called
	n.team = "town"
	n.aggressive = false
	n.resolve = NPC.Resolve.DEFENSIVE
	n.dialogue = load("res://data/dialogue/road.dialogue")
	put_person(n, -0.8, side, -30.0, 0.0)
	return n


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var you := you_at()
	if not _greeted and you.x < 0.0 and distance() < 30.0:
		_greeted = true
		say(grub, "STOP! Toll!")
	if ended != "":
		return
	if not talking():
		match str(GameState.get_flag("toll_answer", "")):
			"paid":
				PlayerStats.money -= mini(price(), PlayerStats.money)
				_open("paid")
				return
			"poor":
				PlayerStats.earn(1)
				tell("+1 silver")
				_open("poor")
				return
			"no":
				if not _fighting:
					_fight()
	if _fighting:
		if _out(grub) and _out(nib):
			PlayerStats.earn(BOX)
			tell("+%d silver" % BOX)
			_open("beat")
			return
	elif _hurt(grub) or _hurt(nib):
		_fight()
	if player.car:
		_drive_through(player.car)
	elif not _cheated and not _fighting and _greeted and you.x > 1.5 and you.x < 20.0:
		_cheated = true  # round the side, on foot
		say(nib, "Hey! No! The road has sides?!")


static func _out(n: NPC) -> bool:
	return not is_instance_valid(n) or n.is_down()


static func _hurt(n: NPC) -> bool:
	return is_instance_valid(n) and n.health < n.max_health


func _fight() -> void:
	_fighting = true
	say(grub, "NIB! They said NO! Is that allowed?!")
	for n: NPC in [grub, nib]:
		if is_instance_valid(n):
			n.remove_from_group("car_talk")
			n.team = "templars"
			n.aggressive = true
			n.add_to_group("fighters")


func _open(how: String) -> void:
	ended = how
	over = true
	_stop_blocking()
	create_tween().tween_property(_bar, "rotation:z", deg_to_rad(82.0), 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for n: NPC in [grub, nib]:
		if is_instance_valid(n):
			n.dialogue_cue = "toll_after"


func _stop_blocking() -> void:
	_block.remove_from_group("road_block")
	_block.collision_layer = 0
	_block.collision_mask = 0


## Fast enough, it doesn't stop you.
func _drive_through(car: Car) -> void:
	var l := _block.to_local(car.global_position)
	var v := _block.global_basis.inverse() * car.linear_velocity
	if absf(l.x) > 5.2 or absf(v.z) < BREAK_SPEED or signf(v.z) == signf(l.z) or absf(l.z) > 3.0 + absf(v.z) * 0.06:
		return
	ended = "broke"
	over = true
	_stop_blocking()
	_bar.visible = false
	Sfx.play("plank", _block.global_position + Vector3.UP)
	car.take_damage(3.0)
	for side: float in [-1.0, 1.0]:
		var half := RigidBody3D.new()
		half.mass = 8.0
		half.collision_layer = 0  # nobody trips over it
		var c := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(3.9, 0.28, 0.07)
		c.shape = sh
		half.add_child(c)
		half.add_collision_exception_with(car)
		add_child(half)
		half.global_transform = Transform3D(_block.global_basis, _block.to_global(Vector3(side * 2.1, 1.1, 0)))
		var k := OrcKit.new(half, "Half")
		k.box(Vector3.ZERO, sh.size, "wood")
		k.done()
		half.linear_velocity = car.linear_velocity * 0.8 + Vector3.UP * 4.0 + _block.global_basis.x * side * 3.0
		half.angular_velocity = Vector3(randf_range(-4.0, 4.0), side * 5.0, randf_range(-4.0, 4.0))
	for n: NPC in [grub, nib]:
		if is_instance_valid(n):
			n.dialogue_cue = "toll_broken"
	if not _fighting:
		say(nib, "My plank! That was my BED!")


func hear_horn(car: Car) -> void:
	if ended != "" or _noisy or _fighting or car.global_position.distance_to(RoadPath.centre(s)) > 45.0:
		return
	_noisy = true
	GameState.set_flag("toll_price", price())
	for c in _bar.get_children():
		if c is Label3D:
			(c as Label3D).text = "TOLL  %d" % price()
	say(grub, "Loud! One silver extra. That's the noise toll.")


func remember() -> void:
	GameState.set_flag("toll_last", ended if ended != "" else "gone")
