class_name Player
extends CharacterBody3D
## First-person player: walking, sprinting (uses Energy), jumping, crouching,
## stepping up stairs, head bob, and mouse/gamepad look.
## Every number in the exports is a feel knob: tune them after playtesting.

@export_group("Speed (metres per second)")
@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.5
@export var crouch_speed: float = 2.2
@export var ground_acceleration: float = 14.0
@export var air_acceleration: float = 3.0

@export_group("Jumping")
@export var jump_velocity: float = 4.8
## Falling pulls harder than rising, which feels snappier.
@export var fall_gravity_multiplier: float = 1.5

@export_group("Energy")
@export var sprint_energy_per_second: float = 20.0
## You can't start sprinting below this, so sprint doesn't stutter at empty.
@export var sprint_min_energy_to_start: float = 10.0

@export_group("Body")
@export var stand_height: float = 1.8
@export var crouch_height: float = 1.2
@export var eye_offset_from_top: float = 0.15
## How fast you crouch and stand, in metres per second.
@export var crouch_transition_speed: float = 4.0
## Steps up to this height are climbed automatically (stairs, kerbs).
@export var step_height: float = 0.35

@export_group("Head bob")
## Higher = faster bobbing. 8 means about one bob per 0.8 metres walked.
@export var bob_frequency: float = 8.0
@export var bob_amplitude: float = 0.045

var is_sprinting: bool = false
var is_crouching: bool = false
## How many bodies of water you're standing in (Water); wading slows you down.
var wading := 0
const WADE_SPEED := 0.5
const Footing := preload("res://scripts/audio/footing.gd")
## Metres between two footsteps: walking, sprinting, crouching.
const STRIDES := [2.1, 2.9, 1.5]

@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _arms: Node3D = $Head/Camera3D/Arms
@onready var _interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var _hud: Node = $HUD

var _capsule: CapsuleShape3D
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _current_height: float = 1.8
var _crouch_toggled: bool = false
var _pitch: float = 0.0
var _bob_time: float = 0.0
var _step_smoothing: float = 0.0
var _arms_rest: Vector3
var _arm_sway: Vector2 = Vector2.ZERO
var _look_delta: Vector2 = Vector2.ZERO
var _wanted_sprint: bool = false
var _looked_at: Node = null
## True while your hand is busy drinking, eating or smoking (or you're throwing up).
var is_using_item: bool = false
## True from the moment you die until you wake up at the Tavern.
var is_dead: bool = false
## Held on the spot (a dance): you can look round but not walk.
var rooted: bool = false
## The place you stand on, if E does something there (a dance circle): has prompt, can_interact(), interact().
var standing_on: Node = null
var combat: PlayerCombat
var _drunk_amount: float = 0.0
var _drunk_time: float = 0.0
var _drunk_offset: Vector3 = Vector3.ZERO
var _last_ground_position: Vector3
var _stride := 0.0
var _air_time := 0.0

## How strong the drunk effects are at each level (0 = sober, 5 = Wasted).
const DRUNK_STRENGTH: Array[float] = [0.0, 0.12, 0.25, 0.45, 0.7, 1.0]
const BREWED_SWAY := 0.4
## As a boar (the Boar Potion): how tall you are, and your snout in view.
const BOAR_HEIGHT := 1.0
var _snout: Node3D
const NIC_SWAY: Array[float] = [0.0, 0.35, 0.65]
var creator: CharacterCreator
var pause_menu: PauseMenu
## Your real arms in first person.
var fp_arms: FirstPersonArms
## The car you're driving, or null.
var car: Car = null
## Where you were in the level before getting in (the car's parent).
var _car_yaw: float = 0.0
var radio: Radio
const Music := preload("res://scripts/audio/music.gd")
var music: Node


func _ready() -> void:
	_capsule = _collision.shape as CapsuleShape3D
	floor_snap_length = step_height
	floor_max_angle = deg_to_rad(46.0)
	_current_height = stand_height
	_apply_height(stand_height)
	_camera.fov = GameSettings.field_of_view
	GameSettings.changed.connect(func() -> void: _camera.fov = GameSettings.field_of_view)
	fp_arms = FirstPersonArms.new()
	fp_arms.name = "Body"
	_arms.add_child(fp_arms)
	radio = Radio.new()
	add_child(radio)
	music = Music.new()
	add_child(music)
	creator = CharacterCreator.new()
	creator.name = "CharacterCreator"
	add_child(creator)
	var orb := OrbUI.new()
	orb.name = "OrbUI"
	add_child(orb)
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	_arms_rest = _arms.position
	combat = PlayerCombat.new()
	combat.name = "Combat"
	add_child(combat)
	combat.setup(self, _camera, fp_arms)
	var book := SpellBook.new()
	book.name = "SpellBook"
	add_child(book)
	PlayerStats.died.connect(_die)
	Consumption.health_warning.connect(func(text: String) -> void: _hud.notify(text))
	_interact_ray.add_exception(self)
	_interact_ray.collision_mask |= Loot.LAYER  # bodies with something on them
	_last_ground_position = global_position
	capture_mouse()


# --- Mouse capture -----------------------------------------------------------

func capture_mouse() -> void:
	MouseGrab.grab()


func release_mouse() -> void:
	MouseGrab.free_mouse()


## Tests that run headless (no real mouse) set this so you can fight.
static var pretend_captured: bool = false


func is_mouse_captured() -> bool:
	return pretend_captured or MouseGrab.held()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Esc opens the pause menu (other menus close themselves on Esc first).
		if not UIManager.is_menu_open() and not is_dead and not Sleeping.is_sleeping():
			pause_menu.open()
		get_viewport().set_input_as_handled()
		return
	for i in QuickSlots.SLOT_COUNT:
		if event.is_action_pressed("quick_slot_%d" % (i + 1)):
			use_quick_slot(i)
			get_viewport().set_input_as_handled()
			return
	if car and event.is_action_pressed("horn") and not UIManager.is_menu_open():
		car.honk()
		return
	if car and event.is_action_pressed("interact") and not UIManager.is_menu_open():
		if not car.use_from_inside(self):
			exit_car()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and _looked_at and not UIManager.is_menu_open() and not is_dead:
		_looked_at.interact(self)
		get_viewport().set_input_as_handled()
		return
	if not is_mouse_captured():
		if event is InputEventMouseButton and event.pressed and not UIManager.is_menu_open():
			capture_mouse()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		_rotate_view(motion.relative * GameSettings.mouse_sensitivity)


func _rotate_view(degrees: Vector2) -> void:
	if car:
		# In the seat you can look around, but not through the back of your head.
		_car_yaw = clampf(_car_yaw - degrees.x, -110.0, 110.0)
		rotation.y = PI + deg_to_rad(_car_yaw)
	else:
		rotate_y(deg_to_rad(-degrees.x))
	var dy := -degrees.y if GameSettings.invert_y else degrees.y
	_pitch = clampf(_pitch - dy, -89.0, 89.0)
	_head.rotation.x = deg_to_rad(_pitch)
	_look_delta += degrees


# --- Per-frame ---------------------------------------------------------------

func _process(delta: float) -> void:
	# Gamepad look, with a curve so small stick movements are precise.
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO and not combat.is_wheel_open():
		_rotate_view(stick * stick.length() * GameSettings.gamepad_look_speed * delta)
	_update_arms(delta)
	_update_interaction()
	_update_drunk(delta)
	_update_boar()


func _physics_process(delta: float) -> void:
	if car:
		velocity = Vector3.ZERO
		_last_ground_position = car.global_position
		return
	var on_floor := is_on_floor()
	if is_dead:
		velocity.x = 0.0
		velocity.z = 0.0
		if not on_floor:
			velocity.y -= _gravity * delta
		move_and_slide()
		return

	if not on_floor:
		var g := _gravity * (fall_gravity_multiplier if velocity.y < 0.0 else 1.0)
		velocity.y -= g * delta

	_update_crouch(delta)

	if Input.is_action_just_pressed("jump") and on_floor and not is_crouching and not rooted:
		velocity.y = jump_velocity

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if rooted:
		input = Vector2.ZERO
	# Drunk: your legs wander off to the side.
	if _drunk_amount > 0.35 and input != Vector2.ZERO:
		input = input.rotated(sin(_drunk_time * 0.6) * deg_to_rad(30.0) * (_drunk_amount - 0.35))
	var wish := transform.basis * Vector3(input.x, 0.0, input.y)
	wish.y = 0.0
	var wish_dir := wish.normalized() * minf(input.length(), 1.0)

	_update_sprint(input, on_floor, wish_dir, delta)

	var speed := walk_speed
	if is_crouching:
		speed = crouch_speed
	elif is_sprinting:
		speed = sprint_speed
	# Debuffs like Full, Filled and Fat slow you down.
	speed *= PlayerStats.move_speed_multiplier
	speed *= combat.move_multiplier()  # Slower while blocking.
	if wading > 0:
		speed *= WADE_SPEED  # In the water (see Water).

	var accel := ground_acceleration if on_floor else air_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).lerp(wish_dir * speed, clampf(accel * delta, 0.0, 1.0))
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	var hop := combat.dodge_velocity()  # a Knight's dodge
	if hop != Vector3.ZERO:
		velocity.x = hop.x
		velocity.z = hop.z

	var stepped := false
	if on_floor and horizontal.length() > 0.1:
		stepped = _try_step_up(horizontal * delta)
	if stepped:
		# Already moved this frame by stepping; only apply vertical movement now.
		var saved := velocity
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		velocity.x = saved.x
		velocity.z = saved.z
	else:
		move_and_slide()

	_count_walking()

	_update_head_bob(delta, is_on_floor())


func _update_sprint(input: Vector2, on_floor: bool, wish_dir: Vector3, delta: float) -> void:
	# Sprint only while moving forward (not backwards or purely sideways) and not crouching.
	var wants := Input.is_action_pressed("sprint") and input.y < -0.1 and not is_crouching
	var just_wanted := wants and not _wanted_sprint
	_wanted_sprint = wants
	if not wants:
		is_sprinting = false
		return
	# Sprint starts only when you press it (or start moving forward with it held), so it
	# doesn't stutter on and off as Energy trickles back. Out of Energy: let go and press again.
	if just_wanted and PlayerStats.energy >= sprint_min_energy_to_start:
		is_sprinting = true
	if is_sprinting and on_floor and wish_dir.length() > 0.1:
		if not PlayerStats.use_energy(sprint_energy_per_second * delta):
			is_sprinting = false


# --- Crouching ---------------------------------------------------------------

func _update_crouch(delta: float) -> void:
	var wants: bool
	if GameSettings.toggle_crouch:
		if Input.is_action_just_pressed("crouch"):
			_crouch_toggled = not _crouch_toggled
		wants = _crouch_toggled
	else:
		wants = Input.is_action_pressed("crouch")
	# Stay crouched if there's no room to stand up.
	if not wants and is_crouching and not _can_stand():
		wants = true
	is_crouching = wants
	var target := crouch_height if is_crouching else stand_height
	if is_boar():
		target = BOAR_HEIGHT
	elif _current_height < crouch_height and not _can_stand():
		is_crouching = true  # you turned back under something low
		target = crouch_height
	if not is_equal_approx(_current_height, target):
		_current_height = move_toward(_current_height, target, crouch_transition_speed * delta)
		_apply_height(_current_height)


func _can_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (stand_height - _current_height + 0.05))


func _apply_height(h: float) -> void:
	# The capsule shrinks from the top, so your feet stay on the ground.
	_capsule.height = h
	_collision.position.y = h * 0.5
	_head.position.y = h - eye_offset_from_top


# --- Stairs ------------------------------------------------------------------

## Tries to climb a step in front of us. Returns true if we moved up onto it.
func _try_step_up(motion: Vector3) -> bool:
	var hit := KinematicCollision3D.new()
	# Probe from 2 cm up, so resting on the floor doesn't count as "something in the way".
	if not test_move(global_transform.translated(Vector3.UP * 0.02), motion, hit):
		return false  # Nothing in the way.
	# A gentle slope (under ~40°) is left to move_and_slide. Kerb edges hit the round bottom of the
	# capsule at about 45°, which move_and_slide can't climb, so those count as steps.
	if hit.get_normal().y > 0.75:
		return false
	var up := Vector3.UP * step_height
	if test_move(global_transform, up):
		return false  # No headroom.
	var raised := global_transform.translated(up)
	# Half a radius on: far enough past the rounded edge, short enough not to bump the next stair.
	var reach := motion + motion.normalized() * _capsule.radius * 0.5
	if test_move(raised, reach):
		return false  # Still blocked when raised: it's a wall, not a step.
	# Look for the tread a little further on: probing right at the edge
	# would hit the rounded corner and read it as a steep slope.
	var probe := raised.translated(reach)
	var ground := KinematicCollision3D.new()
	if not test_move(probe, -up, ground):
		return false  # Nothing to stand on.
	if ground.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return false  # Too steep to stand on.
	var rise := step_height + ground.get_travel().y
	var new_position := global_position + motion + Vector3.UP * rise
	if rise <= 0.01:
		return false
	global_position = new_position
	# The camera eases up instead of snapping, so stairs feel smooth.
	_step_smoothing -= rise
	return true


# --- Camera and arms ---------------------------------------------------------

func _update_head_bob(delta: float, on_floor: bool) -> void:
	var h_speed := Vector2(velocity.x, velocity.z).length()
	var bob := Vector3.ZERO
	if GameSettings.head_bob and on_floor and h_speed > 0.5:
		_bob_time += delta * h_speed * bob_frequency * 0.25
		var amp := bob_amplitude * clampf(h_speed / walk_speed, 0.0, 1.6)
		bob = Vector3(cos(_bob_time * 0.5) * amp * 0.6, sin(_bob_time) * amp, 0.0)
	_step_smoothing = lerpf(_step_smoothing, 0.0, clampf(delta * 12.0, 0.0, 1.0))
	var target := bob + Vector3(0.0, _step_smoothing, 0.0) + _drunk_offset
	_camera.position = _camera.position.lerp(target, clampf(delta * 14.0, 0.0, 1.0))


func _update_arms(delta: float) -> void:
	# The arms lag slightly behind your view and dip while sprinting.
	_arm_sway = _arm_sway.lerp(_look_delta * -0.0015, clampf(delta * 10.0, 0.0, 1.0))
	_look_delta = Vector2.ZERO
	var offset := Vector3(_arm_sway.x, -_arm_sway.y, 0.0)
	offset += Vector3(-_camera.position.x * 0.5, -_camera.position.y * 0.4, 0.0)
	var sprint_dip := Vector3(0.0, -0.06, 0.04) if is_sprinting else Vector3.ZERO
	_arms.position = _arms.position.lerp(_arms_rest + offset + sprint_dip, clampf(delta * 12.0, 0.0, 1.0))


# --- Interaction ---------------------------------------------------------------

## Finds what you're looking at and shows its prompt ("[E] Sleep").
func _update_interaction() -> void:
	if car:
		_looked_at = null
		_hud.set_prompt(car.inside_prompt())
		return
	if is_boar():
		_looked_at = null
		_hud.set_prompt("")
		return
	var target: Node = null
	var collider := _interact_ray.get_collider() if _interact_ray.is_colliding() else null
	# Anything with interact() and a prompt: Interactables, and people (NPC).
	if collider and collider.has_method("interact") and "prompt" in collider:
		var candidate: Node = collider
		var distance := _camera.global_position.distance_to(_interact_ray.get_collision_point())
		if distance <= candidate.reach and candidate.can_interact(self):
			target = candidate
	if target == null and is_instance_valid(standing_on) and standing_on.can_interact(self):
		target = standing_on
	_looked_at = target
	_hud.set_prompt(target.prompt if target else "")


# --- Using items (quick slots) -------------------------------------------------

## Drinks, eats or smokes whatever is in quick slot 0-3, with the hand motion.
func use_quick_slot(slot: int) -> void:
	await use_item(QuickSlots.slots[slot])


## The same for anything in your bag.
func use_item(item_id: String) -> void:
	if is_using_item or is_dead or is_boar() or combat.is_attacking or item_id == "" or not Inventory.has(item_id) or Sleeping.is_sleeping() or UIManager.is_menu_open():
		return
	var item := Database.get_item(item_id)
	if item == null or item.use_style == ItemData.UseStyle.NONE:
		return
	is_using_item = true
	await _play_use_motion(item)
	var result := Consumption.consume(item_id)
	if item_id == "energy_drink" and result != "vomit":
		Sfx.play("energy_boost")
	if result == "vomit":
		await _vomit_and_black_out()
	elif item_id == "boar_potion" and car:
		exit_car()  # no hands
	elif item_id == "instant_death":
		_die_soon()
	is_using_item = false


## Puts some of an item on the ground in front of you, to pick up again. False: it can't be dropped (here).
func drop_item(item_id: String, amount: int) -> bool:
	var item := Database.get_item(item_id)
	if item == null or not item.can_drop() or car != null or is_dead or not Inventory.remove(item_id, amount):
		return false
	var thing := Pickup.make(item_id, item.icon_color if item.slot == ItemData.Slot.NONE else Color(0.6, 0.45, 0.28), Vector3(0.22, 0.18, 0.22))
	thing.amount = amount
	get_parent().add_child(thing)
	var ahead := -global_basis.z
	var from := global_position + Vector3.UP * 0.8
	var space := get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * 1.2, 1, [get_rid()]))
	var at := from + ahead * (maxf(0.0, from.distance_to(wall.position) - 0.3) if wall else 0.9)
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 4.0, 1, [get_rid()]))
	thing.global_position = floor_hit.position if floor_hit else global_position
	return true


## The Boar Potion: a boar for a minute. Fast, but no talking, hitting or using things.
static func is_boar() -> bool:
	return Buffs.has("boar_potion")


func _update_boar() -> void:
	var on := is_boar() and car == null
	if on == (_snout != null):
		return
	if on:
		_snout = Forms.snout()
		_camera.add_child(_snout)
	else:
		_snout.queue_free()
		_snout = null
	_arms.visible = not on and not is_dead and (car == null or is_using_item)


## Instant Death. "Well. There's a bit of a wait."
func _die_soon() -> void:
	await get_tree().create_timer(Database.get_buff("instant_death").duration, false).timeout
	if not is_dead:
		PlayerStats.take_damage(INF, true)


## Your left hand brings the item to your mouth (the drink clip, stretched to the use time).
func _play_use_motion(item: ItemData) -> void:
	var held := _make_held_item(item)
	_arms.visible = true  # (hidden while you drive)
	fp_arms.left_hand.add_child(held)
	fp_arms.act("drink_pov", item.use_time)
	_use_sound(item)
	if item.use_style == ItemData.UseStyle.SMOKE and GameState.get_flag("magic_lighter"):
		_fingertip_flame(held)
	await get_tree().create_timer(item.use_time, false).timeout
	held.queue_free()
	if car:
		_arms.visible = false


## A sip, a bite or a drag, as your hand reaches your mouth.
const USE_SOUNDS := {ItemData.UseStyle.DRINK: "sip", ItemData.UseStyle.EAT: "burger_bite", ItemData.UseStyle.SMOKE: "smoke"}


func _use_sound(item: ItemData) -> void:
	await get_tree().create_timer(item.use_time * 0.4, false).timeout
	if not is_dead:
		Sfx.play(USE_SOUNDS.get(item.use_style, ""))


## Beat 12 on: a little flame from your fingertip lights the smoke (cosmetic). It sits at the
## cigarette's tip for a moment, then goes out.
func _fingertip_flame(smoke: Node3D) -> void:
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var ball := SphereMesh.new()
	ball.radius = 0.012
	ball.height = 0.036
	flame.mesh = ball
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.6, 0.15)
	flame.material_override = mat
	flame.position = Vector3(0, 0.05, 0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.2)
	light.omni_range = 0.8
	light.light_energy = 1.5
	flame.add_child(light)
	smoke.add_child(flame)
	get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
		if is_instance_valid(flame):
			flame.queue_free())


## A placeholder shape for the item in your hand: bottle or can, burger, or cigarette. It sits in
## the palm (see FirstPersonArms._grip), across the hand like a held bottle.
func _make_held_item(item: ItemData) -> Node3D:
	if item.model:
		var made: Node3D = item.model.instantiate()
		made.rotation_degrees = item.model_turn
		for part in made.find_children("*", "MeshInstance3D", true, false):
			(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return made
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	match item.use_style:
		ItemData.UseStyle.DRINK:
			cyl.top_radius = 0.028
			cyl.bottom_radius = 0.032
			cyl.height = 0.17
		ItemData.UseStyle.EAT:
			cyl.top_radius = 0.06
			cyl.bottom_radius = 0.06
			cyl.height = 0.06
		ItemData.UseStyle.SMOKE:
			cyl.top_radius = 0.005
			cyl.bottom_radius = 0.005
			cyl.height = 0.08
	mesh.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = item.icon_color
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)
	return root


# --- Throwing up and blacking out ------------------------------------------------

func _vomit_and_black_out() -> void:
	var effect := Consumption.vomit()
	_spray_vomit(effect)
	# Lurch forward while it all comes out.
	var lurch := create_tween()
	lurch.tween_property(_head, "rotation:x", _head.rotation.x - deg_to_rad(12.0), 0.25)
	lurch.tween_interval(0.8)
	lurch.tween_property(_head, "rotation:x", deg_to_rad(_pitch), 0.6)
	await get_tree().create_timer(1.8).timeout
	# Blackout: same spot, 2 stages later.
	get_tree().paused = true
	await _hud.fade_out(1.0)
	if car:  # it rolled to a stop while you were out
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car._prev_velocity = Vector3.ZERO
	Consumption.black_out()
	await get_tree().create_timer(1.2, true).timeout
	get_tree().paused = false
	await _hud.fade_in(1.6)


## Sprays vomit blobs out of your mouth. The more buffs you had, the bigger the spray.
func _spray_vomit(effect: Dictionary) -> void:
	var blob_script: GDScript = load("res://scripts/world/vomit_blob.gd")
	var size := int(effect.size)
	var count := 6 + size * 5
	var shared := {"hit": false}  # Only one blob applies the effect.
	var mouth := _camera.global_position - _camera.global_basis.y * 0.15
	var forward := -_camera.global_basis.z
	for i in count:
		var blob: Node3D = blob_script.new()
		blob.effect = effect
		blob.shared = shared
		blob.source = self
		blob.radius = 0.05 + 0.025 * size
		var spread := Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1)) * 0.12
		blob.velocity = (forward + spread).normalized() * (7.0 + size) + Vector3.UP * 1.5
		get_tree().current_scene.add_child(blob)
		blob.global_position = mouth + forward * 0.75  # Start out of the camera's face.
		await get_tree().create_timer(0.03).timeout


# --- Drunk camera ----------------------------------------------------------------

func _update_drunk(delta: float) -> void:
	var target: float = DRUNK_STRENGTH[Consumption.drunk_level]
	if Buffs.has("brewed"):
		target = maxf(target, BREWED_SWAY)  # the Wizard Brew: a swirly head too
	target = maxf(target, NIC_SWAY[Consumption.nic_level])  # too many smokes
	_drunk_amount = move_toward(_drunk_amount, target, delta * 0.15)  # Eases in and out over a few seconds.
	_drunk_time += delta
	var a := _drunk_amount
	_camera.rotation.z = sin(_drunk_time * 0.9) * deg_to_rad(7.0) * a
	_drunk_offset = Vector3(sin(_drunk_time * 0.7) * 0.06, sin(_drunk_time * 1.3) * 0.03, 0.0) * a
	_camera.fov = GameSettings.field_of_view + sin(_drunk_time * 0.5) * 5.0 * a
	_hud.set_drunk(a)
	_hud.set_brewed(Buffs.has("brewed"))


# --- Walking off Fat -------------------------------------------------------------

## Counts metres walked or run on the ground (not falling, not teleports, and later not driving).
func _count_walking() -> void:
	var step := global_position - _last_ground_position
	step.y = 0.0
	_last_ground_position = global_position
	if is_on_floor() and step.length() < 1.0:
		Buffs.add_walked(step.length())
		_count_stride(step.length())
	_air_time = 0.0 if is_on_floor() else _air_time + get_physics_process_delta_time()


## A footstep every stride, and one when you land. Water has no sound yet.
func _count_stride(metres: float) -> void:
	_stride += metres
	var every: float = STRIDES[2] if is_crouching else (STRIDES[1] if is_sprinting else STRIDES[0])
	if _air_time < 0.2 and _stride < every:
		return
	_stride = 0.0
	if wading > 0 or is_dead:
		return
	# (Straight down: walking on a flat floor often counts as touching nothing.)
	var down := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 0.5, collision_mask, [get_rid()])
	var floor_body := get_world_3d().direct_space_state.intersect_ray(down).get("collider") as Node
	var loud := -8.0 if is_crouching else (2.0 if is_sprinting else 0.0)
	Sfx.play(Footing.under(global_position, floor_body), Vector3.INF, 1.0, loud)


# --- Getting hit and dying -------------------------------------------------------

## Someone hit you. Blocking (from the front) stops most of it.
func take_hit(hit: Hit) -> void:
	if is_dead:
		return
	var damage := combat.absorb(hit)
	if damage > 0.0 and hit.source is Node3D:
		_hud.hurt_from(_turn_to((hit.source as Node3D).global_position), hit.heavy)
	if damage > 0.0 and not hit.blocked:
		var blade: bool = hit.source is NPC and (hit.source as NPC).sword != null
		HitSound.play(self, blade, Vector3.INF, hit.heavy)
	if damage >= hit.damage:
		# Not blocked: you feel it.
		velocity += hit.push * 0.6
		var kick := create_tween()
		kick.tween_property(_camera, "rotation:z", deg_to_rad(randf_range(-4.0, 4.0)), 0.06)
		kick.tween_property(_camera, "rotation:z", 0.0, 0.2)
	if hit.nonlethal:
		# Sparring: stops at 20% Health.
		var floor_health := PlayerStats.max_health * NPC.SPAR_FLOOR
		var after := PlayerStats.health - damage * (1.0 - PlayerStats.damage_reduction)
		if after <= floor_health:
			PlayerStats.health = floor_health
			if hit.source and hit.source.has_method("player_lost_spar"):
				hit.source.player_lost_spar()
			return
	PlayerStats.take_damage(damage)


var _nudge: Tween


## Where something is from where you look: 0 ahead, PI behind, + to the right.
func _turn_to(at: Vector3) -> float:
	var to := at - global_position
	return wrapf(global_rotation.y - atan2(-to.x, -to.z), -PI, PI)


## Someone at your back is about to swing.
func warned_of(who: Node3D) -> void:
	_hud.warn_from(_turn_to(who.global_position))


## The view moves a tiny bit along with your hit (Options: Hits move the view).
func nudge(side: float) -> void:
	if not GameSettings.hit_nudge:
		return
	if _nudge:
		_nudge.kill()
	_nudge = create_tween()
	_nudge.tween_property(_camera, "rotation", Vector3(deg_to_rad(-0.5) * absf(side), deg_to_rad(0.7) * side, _camera.rotation.z), 0.03)
	_nudge.tween_property(_camera, "rotation", Vector3(0.0, 0.0, _camera.rotation.z), 0.13)


## You drop, the screen fades, and you wake up in the Tavern bed 1 stage later, 20 silver poorer.
func _die() -> void:
	if is_dead:
		return
	if car:
		exit_car()
	is_dead = true
	combat.is_blocking = false
	# Whoever was fighting you calms down.
	for f in get_tree().get_nodes_in_group("fighters"):
		if f.get("target") == self and f.has_method("calm_down"):
			f.calm_down()
	_arms.visible = false
	var fall := create_tween()
	fall.tween_property(_head, "position:y", 0.35, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(_head, "rotation:z", deg_to_rad(75.0), 0.9)
	await get_tree().create_timer(1.4).timeout
	get_tree().paused = true
	await _hud.fade_out(1.0)
	if knockout_only:
		# A story fight you have to win: no bill and no trip anywhere. The story resets the fight
		# (knocked_out) while the screen is black.
		velocity = Vector3.ZERO
		_pitch = 0.0
		_head.rotation = Vector3.ZERO
		_apply_height(stand_height)
		PlayerStats.refill()
		_arms.visible = true
		is_dead = false
		knocked_out.emit()
		await get_tree().create_timer(0.6, true).timeout
		get_tree().paused = false
		await _hud.fade_in(1.0)
		return
	var hospital := hospital_respawn()
	var lost := mini(hospital_bill(PlayerStats.money) if hospital else RESPAWN_COST, PlayerStats.money)
	PlayerStats.money -= lost
	var spot := get_tree().get_first_node_in_group("respawn") as Node3D
	if hospital:
		# After beat 8 you wake up in the City hospital (the City builds around you if it isn't there).
		global_position = City.hospital_bed()
		rotation.y = City.hospital_out_yaw()
		var streamer := get_tree().get_first_node_in_group("region_streamer")
		if streamer:
			streamer.update_now()
	elif spot:
		global_position = spot.global_position
		rotation.y = spot.global_rotation.y
	velocity = Vector3.ZERO
	_pitch = 0.0
	_head.rotation = Vector3.ZERO
	_apply_height(stand_height)
	Clock.skip_stages(1)
	PlayerStats.refill()
	_arms.visible = true
	is_dead = false
	await get_tree().create_timer(0.6, true).timeout
	get_tree().paused = false
	await _hud.fade_in(1.2)
	if lost > 0:
		_hud.notify(("Hospital bill: -%s" if hospital else "-%s") % ModifierText.money(lost))

## Set by the story for fights you must win: going down only knocks you out (see _die).
var knockout_only := false
signal knocked_out

const RESPAWN_COST := 20
## The hospital bill: a tenth of your silver, at least 10.
const BILL_SHARE := 0.1
const BILL_MIN := 10


## Do you wake up in the City hospital when you die? (From beat 8, where you're on its books.)
func hospital_respawn() -> bool:
	return GameState.get_flag("hospital_respawn") and get_tree().get_first_node_in_group("region_streamer") != null


static func hospital_bill(silver: int) -> int:
	return maxi(BILL_MIN, ceili(silver * BILL_SHARE))


# --- Driving -----------------------------------------------------------------------------------

## Gets in the driver's seat: you hang off the car's seat, looking out of the windscreen.
func enter_car(c: Car) -> void:
	if car or is_dead:
		return
	car = c
	combat.is_blocking = false
	_collision.disabled = true
	velocity = Vector3.ZERO
	if is_crouching:
		_crouch_toggled = false
	reparent(c.seat, false)
	_car_yaw = 0.0
	_pitch = 0.0
	_head.rotation.x = 0.0
	rotation = Vector3(0, PI, 0)  # you look down your -Z; the car's front is its +Z
	position = Vector3(0, -_head.position.y, 0)
	_arms.visible = is_using_item  # finish your beer first
	c.set_driver(self)


## Steps out by the driver's door.
func exit_car() -> void:
	if car == null:
		return
	var c := car
	var spot := c.exit_position()
	var yaw := c.global_rotation.y + PI
	reparent(c.get_parent(), false)
	car = null
	c.set_driver(null)
	global_position = spot
	rotation = Vector3(0, yaw, 0)
	velocity = Vector3.ZERO
	_collision.disabled = false
	_arms.visible = true
	c.remove_collision_exception_with(self)
