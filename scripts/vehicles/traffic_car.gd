class_name TrafficCar
extends AnimatableBody3D
## A car that's going somewhere (Phase 30): follows a curve on the right-hand side, and stops for
## you, for people and for other cars. Not a real Car until you
## steal it (E): then the driver is thrown out and you drive off. Made by Traffic.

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
var blocked := false
var blocked_time := 0.0
var speed := 0.0
var _look := 0.0
var _side := 0.0  # where it really is across the road (eases over when it turns round)
var _push_on := 0.0
var _lamps: Node3D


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
		blocked = _something_ahead()
		_lamps.visible = int(Clock.stage) in Car.DARK_STAGES
	blocked_time = blocked_time + delta if blocked else 0.0
	speed = move_toward(speed, 0.0 if blocked else top_speed, delta * (BRAKING if blocked else 4.0))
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


func can_interact(player: Node) -> bool:
	return player.get("car") == null and not is_queued_for_deletion()


## Out goes the driver, in you go.
func interact(player: Node) -> void:
	if not can_interact(player):
		return
	var world := get_parent()
	var driver := People.townsperson(randi() % 100)
	driver.add_to_group("thrown_out")
	world.add_child(driver)
	var p := player as Node3D
	var side := signf(to_local(p.global_position).x)
	driver.place_at(global_transform * Vector3(-2.2 * (side if side != 0.0 else 1.0), 0.3, -0.3), global_rotation.y)
	var car := make_taken(world, _next_name(get_tree()), paint)
	car.place(global_position + Vector3.UP * 0.15, global_rotation.y)
	queue_free()
	(get_child(0) as CollisionShape3D).disabled = true
	player.call("enter_car", car)
	driver._react_to_hit(Hit.make(0.0, Vector3.ZERO, p, "carjack"))
	var taken := world.get_tree().get_nodes_in_group("taken_cars").filter(func(c: Car) -> bool: return c != car)
	while taken.size() >= KEEP_TAKEN:
		(taken.pop_front() as Node).queue_free()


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
