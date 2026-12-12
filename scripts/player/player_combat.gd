class_name PlayerCombat
extends Node
## Your fighting: fists, sword, Fireball, the revolver (magic bullets), and blocking. A child of the player.
## Left click attacks with what's in your hand. Hold right click to block. Q switches.
## Your real arms play the body's clips: jabs, the slash, the block (see FirstPersonArms).

const FIST_DAMAGE := 10.0
const FIST_ENERGY := 5.0
const FIST_REACH := 1.9
const FIST_COOLDOWN := 0.42
const FIST_PUSH := 2.5

const SWORD_DAMAGE := 25.0
const SWORD_ENERGY := 10.0
const SWORD_REACH := 2.4
const SWORD_COOLDOWN := 0.65
const SWORD_PUSH := 3.5

const FIREBALL_DAMAGE := 35.0
const FIREBALL_MANA := 35.0
const FIREBALL_COOLDOWN := 0.6

## The revolver fires magic bullets (beat 11): no ammo, each shot costs Mana.
const GUN_DAMAGE := 15.0
const GUN_MANA := 5.0
const GUN_RANGE := 80.0
const GUN_COOLDOWN := 0.3
const GUN_PUSH := 1.5
const BULLET_COLOR := Color(0.55, 0.75, 1.0)

## Blocking stops this much of a hit from the front, and each blocked hit costs Energy.
const BLOCK_REDUCTION := 0.8
const BLOCK_ENERGY_PER_HIT := 10.0
## Out of Energy while blocking: your guard breaks for this long.
const GUARD_BREAK_TIME := 1.2
## You move slower while blocking.
const BLOCK_MOVE_MULTIPLIER := 0.5
## How long a punch takes to land, and to pull back.
const PUNCH_WINDUP := 0.1
const PUNCH_RECOVER := 0.2
const SLASH_WINDUP := 0.16
const SLASH_RECOVER := 0.25

const WEAPON_NAMES := {"fists": "Fists", "sword": "Sword", "fireball": "Fireball", "gun": "Revolver"}

var weapon: String = "fists"
var is_blocking: bool = false
var is_attacking: bool = false

var _player: CharacterBody3D
var _camera: Camera3D
var _arms: FirstPersonArms
var _held: Node3D
var _cooldown: float = 0.0
var _guard_broken: float = 0.0
var _left_next: bool = false
## The revolver's kick (radians, muzzle up) after a shot.
var _kick: float = 0.0


func setup(player: CharacterBody3D, camera: Camera3D, arms: FirstPersonArms) -> void:
	_player = player
	_camera = camera
	_arms = arms


## What you can fight with right now: fists always, the sword if you wear one, Fireball once learned.
func available_weapons() -> Array[String]:
	var out: Array[String] = ["fists"]
	if Equipment.get_equipped(ItemData.Slot.WEAPON) != null:
		out.append("sword")
	if GameState.get_flag("spell_fireball"):
		out.append("fireball")
	if Inventory.has("revolver") and GameState.get_flag("spell_magic_bullets"):
		out.append("gun")
	return out


func switch_weapon() -> void:
	var list := available_weapons()
	set_weapon(list[(list.find(weapon) + 1) % list.size()])
	_player.get_node("HUD").notify(WEAPON_NAMES[weapon])


func set_weapon(w: String) -> void:
	weapon = w if w in available_weapons() else "fists"
	if _held:
		_held.queue_free()
		_held = null
	match weapon:
		"sword":
			_held = _make_sword()
		"fireball":
			_held = _make_hand_flame()
		"gun":
			_held = _make_revolver()
	if _held:
		_arms.right_hand.add_child(_held)


func _can_fight() -> bool:
	return _player.is_mouse_captured() and not UIManager.is_menu_open() and not _player.is_using_item and _player.car == null \
		and not _player.is_dead and not Sleeping.is_sleeping()


func _unhandled_input(event: InputEvent) -> void:
	if not _can_fight():
		return
	if event.is_action_pressed("attack"):
		attack()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("switch_weapon"):
		switch_weapon()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_guard_broken = maxf(0.0, _guard_broken - delta)
	if weapon != "fists" and not weapon in available_weapons():
		set_weapon("fists")  # Took the sword off.
	is_blocking = Input.is_action_pressed("block") and _can_fight() and not is_attacking \
		and _guard_broken <= 0.0 and PlayerStats.energy > 0.0
	_pose_arms(delta)
	# The revolver points where you look, wherever your hand is (plus its kick).
	if weapon == "gun" and _held:
		_held.global_basis = _camera.global_basis * Basis(Vector3.RIGHT, _kick)


func move_multiplier() -> float:
	return BLOCK_MOVE_MULTIPLIER if is_blocking else 1.0


# --- Attacking ---------------------------------------------------------------------------------

func attack() -> void:
	if _cooldown > 0.0 or is_blocking or is_attacking:
		return
	match weapon:
		"fists":
			if PlayerStats.energy < FIST_ENERGY:
				_player.get_node("HUD").notify("No Energy")
				return
			PlayerStats.use_energy(FIST_ENERGY)
			_cooldown = FIST_COOLDOWN
			_warn_fighters()
			await _punch()
		"sword":
			if PlayerStats.energy < SWORD_ENERGY:
				_player.get_node("HUD").notify("No Energy")
				return
			PlayerStats.use_energy(SWORD_ENERGY)
			_cooldown = SWORD_COOLDOWN
			_warn_fighters()
			await _swing()
		"fireball":
			if not PlayerStats.use_mana(FIREBALL_MANA):
				_player.get_node("HUD").notify("No Mana")
				return
			_cooldown = FIREBALL_COOLDOWN
			await _cast_fireball()
		"gun":
			if not PlayerStats.use_mana(GUN_MANA):
				_player.get_node("HUD").notify("No Mana")
				return
			_cooldown = GUN_COOLDOWN
			_warn_fighters()
			await _shoot()


func _punch() -> void:
	is_attacking = true
	var clip := "jab_left" if _left_next else "jab_right"
	_left_next = not _left_next
	await _arms.strike(clip, PUNCH_WINDUP, PUNCH_RECOVER)
	_melee_hit(FIST_REACH, FIST_DAMAGE, FIST_PUSH, "fist")
	await get_tree().create_timer(PUNCH_RECOVER * 0.9, false).timeout
	is_attacking = false


func _swing() -> void:
	is_attacking = true
	await _arms.strike("slash", SLASH_WINDUP, SLASH_RECOVER)
	_melee_hit(SWORD_REACH, SWORD_DAMAGE, SWORD_PUSH, "sword")
	await get_tree().create_timer(SLASH_RECOVER * 0.9, false).timeout
	is_attacking = false


## A quick right-hand push that throws the Fireball.
func _cast_fireball() -> void:
	is_attacking = true
	await _arms.strike("jab_right", PUNCH_WINDUP, PUNCH_RECOVER)
	var ball := Fireball.new()
	ball.shooter = _player
	ball.damage = FIREBALL_DAMAGE * PlayerStats.spell_damage_multiplier
	ball.direction = -_camera.global_basis.z
	_player.get_parent().add_child(ball)
	ball.global_position = _camera.global_position + ball.direction * 0.7 + _camera.global_basis.x * 0.12 - _camera.global_basis.y * 0.08
	await get_tree().create_timer(PUNCH_RECOVER * 0.9, false).timeout
	is_attacking = false


## A magic bullet: straight down the crosshair, instantly. A bright streak shows where it went.
func _shoot() -> void:
	is_attacking = true
	var from := _camera.global_position
	var dir := -_camera.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * GUN_RANGE)
	q.collision_mask = 1 | Mannequin.RAGDOLL_LAYER
	q.exclude = [_player.get_rid()]
	var ray := _player.get_world_3d().direct_space_state.intersect_ray(q)
	var end := from + dir * GUN_RANGE
	if ray:
		end = ray.position
		var target: Object = Hit.target_of(ray.collider)
		if target and target.has_method("take_hit"):
			var hit := Hit.make(GUN_DAMAGE * PlayerStats.spell_damage_multiplier, dir * GUN_PUSH, _player, "gun")
			hit.nonlethal = target is NPC and (target as NPC).sparring
			target.call("take_hit", hit)
	var muzzle := _held.to_global(Vector3(0, 0.035, -0.23)) if _held else from + dir * 0.5
	_streak(muzzle, end)
	var kick := create_tween()
	kick.tween_property(self, "_kick", 0.35, 0.04)
	kick.tween_property(self, "_kick", 0.0, 0.16)
	await get_tree().create_timer(GUN_COOLDOWN * 0.6, false).timeout
	is_attacking = false


## The bullet's streak and a flash where it landed (a few frames).
func _streak(from: Vector3, to: Vector3) -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = BULLET_COLOR
	var line := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.025, 0.025, maxf(0.05, from.distance_to(to)))
	line.mesh = box
	line.material_override = glow
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spark := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.08
	ball.height = 0.16
	spark.mesh = ball
	spark.material_override = glow
	var world := _player.get_parent()
	world.add_child(line)
	world.add_child(spark)
	line.global_position = (from + to) * 0.5
	if from.distance_to(to) > 0.01:
		line.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	spark.global_position = to
	get_tree().create_timer(0.06, false).timeout.connect(line.queue_free)
	get_tree().create_timer(0.12, false).timeout.connect(spark.queue_free)


## Finds who you hit: straight ahead first, then anyone just around the crosshair.
func _melee_hit(reach: float, base_damage: float, push: float, kind: String) -> void:
	var target := find_melee_target(reach)
	if target == null:
		return
	var forward := -_camera.global_basis.z
	forward.y = 0.0
	var hit := Hit.make(base_damage * PlayerStats.melee_damage_multiplier, forward.normalized() * push + Vector3.UP * 0.5, _player, kind)
	var sparring_partner := target is NPC and (target as NPC).sparring
	hit.nonlethal = sparring_partner
	target.call("take_hit", hit)


func find_melee_target(reach: float) -> Node:
	var space := _player.get_world_3d().direct_space_state
	var from := _camera.global_position
	var dir := -_camera.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach)
	q.collision_mask = 1 | Mannequin.RAGDOLL_LAYER
	q.exclude = [_player.get_rid()]
	var ray := space.intersect_ray(q)
	var first: Object = Hit.target_of(ray.collider) if ray else null
	if first and first.has_method("take_hit"):
		return first
	# A little forgiveness: a ball just ahead.
	var sphere := SphereShape3D.new()
	sphere.radius = 0.5
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = sphere
	sq.transform = Transform3D(Basis(), from + dir * reach * 0.6)
	sq.exclude = [_player.get_rid()]
	sq.collision_mask = 1 | Mannequin.RAGDOLL_LAYER
	var best: Node = null
	var best_d := INF
	for r: Dictionary in space.intersect_shape(sq, 8):
		var part := r.collider as Node3D
		var c: Node = Hit.target_of(r.collider) as Node
		if c == null or part == null or not c.has_method("take_hit"):
			continue
		var to: Vector3 = (part.global_position + (Vector3.UP if part == c else Vector3.ZERO)) - from
		if dir.dot(to.normalized()) < 0.5:
			continue
		if to.length() < best_d:
			best_d = to.length()
			best = c
	return best


## Lets fighters nearby react (sometimes they block).
func _warn_fighters() -> void:
	for f in get_tree().get_nodes_in_group("fighters"):
		if f.has_method("notice_attack"):
			f.notice_attack(_player)


# --- Blocking ----------------------------------------------------------------------------------

## A hit landed on you. Returns the damage left after blocking.
func absorb(hit: Hit) -> float:
	if not is_blocking or not _in_front(hit.source):
		return hit.damage
	PlayerStats.use_energy(BLOCK_ENERGY_PER_HIT)
	if PlayerStats.energy <= 0.0:
		_guard_broken = GUARD_BREAK_TIME
		_player.get_node("HUD").notify("Guard broken")
	return hit.damage * (1.0 - BLOCK_REDUCTION)


func _in_front(source: Node) -> bool:
	if not source is Node3D:
		return false
	var to := (source as Node3D).global_position - _player.global_position
	to.y = 0.0
	var forward := -_player.global_basis.z
	return forward.dot(to.normalized()) > 0.3


## The guard goes up while you block.
func _pose_arms(_delta: float) -> void:
	_arms.set_blocking(is_blocking)


# --- What's in your hand -----------------------------------------------------------------------

func _make_sword() -> Node3D:
	var sword := Node3D.new()
	sword.name = "Held"
	# Held in the fist (see FirstPersonArms._grip): the blade goes out past the thumb.
	sword.scale = Vector3.ONE * 0.6
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.68, 0.68, 0.66)
	steel.metallic = 0.3
	steel.roughness = 0.55
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.3, 0.2, 0.12)
	for part: Array in [
		[Vector3(0.04, 0.75, 0.012), Vector3(0, 0.45, 0), steel],  # blade
		[Vector3(0.2, 0.03, 0.04), Vector3(0, 0.07, 0), steel],  # guard
		[Vector3(0.035, 0.13, 0.035), Vector3(0, -0.02, 0), leather],  # grip
	]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		m.mesh = box
		m.position = part[1]
		m.material_override = part[2]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sword.add_child(m)
	return sword


## A beat-up revolver in the fist. Its barrel is -Z; _process keeps it pointing where you look.
func _make_revolver() -> Node3D:
	var gun := Node3D.new()
	gun.name = "Held"
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.22, 0.22, 0.24)
	metal.metallic = 0.5
	metal.roughness = 0.45
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.4, 0.25, 0.12)
	for part: Array in [
		[Vector3(0.026, 0.026, 0.18), Vector3(0, 0.035, -0.13), metal],  # barrel
		[Vector3(0.05, 0.05, 0.07), Vector3(0, 0.03, -0.02), metal],  # cylinder
		[Vector3(0.032, 0.1, 0.045), Vector3(0, -0.035, 0.02), wood],  # grip
	]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		m.mesh = box
		m.position = part[1]
		m.material_override = part[2]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gun.add_child(m)
	return gun


func _make_hand_flame() -> Node3D:
	var flame := Node3D.new()
	flame.name = "Held"
	flame.position = Vector3(0.0, 0.0, 0.05)
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.018
	s.height = 0.036
	m.mesh = s
	m.material_override = Fireball.fire_material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.add_child(m)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 0.25
	light.omni_range = 0.8
	flame.add_child(light)
	return flame
