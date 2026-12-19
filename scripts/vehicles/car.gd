class_name Car
extends VehicleBody3D
## A car you can drive (Saints Row-style arcade handling, inside view only), refuel, crash and steal.
## Same keys as walking: forward accelerates, back brakes then reverses, left/right steer,
## jump is the handbrake. E gets in and out (and orders at a drive-through window).
## The front of the car is local +Z (Godot's vehicle forward).
## Numbers marked are first guesses to tune in playtesting.

signal broke_down

## The real model, when it exists (Meshy). Without it the car is built from boxes.
const BODY_SCENE := "res://assets/cars/boxy/boxy.glb"
const LENGTH := 4.4
const TANK_SECONDS := 600.0  # a full tank lasts about 10 minutes of full throttle
const MAX_SPEED := 24.0  # m/s, about 86 km/h: the starter car is a heavy old box
const REVERSE_SPEED := 7.0
const ENGINE_FORCE := 3200.0  # per driven wheel (2 rear wheels)
const BRAKE_FORCE := 30.0
## Braking also slows the car by this much (m/s²) on top of the wheel brakes: a firm stop.
const BRAKE_DECEL := 9.0
const FULL_TANK_PRICE := 30  # silver
const FULL_REPAIR_PRICE := 40  # silver
const CRASH_THRESHOLD := 5.0  # m/s lost in one frame before it counts as a crash
const CRASH_DAMAGE := 4.0  # damage per m/s over the threshold
const STEAL_TIME := 2.0
const DARK_STAGES := [0, 4, 5, 6]  # headlights on: Sunrise, Evening, Night, Midnight

@export var display_name: String = "Car"
const STOCK_PAINT := Color(0.46, 0.54, 0.48)  # the model texture's own colour
const MODEL_YAW := PI * 0.5  # turns the imported model so its front faces +Z
const MODEL_LIFT := 0.0  # raises the imported model so its tyres sit on the ground
@export var paint: Color = Color(0.46, 0.54, 0.48)
## Story flag that makes this your car (the starter car: "has_car_keys"). Empty: anyone's, so you steal it.
@export var keys_flag: String = ""
## A Knight car (Phase 24): a lance and a front bumper shield, and only Knights can drive it.
@export var knight: bool = false
## How fast the lance has to be going to knock someone (or a jousting dummy) over, m/s.
const LANCE_SPEED := 5.0
signal lance_hit(target: Node)
var _lance_tip: Area3D

## Workshop upgrades (Phase 30): what -> level, 0 to 3.
const UPGRADES := {"engine": "Engine", "brakes": "Brakes", "tank": "Tank", "armour": "Armour"}
const UPGRADE_MAX := 3
## The City Workshop goes two engine levels further.
const CITY_ENGINE_MAX := 5
const UPGRADE_PRICE := 60  # silver, times the level you're buying
const PAINT_PRICE := 20
var upgrades: Dictionary = {}

var fuel: float = 1.0
var health: float = 100.0
var driver: Node3D = null
var stolen: bool = false
## For the player's look-and-press-E prompt.
var prompt: String = "Drive"
var reach: float = 3.0
## Where the driver's eyes are (the player hangs off this while driving).
var seat: Node3D

## On grass or dirt: the wheel shakes and it sounds rough.
var off_road := false
var _ground_look := 0.0
var _honked := -10.0
var _sound: CarSound
## The name on the radio (Radio sets it).
var station: Label3D

var _steer: float = 0.0
var _prev_velocity: Vector3 = Vector3.ZERO
var _ignore_crash: float = 0.0
var _hit_cooldown: Dictionary = {}
var _upside_down: float = 0.0
var _rear_wheels: Array[VehicleWheel3D] = []
var _wheel_pivot: Node3D
var _speed_needle: Node3D
var _fuel_needle: Node3D
var _warning: StandardMaterial3D
var _lights: Array[SpotLight3D] = []
var _smoke: CPUParticles3D
var _out_of_fuel_said: bool = false
var _breaking_in: bool = false
var _paint_mat: StandardMaterial3D
var _dials: Array[StandardMaterial3D] = []
var _inside: Node3D


func _ready() -> void:
	add_to_group("cars")
	mass = 1500.0  # heavy
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.35, 0)
	angular_damp = 1.5
	contact_monitor = true
	max_contacts_reported = 8
	body_entered.connect(_on_body_entered)
	_build_collision()
	_build_wheels()
	_build_body()
	_build_inside()
	_build_lights_and_smoke()
	if knight:
		_build_knight_gear()
	brake = 8.0  # parked


# --- Building -----------------------------------------------------------------------------------

func _build_collision() -> void:
	for part: Array in [[Vector3(1.76, 0.62, LENGTH), Vector3(0, 0.66, 0)], [Vector3(1.56, 0.5, 2.0), Vector3(0, 1.2, -0.3)]]:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = part[0]
		col.shape = shape
		col.position = part[1]
		add_child(col)


func _build_wheels() -> void:
	var tyre := CylinderMesh.new()
	tyre.top_radius = 0.33
	tyre.bottom_radius = 0.33
	tyre.height = 0.24
	tyre.radial_segments = 10
	var tyre_mat := _mat(Color(0.08, 0.08, 0.09))
	var hub := CylinderMesh.new()
	hub.top_radius = 0.2
	hub.bottom_radius = 0.2
	hub.height = 0.26
	hub.radial_segments = 8
	var hub_mat := _mat(Color(0.7, 0.7, 0.72))
	for spot: Vector3 in [Vector3(0.78, 0.5, 1.35), Vector3(-0.78, 0.5, 1.35), Vector3(0.78, 0.5, -1.35), Vector3(-0.78, 0.5, -1.35)]:
		var w := VehicleWheel3D.new()
		w.position = spot
		w.wheel_radius = 0.33
		w.wheel_rest_length = 0.17
		w.suspension_travel = 0.2
		w.suspension_stiffness = 45.0
		w.suspension_max_force = 12000.0
		w.damping_compression = 1.2
		w.damping_relaxation = 1.6
		w.wheel_friction_slip = 2.6
		w.wheel_roll_influence = 0.15  # arcade: hard to roll over
		var front := spot.z > 0.0
		w.use_as_steering = front
		w.use_as_traction = not front  # an old rear-wheel-drive box
		if not front:
			_rear_wheels.append(w)
		add_child(w)
		for part: Array in [[tyre, tyre_mat], [hub, hub_mat]]:
			var m := MeshInstance3D.new()
			m.mesh = part[0]
			m.material_override = part[1]
			m.rotation.z = PI * 0.5
			w.add_child(m)


## The outside. A box car until the Meshy model exists.
func _build_body() -> void:
	_paint_mat = _mat(paint)
	if ResourceLoader.exists(BODY_SCENE):
		var scene: Node3D = (load(BODY_SCENE) as PackedScene).instantiate()
		scene.name = "Model"
		add_child(scene)
		_fit_model(scene)
		_tint_model(scene, paint)
		# The model has its own wheels; hide the stand-in ones.
		for w: VehicleWheel3D in find_children("*", "VehicleWheel3D", false, false):
			for m: Node in w.get_children():
				(m as Node3D).visible = false
		return
	var trim := _mat(Color(0.75, 0.75, 0.75))
	var dark := _mat(Color(0.12, 0.12, 0.13))
	var glass := _mat(Color(0.55, 0.65, 0.7, 0.35))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for part: Array in [
		# The lower body is hollow where the cabin is: hood and boot blocks, door sides and a floor.
		[Vector3(1.76, 0.42, 1.6), Vector3(0, 0.68, 1.4), _paint_mat],  # front (bonnet, a little lower so you see the road)
		[Vector3(1.76, 0.5, 0.9), Vector3(0, 0.72, -1.75), _paint_mat],  # back (boot)
		[Vector3(0.1, 0.5, 1.9), Vector3(0.83, 0.72, -0.35), _paint_mat],  # doors
		[Vector3(0.1, 0.5, 1.9), Vector3(-0.83, 0.72, -0.35), _paint_mat],
		[Vector3(1.66, 0.1, 1.9), Vector3(0, 0.42, -0.35), _paint_mat],  # floor
		[Vector3(1.8, 0.12, 0.14), Vector3(0, 0.5, LENGTH * 0.5 + 0.04), trim],  # front bumper
		[Vector3(1.8, 0.12, 0.14), Vector3(0, 0.5, -LENGTH * 0.5 - 0.04), trim],  # rear bumper
		[Vector3(1.0, 0.22, 0.04), Vector3(0, 0.75, LENGTH * 0.5 + 0.01), dark],  # grille
		[Vector3(1.6, 0.06, 2.0), Vector3(0, 1.42, -0.3), _paint_mat],  # roof
		[Vector3(1.66, 0.04, 0.9), Vector3(0, 0.9, 1.6), _paint_mat],  # bonnet top
	]:
		_part(part[0], part[1], part[2])
	for x: float in [0.62, -0.62]:  # headlights and tail lights
		_part(Vector3(0.3, 0.18, 0.04), Vector3(x, 0.78, LENGTH * 0.5 + 0.01), _mat(Color(1, 1, 0.85)))
		_part(Vector3(0.36, 0.14, 0.04), Vector3(x, 0.8, -LENGTH * 0.5 - 0.01), _mat(Color(0.75, 0.08, 0.08)))
	# Windows (see-through) all round the cabin.
	_part(Vector3(1.5, 0.48, 0.03), Vector3(0, 1.2, 0.72), glass).rotation.x = deg_to_rad(-30)
	_part(Vector3(1.5, 0.44, 0.03), Vector3(0, 1.2, -1.32), glass).rotation.x = deg_to_rad(25)
	for x: float in [0.79, -0.79]:
		_part(Vector3(0.03, 0.42, 2.0), Vector3(x, 1.18, -0.3), glass)


## Scales and centres an imported model to the car's size, its length along Z, front to +Z.
## MODEL_YAW turns the model first (Meshy made this one lengthways along X).
static func _fit_model(scene: Node3D) -> void:
	scene.rotation.y = MODEL_YAW
	var box := AABB()
	var first := true
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var t := m.transform
		var p := m.get_parent()
		while p != scene and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var b: AABB = (Transform3D(Basis(Vector3.UP, MODEL_YAW), Vector3.ZERO) * t) * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var s := LENGTH / maxf(box.size.z, 0.01)
	scene.scale = Vector3.ONE * s
	var c := box.get_center() * s
	scene.position = Vector3(-c.x, -box.position.y * s + MODEL_LIFT, -c.z)


## Readies the model's materials. Outside faces only, so from the driver's seat you see
## out through its windows (the cabin is built in Godot). Other cars are the same model in
## another colour: the texture is multiplied by paint / STOCK_PAINT, so the starter car keeps
## the texture's own grey-green.
static func _tint_model(scene: Node3D, paint_color: Color) -> void:
	var tint := Color(paint_color.r / STOCK_PAINT.r, paint_color.g / STOCK_PAINT.g, paint_color.b / STOCK_PAINT.b)
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null:
				continue
			mat = mat.duplicate()
			mat.cull_mode = BaseMaterial3D.CULL_BACK
			mat.albedo_color = mat.albedo_color * tint
			m.set_surface_override_material(i, mat)


## The cabin from the driver's seat: dashboard, steering wheel, gauges, pillars, roof, seats.
## The outside shell is one-sided, so the inside needs its own walls.
func _build_inside() -> void:
	var first_new := get_child_count()
	seat = Node3D.new()
	seat.name = "Seat"
	seat.position = Vector3(0.38, 1.17, -0.28)  # left-hand drive: the driver sits on the car's left (+X)
	add_child(seat)
	var inside := _mat(Color(0.2, 0.18, 0.17))
	var trim := _mat(Color(0.32, 0.3, 0.28))
	for part: Array in [
		[Vector3(1.62, 0.3, 0.45), Vector3(0, 0.85, 0.555), inside],  # dashboard
		[Vector3(1.5, 0.04, 1.9), Vector3(0, 0.49, -0.35), _mat(Color(0.14, 0.13, 0.13))],  # carpet
		[Vector3(1.6, 0.04, 2.0), Vector3(0, 1.38, -0.3), trim],  # headliner
		[Vector3(0.05, 0.5, 1.9), Vector3(0.76, 0.74, -0.35), trim],  # door panels
		[Vector3(0.05, 0.5, 1.9), Vector3(-0.76, 0.74, -0.35), trim],
		[Vector3(0.55, 0.16, 0.55), Vector3(0.38, 0.62, -0.32), inside],  # seats
		[Vector3(0.55, 0.16, 0.55), Vector3(-0.38, 0.62, -0.32), inside],
		[Vector3(0.55, 0.65, 0.12), Vector3(0.38, 0.98, -0.64), inside],
		[Vector3(0.55, 0.65, 0.12), Vector3(-0.38, 0.98, -0.64), inside],
		[Vector3(1.5, 0.25, 0.5), Vector3(0, 0.62, -1.05), inside],  # back seat
		[Vector3(1.5, 0.55, 0.12), Vector3(0, 0.95, -1.28), inside],
	]:
		_part(part[0], part[1], part[2], true)
	for x: float in [0.78, -0.78]:  # pillars
		_part(Vector3(0.07, 0.5, 0.07), Vector3(x, 1.18, 0.68), trim, true).rotation.x = deg_to_rad(-30)
		_part(Vector3(0.08, 0.45, 0.1), Vector3(x, 1.18, -0.4), trim, true)
		_part(Vector3(0.08, 0.45, 0.12), Vector3(x, 1.18, -1.28), trim, true).rotation.x = deg_to_rad(25)
	# Steering wheel, tilted toward the driver; it turns with the steering.
	var column := Node3D.new()
	column.position = Vector3(0.38, 0.86, 0.17)
	column.rotation.x = deg_to_rad(-65)
	add_child(column)
	_wheel_pivot = Node3D.new()
	column.add_child(_wheel_pivot)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.15
	torus.outer_radius = 0.18
	torus.rings = 16
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = _mat(Color(0.1, 0.1, 0.1))
	_wheel_pivot.add_child(ring)
	var spoke := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.3, 0.02, 0.04)
	spoke.mesh = sb
	spoke.material_override = ring.material_override
	_wheel_pivot.add_child(spoke)
	# Gauges on the dash face: speed (behind the wheel) and fuel (to the right of it).
	_speed_needle = _gauge(Vector3(0.38, 0.9, 0.325), "")
	_fuel_needle = _gauge(Vector3(0.12, 0.9, 0.325), "Fuel")
	# E and F at the needle's two ends (the driver faces +Z, so their left is +X), and a red bit by E.
	for end: Array in [["E", 1.0, Color(0.75, 0.1, 0.05)], ["F", -1.0, Color(0.1, 0.1, 0.1)]]:
		var l := Label3D.new()
		l.text = end[0]
		l.font_size = 26
		l.pixel_size = 0.001
		l.modulate = end[2]
		l.position = Vector3(0.12 + end[1] * 0.045 * sin(1.2), 0.9 + 0.045 * cos(1.2) - 0.012, 0.318)
		l.rotation.y = PI
		add_child(l)
	var red := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(0.012, 0.012, 0.002)
	red.mesh = rb
	red.material_override = _mat(Color(0.8, 0.1, 0.05))
	red.position = Vector3(0.12 + 0.05 * sin(1.2), 0.9 + 0.05 * cos(1.2), 0.319)
	add_child(red)
	var light := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.018
	sphere.height = 0.036
	light.mesh = sphere
	_warning = StandardMaterial3D.new()
	_warning.albedo_color = Color(0.3, 0.05, 0.05)
	_warning.emission = Color(1, 0.15, 0.1)
	station = Label3D.new()
	station.font_size = 24
	station.pixel_size = 0.0011
	station.modulate = Color(1.0, 0.72, 0.3)
	station.outline_size = 0
	station.position = Vector3(-0.1, 0.955, 0.318)
	station.rotation.y = PI
	station.text = ""
	add_child(station)
	light.material_override = _warning
	light.position = Vector3(0.6, 0.92, 0.325)
	add_child(light)
	# Everything above goes under one node, shown only with a driver: from outside, the model's
	# own windows and roof hide the cabin (and the boxes would poke through its roof).
	_inside = Node3D.new()
	_inside.name = "Inside"
	var built := get_children().slice(first_new)
	add_child(_inside)
	for n: Node in built:
		if n != seat:
			n.reparent(_inside, false)
	_inside.visible = not has_node("Model")


## A round dial facing the driver with a needle. Returns the needle (turn it on its z axis).
func _gauge(at: Vector3, text: String) -> Node3D:
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.06
	disc.bottom_radius = 0.06
	disc.height = 0.01
	disc.radial_segments = 16
	face.mesh = disc
	var face_mat := _mat(Color(0.9, 0.88, 0.8))
	face_mat.emission = Color(0.55, 0.75, 0.6)  # the dash glows at night
	_dials.append(face_mat)
	face.material_override = face_mat
	face.position = at
	face.rotation.x = PI * 0.5
	add_child(face)
	var needle := Node3D.new()
	needle.position = at + Vector3(0, 0, -0.008)
	add_child(needle)
	var nm := MeshInstance3D.new()
	var nb := BoxMesh.new()
	nb.size = Vector3(0.006, 0.05, 0.004)
	nm.mesh = nb
	nm.position.y = 0.022
	nm.material_override = _mat(Color(0.85, 0.1, 0.05))
	needle.add_child(nm)
	if text != "":
		var l := Label3D.new()
		l.text = text
		l.font_size = 18
		l.pixel_size = 0.001
		l.modulate = Color(0.1, 0.1, 0.1)
		l.position = at + Vector3(0, -0.03, -0.007)
		l.rotation.y = PI  # face the driver (-Z)
		add_child(l)
	return needle


func _build_lights_and_smoke() -> void:
	for x: float in [0.62, -0.62]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 0.8, LENGTH * 0.5 + 0.1)
		l.rotation.y = PI  # spotlights shine down their -Z; the car faces +Z
		l.rotation.x = deg_to_rad(-5)
		l.spot_range = 50.0
		l.spot_angle = 34.0
		l.spot_attenuation = 0.6
		l.light_energy = 7.0
		l.light_color = Color(1, 0.95, 0.8)
		l.visible = false
		add_child(l)
		_lights.append(l)
	_smoke = CPUParticles3D.new()
	_smoke.position = Vector3(0, 1.0, 1.7)
	_smoke.emitting = false
	_smoke.amount = 24
	_smoke.lifetime = 1.6
	_smoke.direction = Vector3.UP
	_smoke.spread = 25.0
	_smoke.initial_velocity_min = 0.8
	_smoke.initial_velocity_max = 1.6
	_smoke.gravity = Vector3(0, 0.6, 0)
	_smoke.scale_amount_min = 0.4
	_smoke.scale_amount_max = 0.9
	var puff := SphereMesh.new()
	puff.radius = 0.25
	puff.height = 0.5
	puff.radial_segments = 6
	puff.rings = 3
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.albedo_color = Color(0.5, 0.5, 0.5, 0.5)
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = smoke_mat
	_smoke.mesh = puff
	add_child(_smoke)


func _part(size: Vector3, at: Vector3, mat: Material, _is_inside: bool = false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = mat
	add_child(m)
	return m


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


# --- State ----------------------------------------------------------------------------------------

func is_broken() -> bool:
	return health <= 0.0


## The car you got from the Templars, once it's yours (or null).
static func yours(tree: SceneTree) -> Car:
	for c: Car in tree.get_nodes_in_group("cars"):
		if c.keys_flag == "has_car_keys" and GameState.get_flag("has_car_keys"):
			return c
	return null


## Your car: the starter car once you have the keys, or one you stole.
func is_yours() -> bool:
	if knight:
		return GameState.player_class == GameState.PlayerClass.KNIGHT and (keys_flag == "" or GameState.get_flag(keys_flag))
	return stolen or (keys_flag != "" and GameState.get_flag(keys_flag))


## Forward speed in m/s (negative when reversing).
func speed() -> float:
	return linear_velocity.dot(global_basis.z)


func take_damage(amount: float) -> void:
	if amount <= 0.0 or is_broken():
		return
	health = maxf(0.0, health - amount * (1.0 - 0.2 * upgrade("armour")))
	if is_broken():
		broke_down.emit()
		_tell("Broken down")


## Punches, swords and Fireballs dent it too (a little).
func take_hit(hit: Hit) -> void:
	take_damage(hit.damage * 0.25)


func refuel(amount: float) -> void:
	fuel = clampf(fuel + amount, 0.0, 1.0)
	if fuel > 0.0:
		_out_of_fuel_said = false


func repair() -> void:
	health = 100.0
	Walls.clean(self)


func upgrade(what: String) -> int:
	return int(upgrades.get(what, 0))


func top_speed() -> float:
	return MAX_SPEED * (1.0 + 0.12 * upgrade("engine")) * burger_boost()


## 1.5 while you drive on a Car Burger.
func burger_boost() -> float:
	return 1.0 + 0.5 * Buffs.boost() if driver is Player and Buffs.has("car_burger") else 1.0


## How far this can be upgraded at a workshop ("globbys" or "workshop", the City's).
static func upgrade_max(what: String, venue: String) -> int:
	return CITY_ENGINE_MAX if what == "engine" and venue == "workshop" else UPGRADE_MAX


## What the next level costs, or 0 at the top.
func upgrade_price(what: String, venue: String = "globbys") -> int:
	return 0 if upgrade(what) >= upgrade_max(what, venue) else UPGRADE_PRICE * (upgrade(what) + 1)


func repaint(color: Color) -> void:
	paint = color
	if _paint_mat:
		_paint_mat.albedo_color = color
	if has_node("Model"):
		_tint_model(get_node("Model"), color)


## What a full refill costs now, in silver.
func refuel_price() -> int:
	return ceili((1.0 - fuel) * FULL_TANK_PRICE - 0.01)


func repair_price() -> int:
	return ceili((100.0 - health) / 100.0 * FULL_REPAIR_PRICE - 0.01)


# --- Using it (the player's E) ------------------------------------------------------------------

func can_interact(_player: Node) -> bool:
	if driver != null or _breaking_in:
		return false
	if knight and GameState.player_class != GameState.PlayerClass.KNIGHT:
		prompt = "Knights only"
		return true
	if is_yours():
		prompt = "Drive"
	elif keys_flag != "":
		prompt = "Locked"
	else:
		prompt = "Steal"
	return true


func interact(player: Node) -> void:
	if not can_interact(player):
		return
	match prompt:
		"Knights only":
			_tell("Knights only", player)
		"Locked":
			_tell("Locked", player)
		"Steal":
			_breaking_in = true
			_tell("Breaking in", player)
			await get_tree().create_timer(STEAL_TIME, false).timeout
			_breaking_in = false
			var p := player as Node3D
			if p and not p.get("is_dead") and p.global_position.distance_to(global_position) < 5.0:
				stolen = true
				player.call("enter_car", self)
		"Drive":
			player.call("enter_car", self)


## E while driving: orders at a drive-through window if you've stopped at one. Returns true if it did.
func use_from_inside(player: Node) -> bool:
	var window := drive_through_here()
	if window == null:
		var who := someone_to_talk_to()
		if who:
			who.interact(player)
		return who != null
	var shop: ShopData = window.get_meta("shop")
	if not OpeningHours.is_open(shop.venue):
		_tell("Closed", player)
	else:
		player.get_node("ShopUI").open(shop, true)
	return true


## The drive-through window you're stopped at, or null.
func drive_through_here() -> Node3D:
	if absf(speed()) > 2.0:
		return null
	for w: Node3D in get_tree().get_nodes_in_group("drive_through"):
		if w.global_position.distance_to(seat.global_position) < 3.5:
			return w
	return null


## Five times a second: are we on a road? (Only the big road and the open land count; towns are paved.)
func _feel_ground(delta: float) -> void:
	_ground_look -= delta
	if _ground_look > 0.0:
		return
	_ground_look = 0.2
	if driver == null or RoadRegion.in_town(global_position) or City.distance_to(global_position) < 5.0:
		off_road = false
		return
	var here := RoadPath.local_of(global_position)
	off_road = absf(here.y) > RoadPath.ROAD_HALF + 0.4 and absf(here.y) < RoadPath.HALF_WIDTH


## H: the horn. Whoever minds (the road's events) hears it.
func honk() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _honked < 0.9:
		return
	_honked = now
	Sfx.play("horn", global_position + Vector3.UP)
	get_tree().call_group("hears_horn", "hear_horn", self)


## What the HUD shows under the crosshair while you drive.
func inside_prompt() -> String:
	if drive_through_here() != null:
		return "Order"
	var who := someone_to_talk_to()
	return who.prompt if who else ""


## Someone by the road you can talk to through the window, once you've stopped (the road's events).
func someone_to_talk_to() -> NPC:
	if absf(speed()) > 2.0:
		return null
	var best: NPC = null
	var near := 8.0
	for n: NPC in get_tree().get_nodes_in_group("car_talk"):
		var d := n.global_position.distance_to(seat.global_position)
		if d < near and n.can_interact(driver):
			near = d
			best = n
	return best


## Where the driver steps out: the driver's door, or the other side if that's blocked.
func exit_position() -> Vector3:
	var space := get_world_3d().direct_space_state
	for side: float in [1.0, -1.0]:
		var spot := global_transform * Vector3(1.5 * side, 0.2, -0.25)
		var q := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.8
		q.shape = cap
		q.transform = Transform3D(Basis(), spot + Vector3(0, 1.0, 0))
		q.exclude = [get_rid()]
		if space.intersect_shape(q, 1).is_empty():
			return spot
	return global_transform * Vector3(0, 2.0, 0)  # on the roof, as a last resort


## Moves the car somewhere, stopped (teleports, tests, later: towing). Doesn't count as a crash.
func place(at: Vector3, yaw: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_velocity = Vector3.ZERO
	_ignore_crash = 0.15
	_steer = 0.0


func set_driver(d: Node3D) -> void:
	driver = d
	if has_node("Model"):
		_inside.visible = d != null
	_hit_cooldown.clear()
	if d:
		if _sound == null:
			_sound = CarSound.new()
			_sound.car = self
			add_child(_sound)
		add_collision_exception_with(d)
		brake = 0.0
	else:
		engine_force = 0.0
		brake = 8.0



## The lance (along the car's left side, reaching well past the bumper) and the bumper shield. Both stay
## low and out of the middle, so the driver sees the road.
const LANCE_AT := Vector3(1.12, 0.82, LENGTH * 0.5 + 0.5)
func _build_knight_gear() -> void:
	var metal := _mat(Color(0.62, 0.63, 0.66))
	var shield := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(1.9, 0.5, 0.12)
	shield.mesh = sb
	shield.material_override = metal
	shield.position = Vector3(0, 0.45, LENGTH * 0.5 + 0.12)
	shield.name = "BumperShield"
	add_child(shield)
	var cross_mat := _mat(Color(0.7, 0.1, 0.1))
	for size: Vector3 in [Vector3(0.14, 0.4, 0.04), Vector3(0.5, 0.14, 0.04)]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		bar.mesh = bm
		bar.material_override = cross_mat
		bar.position = shield.position + Vector3(0, 0, 0.07)
		add_child(bar)
	var lance := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.03
	lm.bottom_radius = 0.09
	lm.height = 5.0
	lm.radial_segments = 8
	lance.mesh = lm
	lance.material_override = _mat(Color(0.85, 0.82, 0.75))
	lance.rotation.x = PI * 0.5  # lies along the car, point forward
	lance.position = LANCE_AT
	lance.name = "Lance"
	add_child(lance)
	for z: float in [-1.9, -0.9]:  # two iron straps hold it to the side
		var strap := MeshInstance3D.new()
		var st := BoxMesh.new()
		st.size = Vector3(0.3, 0.2, 0.08)
		strap.mesh = st
		strap.material_override = metal
		strap.position = LANCE_AT + Vector3(-0.08, 0, z)
		add_child(strap)
	# The tip: an Area that knocks people and jousting dummies over.
	_lance_tip = Area3D.new()
	_lance_tip.name = "LanceTip"
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.7
	col.shape = sphere
	_lance_tip.add_child(col)
	_lance_tip.position = LANCE_AT + Vector3(0, 0.2, 2.3)
	_lance_tip.collision_mask = 1 | 4
	add_child(_lance_tip)
	_lance_tip.body_entered.connect(_on_lance)
	_lance_tip.area_entered.connect(_on_lance)


func _on_lance(other: Node) -> void:
	if driver == null or absf(speed()) < LANCE_SPEED or other == driver:
		return
	if other.has_method("joust"):
		other.call("joust", global_basis.z)
		lance_hit.emit(other)
	elif other.has_method("take_hit") and other != self:
		var hit := Hit.make(absf(speed()) * 3.0, global_basis.z * 6.0 + Vector3.UP * 3.0, driver, "car")
		hit.knockdown = true
		other.call("take_hit", hit)
		lance_hit.emit(other)

# --- Driving ---------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_ignore_crash = maxf(0.0, _ignore_crash - delta)
	_check_crash()
	_self_right(delta)
	var v := speed()
	_feel_ground(delta)
	if driver == null:
		engine_force = 0.0
		steering = move_toward(steering, 0.0, delta)
		brake = 8.0
		_update_inside(v)
		return
	var menu := UIManager.is_menu_open()
	var throttle := 0.0 if menu else Input.get_action_strength("move_forward")
	var back := 0.0 if menu else Input.get_action_strength("move_back")
	var steer_in := 0.0 if menu else Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	var handbrake := not menu and Input.is_action_pressed("jump")
	var can_go := fuel > 0.0 and not is_broken()
	var force := 0.0
	var braking := 1.5  # rolling along
	var brake_in := 0.0
	if throttle > 0.0:
		if v < -0.5:
			braking = BRAKE_FORCE * throttle
			brake_in = throttle
		elif v < top_speed() and can_go:
			force = ENGINE_FORCE * (1.0 + 0.15 * upgrade("engine")) * burger_boost() * throttle
	if back > 0.0:
		if v > 0.5:
			braking = BRAKE_FORCE * back
			brake_in = back
		elif v > -REVERSE_SPEED and can_go:
			force = -ENGINE_FORCE * 0.6 * back
	engine_force = force
	brake = braking
	if brake_in > 0.0:
		var flat := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
		if flat.length() > 0.3:
			apply_central_force(-flat.normalized() * mass * BRAKE_DECEL * (1.0 + 0.25 * upgrade("brakes")) * brake_in)
	if force != 0.0:
		fuel = maxf(0.0, fuel - delta * maxf(throttle, 0.6 * back) / (TANK_SECONDS * (1.0 + 0.3 * upgrade("tank"))))
		if fuel <= 0.0 and not _out_of_fuel_said:
			_out_of_fuel_said = true
			_tell("Out of fuel")
	# Steering: sharp when slow, gentle when fast.
	var max_steer := lerpf(0.6, 0.18, clampf(absf(v) / MAX_SPEED, 0.0, 1.0))
	_steer = move_toward(_steer, steer_in * max_steer, delta * 2.5)
	steering = _steer
	for w in _rear_wheels:
		w.brake = 45.0 if handbrake else 0.0
		w.wheel_friction_slip = 1.1 if handbrake else 2.6
	# Arcade grip: press the car down harder the faster it goes.
	apply_central_force(Vector3.DOWN * v * v * 6.0)
	_update_inside(v)


## Big sudden speed changes are crashes.
func _check_crash() -> void:
	var dv := _prev_velocity - linear_velocity
	dv.y *= 0.3  # landing hard hurts less than hitting a wall
	_prev_velocity = linear_velocity
	if _ignore_crash > 0.0:
		return
	var lost := dv.length()
	if lost > CRASH_THRESHOLD:
		take_damage((lost - CRASH_THRESHOLD) * CRASH_DAMAGE)


## Arcade: a car stuck on its side or roof flips back after a moment.
func _self_right(delta: float) -> void:
	if global_basis.y.y < 0.35 and linear_velocity.length() < 2.0:
		_upside_down += delta
		if _upside_down > 2.5:
			_upside_down = 0.0
			var yaw := atan2(global_basis.z.x, global_basis.z.z)
			global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 1.0)
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
	else:
		_upside_down = 0.0


func _update_inside(v: float) -> void:
	if _wheel_pivot:
		var shake := sin(Time.get_ticks_msec() * 0.07) * 0.05 * clampf(absf(v) / 8.0, 0.0, 1.0) if off_road else 0.0
		_wheel_pivot.rotation.y = -_steer * 4.0 + shake
	if _speed_needle:
		_speed_needle.rotation.z = lerpf(-2.2, 2.2, clampf(absf(v) / 50.0, 0.0, 1.0))
	if _fuel_needle:
		_fuel_needle.rotation.z = lerpf(-1.2, 1.2, fuel)  # E on the left, F on the right (as you see it)
	var warn := health < 30.0 or fuel < 0.1
	_warning.emission_enabled = warn
	_warning.emission_energy_multiplier = 3.0 if warn else 0.0
	var dark := int(Clock.stage) in DARK_STAGES
	for l in _lights:
		l.visible = driver != null and dark
	for d in _dials:
		d.emission_enabled = driver != null and dark
		d.emission_energy_multiplier = 0.6
	_smoke.emitting = health < 50.0
	var col := Color(0.15, 0.15, 0.15, 0.7) if is_broken() else Color(0.55, 0.55, 0.55, 0.5)
	(_smoke.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = col


# --- Hitting people ----------------------------------------------------------------------------

func _on_body_entered(body: Node) -> void:
	if body == driver:
		return
	# The speed before the bump (this frame's velocity has already lost some).
	var v := _prev_velocity.length()
	if not body.has_method("take_hit") or v < 3.0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_hit_cooldown.get(body.get_instance_id(), -10.0)) < 1.0:
		return
	_hit_cooldown[body.get_instance_id()] = now
	if body is CharacterBody3D:
		# People don't stop a car: drive through them while they go flying.
		add_collision_exception_with(body)
		_ignore_crash = 0.3
		get_tree().create_timer(1.0, false).timeout.connect(func() -> void:
			if is_instance_valid(body):
				remove_collision_exception_with(body))
		linear_velocity = _prev_velocity
	var hit := Hit.make(v * 3.0, _prev_velocity * 0.6 + Vector3.UP * 3.0, driver if driver else self, "car")
	hit.knockdown = v > 6.0
	body.call("take_hit", hit)


func _tell(text: String, player: Node = null) -> void:
	var p: Node = player if player else driver
	if p and p.has_node("HUD"):
		p.get_node("HUD").notify(text)
