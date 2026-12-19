class_name TrafficCar
extends AnimatableBody3D
## A car that's going somewhere (Phase 30): follows a curve on the right-hand side, and stops for
## you, for people and for other cars. Steal it with E (GDD §7): most drivers are thrown out and it's
## yours, but a Defensive or Aggressive one gets out and fights you for it, and drops the key when beaten.
## Only then does it turn into a real Car. Made by Traffic.

const PAINTS := [Color(0.46, 0.54, 0.48), Color(0.55, 0.16, 0.12), Color(0.2, 0.28, 0.5), Color(0.75, 0.73, 0.66), Color(0.16, 0.16, 0.18), Color(0.6, 0.5, 0.2)]
const LOOK_EVERY := 0.15
const BRAKING := 14.0  # m/s²
## The room it leaves in front when it stops.
const ROOM := 2.5
## Stuck behind another traffic car this long (two waiting for each other): drive on.
const PATIENCE := 5.0

var curve: Curve3D
var loops := false
## Distance along the curve, and which way (1 or -1).
var at: float = 0.0
var way: int = 1
var top_speed := 13.0
var lane := 2.0
## The stretch it keeps to on a road that isn't a loop.
var from := 0.0
var to := 0.0
## For the player's look-and-press-E prompt.
var prompt := "Steal"
var reach := 4.0
var paint: Color
## What the driver is like: it decides whether they fight for their car.
var mood: NPC.Resolve = People.random_resolve()
## Out of the car, fighting you for it (or beaten).
var driver: NPC
var key: Pickup
## The driver got out to fight, and it isn't settled yet.
var fought_over := false
## Someone's breaking in, or it's being fought over: it stands still.
var held := false
var blocked := false
var blocked_time := 0.0
var speed := 0.0
var _look := 0.0
var _side := 0.0  # where it really is across the road (eases over when it turns round)
var _push_on := 0.0
var _lamps: Node3D
var _thief: Node3D
var _breaking_in := 0.0
var _going_back := 0.0
## Who's driving: the same person gets out every time.
var _who := randi() % 100
var _who_looks := {}


func _ready() -> void:
	add_to_group("traffic")
	sync_to_physics = false
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.2, Car.LENGTH)
	col.shape = shape
	col.position.y = 0.8
	add_child(col)
	paint = PAINTS.pick_random()
	if ResourceLoader.exists(Car.BODY_SCENE):
		var body: Node3D = (load(Car.BODY_SCENE) as PackedScene).instantiate()
		add_child(body)
		Car._fit_model(body)
		Car._tint_model(body, paint)
	_lamps = Node3D.new()
	add_child(_lamps)
	for z: float in [1.0, -1.0]:
		for x: float in [-0.6, 0.6]:
			var lamp := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.28, 0.14, 0.05)
			lamp.mesh = box
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(1, 0.95, 0.7) if z > 0.0 else Color(0.9, 0.08, 0.05)
			lamp.material_override = mat
			lamp.position = Vector3(x, 0.78, z * (Car.LENGTH * 0.5 + 0.02))
			_lamps.add_child(lamp)
	_side = float(way)
	speed = top_speed
	_put(1.0)


func _physics_process(delta: float) -> void:
	_look -= delta
	_push_on = maxf(0.0, _push_on - delta)
	if _look <= 0.0:
		_look = LOOK_EVERY
		blocked = not held and _something_ahead()
		if fought_over:
			_watch_driver()
		_lamps.visible = int(Clock.stage) in Car.DARK_STAGES
	blocked_time = blocked_time + delta if blocked else 0.0
	if _breaking_in > 0.0:
		_break_in(delta)
	speed = move_toward(speed, 0.0 if blocked or held else top_speed, delta * (30.0 if held else (BRAKING if blocked else 4.0)))
	at += speed * way * delta
	if loops:
		at = fposmod(at, curve.get_baked_length())
	elif at > to or at < from:
		at = clampf(at, from, to)
		way = -way  # the end of its stretch: round it goes
	_side = move_toward(_side, float(way), delta * maxf(speed, 1.0) * 0.12)
	_put(clampf(delta * 6.0, 0.0, 1.0))


func _sample(s: float) -> Vector3:
	var l := curve.get_baked_length()
	return curve.sample_baked(fposmod(s, l) if loops else clampf(s, 0.0, l), true)


## Puts it on its lane, on the ground, turned the way it's going.
func _put(turn: float) -> void:
	var ahead := _sample(at + 4.0) - _sample(at - 4.0)
	ahead.y = 0.0
	ahead = ahead.normalized()
	var p := _sample(at) + Vector3(-ahead.z, 0, ahead.x) * lane * _side
	if loops:  # the City's streets have kerbs and bridges: feel for the ground
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 4.0, 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit and hit.collider is StaticBody3D:
			p.y = lerpf(global_position.y, hit.position.y, 1.0 if turn >= 1.0 else 0.3)
		elif turn < 1.0:
			p.y = global_position.y
	var dir := ahead * float(way)
	var yaw := atan2(dir.x, dir.z)
	var slope := (_sample(at + 2.0).y - _sample(at - 2.0).y) / 4.0 * way
	var b := Basis(Vector3.UP, lerp_angle(global_rotation.y, yaw, turn)) * Basis(Vector3.RIGHT, -atan(slope))
	global_transform = Transform3D(b, p)


## Anyone or any car in the way?
func _something_ahead() -> bool:
	var look := ROOM + speed * 0.2 + speed * speed / (2.0 * BRAKING)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.3, 1.4, look)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = global_transform * Transform3D(Basis(), Vector3(0, 1.0, Car.LENGTH * 0.5 + look * 0.5))
	q.exclude = [get_rid()]
	for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 24):
		if r.collider is TrafficCar:
			if _push_on > 0.0:
				continue
			if blocked_time > PATIENCE:
				_push_on = 3.0
				continue
			return true
		if (r.collider as Node).is_in_group("road_block"):
			return true
		if r.collider is CharacterBody3D or r.collider is RigidBody3D:
			return true
	return false


# --- Stealing it --------------------------------------------------------------------------------

## How many cars taken off the road stay in the world (the oldest goes).
const KEEP_TAKEN := 2


## A driver who fights for it gets out this long after you start.
const GETS_OUT := 0.8
## Get this far from your fight over it and they drive off.
const GIVE_UP := 40.0
## Step back this far while breaking in and it drives on.
const STEP_BACK := 6.5


func can_interact(player: Node) -> bool:
	prompt = "Locked" if fought_over else "Steal"
	return player.get("car") == null and _breaking_in <= 0.0 and not is_queued_for_deletion()


func interact(player: Node) -> void:
	if not can_interact(player):
		return
	if fought_over:
		player.get_node("HUD").notify("Locked")
		return
	_thief = player as Node3D
	_breaking_in = Car.STEAL_TIME
	held = true
	player.get_node("HUD").notify("Breaking in")


func fights_for_it() -> bool:
	return mood == NPC.Resolve.DEFENSIVE or mood == NPC.Resolve.AGGRESSIVE


func _break_in(delta: float) -> void:
	if not is_instance_valid(_thief) or _thief.get("is_dead") or _thief.get("car") != null or _thief.global_position.distance_to(global_position) > STEP_BACK:
		_breaking_in = 0.0
		held = false
		return
	_breaking_in -= delta
	if fights_for_it() and _breaking_in <= Car.STEAL_TIME - GETS_OUT:
		_breaking_in = 0.0
		driver = _driver_out(_door(true))
		fought_over = true
		_going_back = 0.0
		driver.defeated.connect(_on_driver_beaten)
		driver.defend_car(_thief)
	elif _breaking_in <= 0.0:
		# Out goes the driver, in you go.
		var out := _driver_out(_door(false))
		var thief := _thief
		thief.call("enter_car", _becomes_yours())
		out._react_to_hit(Hit.make(0.0, Vector3.ZERO, thief, "carjack"))


func _driver_out(at: Vector3) -> NPC:
	var who := People.townsperson(_who)
	if _who_looks.is_empty():
		_who_looks = who.look
	who.look = _who_looks
	who.resolve = mood
	if mood == NPC.Resolve.AGGRESSIVE and who.trigger == "":
		who.trigger = People.AGGRO_TRIGGERS.pick_random()
	who.add_to_group("thrown_out")
	get_parent().add_child(who)
	who.place_at(at, global_rotation.y)
	return who


## Where the driver gets out: on your side to fight you (a bit along from you), or on the other side.
func _door(your_side: bool) -> Vector3:
	var you := to_local(_thief.global_position)
	var side := 1.0 if you.x >= 0.0 else -1.0
	var along := -1.3 if you.z > 0.0 else 1.3
	var spots := [Vector3(2.0 * side, 0.3, along), Vector3(2.0 * side, 0.3, -along), Vector3(-2.2 * side, 0.3, -0.3)]
	if not your_side:
		spots = [Vector3(-2.2 * side, 0.3, -0.3)]
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.6
	for s: Vector3 in spots:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform = Transform3D(Basis(), global_transform * s + Vector3.UP * 1.0)
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return global_transform * s
	return global_transform * spots[-1]


## The fight's off (you ran, or you're dead): back in the car and away.
func _watch_driver() -> void:
	if not is_instance_valid(driver):
		if not is_instance_valid(key):  # back in the car
			fought_over = false
			held = false
		return
	if driver._beaten or driver.is_down():
		return
	var gone: bool = not is_instance_valid(_thief) or _thief.get("is_dead") or _thief.global_position.distance_to(global_position) > GIVE_UP
	if _going_back > 0.0:
		_going_back -= LOOK_EVERY
		if _going_back <= 0.0:
			driver.queue_free()
	elif gone or not driver._provoked:
		driver.calm_down()
		driver.leave(driver._home)
		_going_back = 15.0


## Beaten: the key falls next to them.
func _on_driver_beaten(who: NPC) -> void:
	await get_tree().create_timer(0.7, false).timeout
	if not is_instance_valid(who) or key != null:
		return
	var at := Mannequin.ragdoll_position(who._ragdoll) if is_instance_valid(who._ragdoll) else who.global_position
	var to_you := (_thief.global_position - at) * Vector3(1, 0, 1) if is_instance_valid(_thief) else Vector3.RIGHT
	at += to_you.normalized() * minf(0.9, to_you.length() * 0.5)
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 4.0, 1, [get_rid()])
	var ground := get_world_3d().direct_space_state.intersect_ray(q)
	key = Pickup.make("", Color(0.9, 0.8, 0.3), Vector3(0.12, 0.05, 0.2))
	_shape_key(key)
	get_parent().add_child(key)
	key.global_position = ground.position if ground else at
	key.prompt = "Take Car Key"
	key.picked.connect(func(_k: Pickup) -> void:
		if is_instance_valid(_thief) and _thief.has_node("HUD"):
			_thief.get_node("HUD").notify("Car Key")
		_becomes_yours())


## A ring, a shaft and two teeth instead of the plain block.
func _shape_key(k: Pickup) -> void:
	var block := k.get_child(1) as MeshInstance3D
	var gold := block.material_override
	var ring := TorusMesh.new()
	ring.inner_radius = 0.04
	ring.outer_radius = 0.075
	ring.rings = 8
	ring.ring_segments = 5
	block.mesh = ring
	block.position = Vector3(0, 0.03, -0.1)
	for part: Array in [[Vector3(0.03, 0.03, 0.2), Vector3(0, 0.03, 0.07)], [Vector3(0.06, 0.03, 0.025), Vector3(0.04, 0.03, 0.155)], [Vector3(0.045, 0.03, 0.025), Vector3(0.035, 0.03, 0.105)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[0]
		m.mesh = b
		m.material_override = gold
		m.position = part[1]
		k.add_child(m)


## Swaps it for a real car, yours.
func _becomes_yours() -> Car:
	var world := get_parent()
	var car := make_taken(world, _next_name(get_tree()), paint)
	car.place(global_position + Vector3.UP * 0.15, global_rotation.y)
	driver = null
	key = null
	queue_free()
	(get_child(0) as CollisionShape3D).disabled = true
	var taken := world.get_tree().get_nodes_in_group("taken_cars").filter(func(c: Car) -> bool: return c != car)
	while taken.size() >= KEEP_TAKEN:
		(taken.pop_front() as Node).queue_free()
	return car


## Left behind with the fight going on, or the key on the road: they go with it.
func _exit_tree() -> void:
	if is_instance_valid(key):
		key.queue_free()
	if is_instance_valid(driver) and not driver._beaten:
		driver.queue_free()


static func _next_name(tree: SceneTree) -> String:
	var n := 0
	for c: Node in tree.get_nodes_in_group("taken_cars"):
		n = maxi(n, int(String(c.name).trim_prefix("TakenCar")))
	return "TakenCar%d" % (n + 1)


## A car taken off the road: a real one, yours. Saves bring them back with this too.
static func make_taken(world: Node, car_name: String, color: Color) -> Car:
	var car := Car.new()
	car.name = car_name
	car.paint = color
	car.stolen = true
	car.add_to_group("taken_cars")
	world.add_child(car)
	return car
