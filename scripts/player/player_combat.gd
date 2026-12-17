class_name PlayerCombat
extends Node
## Your fighting: fists, sword, Fireball, the revolver (magic bullets), and blocking. A child of the player.
## Left click attacks with what's in your hand. Hold right click to block. Q switches; held down, it opens the weapon wheel. Attacking while you block
## ends the block (GDD §40.9).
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

## The Witch's sacrificial blade (Phase 28): killing someone with it charges it, for blood magic.
const BLADE_DAMAGE := 30.0
const BLADE_ENERGY := 8.0
const BLADE_REACH := 2.0
const BLADE_COOLDOWN := 0.5

const FIREBALL_DAMAGE := 35.0
const FIREBALL_MANA := 35.0
const FIREBALL_COOLDOWN := 0.6

## The revolver fires magic bullets (beat 11): no ammo, each shot costs Mana.
const GUN_DAMAGE := 15.0
const GUN_MANA := 25.0  # a Knight (150 Mana) gets about 6 shots
const GUN_RANGE := 80.0
const GUN_COOLDOWN := 0.3
const GUN_PUSH := 1.5
const BULLET_COLOR := Color(0.55, 0.75, 1.0)

## Blocking stops this much of a hit from the front, and each blocked hit costs Energy. Anyone can
## put their fists up (weak); a Knight blocks with his sword (Phase 23).
const BLOCK_REDUCTION := 0.5
## A heavy attack goes through fists; a sword holds, for three times the Energy (GDD §40.5).
const HEAVY_BLOCK_REDUCTION := 0.2
const HEAVY_BLOCK_COST := 3.0
const BLOCK_ENERGY_PER_HIT := 10.0
const SWORD_BLOCK_REDUCTION := 0.9
const SWORD_BLOCK_ENERGY_PER_HIT := 6.0
## Parry (Knight, learned from EnergyKnight): block this soon before a hit lands. No damage, no
## Energy, and the attacker staggers.
const PARRY_WINDOW := 0.25
## Dodge (Knight): Left Alt plus a direction. A quick hop, and nothing hits you for a moment.
const DODGE_ENERGY := 15.0
const DODGE_SPEED := 9.0
const DODGE_TIME := 0.22
const DODGE_SAFE_TIME := 0.35
const DODGE_COOLDOWN := 0.6
## Heavy blow (Knight): hold left click this long, let go: double damage. Sometimes knocks them
## down (hidden from the player: no text anywhere says so).
const HEAVY_HOLD := 0.45
## Held this long, the sword goes back over your shoulder (a quick click never gets that far).
const DRAW_AFTER := 0.15
const HEAVY_ENERGY := 20.0
const HEAVY_MULTIPLIER := 2.0
static var heavy_knockdown_chance: float = 0.2
## Out of Energy while blocking: your guard breaks for this long.
const GUARD_BREAK_TIME := 1.2
## The tiny stop when you hit: a punch, a sword, and a heavy blow or a knockout.
const STOP := {"fist": 0.05, "sword": 0.08, "blade": 0.08, "gun": 0.03}
const BIG_STOP := 0.12
## Testing: every weapon, spell and Knight move at once, whatever your class (F1 and the fight room). Nothing is
## learned or saved.
static var all_moves := false
## You move slower while blocking.
const BLOCK_MOVE_MULTIPLIER := 0.5
## How long a punch takes to land, and to pull back.
const PUNCH_WINDUP := 0.1
const PUNCH_RECOVER := 0.2
const SLASH_WINDUP := 0.16
const SLASH_RECOVER := 0.25

const WEAPON_NAMES := {"fists": "Fists", "sword": "Sword", "fireball": "Fireball", "gun": "Revolver",
	"teleport": "Teleport", "divination": "Divination", "flames": "Fire Stream", "transfigure": "Transfigure",
	"blade": "Sacrificial Blade", "frenzy": "Frenzy", "summon": "Summon Spider",
	"blink": "Blink", "lightning": "Lightning", "mind_control": "Mind Control"}
## The Wizard's spells (Phase 26): the flag Archibald's lesson sets -> the spell.
const SPELL_FLAGS := {"spell_teleport": "teleport", "spell_divination": "divination", "spell_flames": "flames", "spell_transfigure": "transfigure", "spell_frenzy": "frenzy", "spell_summon": "summon",
		"spell_blink": "blink", "spell_lightning": "lightning", "spell_mind_control": "mind_control"}
## The spell book's cycle (Q) holds this many.
const CYCLE_SIZE := 4

var weapon: String = "fists"
## Wizard spells (Phase 26).
var spells: WizardSpells
var is_blocking: bool = false
var is_attacking: bool = false

var _player: CharacterBody3D
var _camera: Camera3D
var _arms: FirstPersonArms
var _held: Node3D
## The weapon item it shows (you can put on another one).
var _held_item: String = ""
var _cooldown: float = 0.0
var _guard_broken: float = 0.0
var _left_next: bool = false
## The revolver's kick (radians, muzzle up) after a shot.
var _kick: float = 0.0
## The block button is down; and you attacked out of that block, so your guard stays down until the attack is over.
var _block_held: bool = false
var _left_block: bool = false
## Your next swing comes out of a block: from the left, where the block holds the blade.
var _from_block: bool = false
var _guard_down: float = 0.0
## After such an attack, your guard comes back this much later than you could attack again (so quick clicks don't flap it).
const GUARD_BACK := 0.15
## When the guard went up (msec), for parries.
var _block_started: int = -100000
var _dodge_time: float = 0.0
var _dodge_safe: float = 0.0
var _dodge_cooldown: float = 0.0
var _dodge_dir := Vector3.ZERO
## Who you already dodged this hop (each counts once).
var _dodged_from: Array = []
## Holding left click (a heavy blow winds up while you hold it).
var _charging: bool = false
var _charge: float = 0.0

## Lessons listen to these (EnergyKnight's drills against Pym).
signal blocked(source: Node)
signal parried(source: Node)
signal dodged(attacker: Node)
signal heavy_landed(target: Node)
## The sacrificial blade killed someone: it's charged.
signal blade_charged(victim: NPC)
## A corrupted blade turned someone into their true form.
signal corrupted(victim: NPC)
const CORRUPT_TIME := 30.0
const CORRUPT_TIME_PER_POINT := 2.0
const CORRUPT_TIME_MAX := 120.0


func setup(player: CharacterBody3D, camera: Camera3D, arms: FirstPersonArms) -> void:
	_player = player
	_camera = camera
	_arms = arms
	spells = WizardSpells.new()
	spells.name = "Spells"
	spells.combat = self
	add_child(spells)


## What you can fight with right now: fists always, the weapon you wear, Fireball once learned.
func available_weapons() -> Array[String]:
	if all_moves:
		var every: Array[String] = []
		every.assign(WEAPON_NAMES.keys())
		return every
	var out: Array[String] = ["fists"]
	if Equipment.get_equipped(ItemData.Slot.WEAPON) != null:
		out.append("sword")
	if Inventory.has("sacrificial_blade") and GameState.player_class == GameState.PlayerClass.WITCH:
		out.append("blade")
	if GameState.get_flag("spell_fireball"):
		out.append("fireball")
	if Inventory.has("revolver") and GameState.get_flag("spell_magic_bullets"):
		out.append("gun")
	for f: String in SPELL_FLAGS:
		if GameState.get_flag(f):
			out.append(SPELL_FLAGS[f])
	return out


## The spell book's cycle: what Q goes through (up to 4). Until you've set it in the book, it's the
## first 4 things you know.
func cycle() -> Array[String]:
	var known := available_weapons()
	if all_moves:
		return known
	var out: Array[String] = []
	if GameState.flags.has("loadout"):
		for w: String in GameState.get_flag("loadout", []):
			if w in known and not w in out:
				out.append(w)
	else:
		out = known.slice(0, CYCLE_SIZE)
	if out.is_empty():
		out.append(known[0])
	return out


## Puts the cycle (from the spell book): up to 4, in order.
func set_cycle(list: Array) -> void:
	var out: Array = []
	for w: String in list:
		if w != "" and not w in out and out.size() < CYCLE_SIZE:
			out.append(w)
	GameState.set_flag("loadout", out)
	if not weapon in cycle():
		set_weapon(cycle()[0])


## Something new learned (a spell): into the cycle if there's room.
func learned(w: String) -> void:
	if GameState.flags.has("loadout"):
		var list: Array = GameState.get_flag("loadout", []).duplicate()
		if not w in list and list.size() < CYCLE_SIZE:
			list.append(w)
			GameState.set_flag("loadout", list)


func switch_weapon() -> void:
	var list := cycle()
	set_weapon(list[(list.find(weapon) + 1) % list.size()])
	_player.get_node("HUD").notify(weapon_name(weapon))


static func weapon_name(w: String) -> String:
	var worn := Equipment.get_equipped(ItemData.Slot.WEAPON)
	return worn.display_name if w == "sword" and worn and worn.weapon_damage > 0.0 else WEAPON_NAMES.get(w, w)


## The worn weapon's own number, or a plain sword's.
static func _worn(what: String, plain: float) -> float:
	var worn := Equipment.get_equipped(ItemData.Slot.WEAPON)
	var own: float = worn.get(what) if worn else 0.0
	return own if own > 0.0 else plain


func set_weapon(w: String) -> void:
	weapon = w if w in available_weapons() else "fists"
	_from_block = false
	if _held:
		_held.queue_free()
		_held = null
	match weapon:
		"sword":
			_held_item = Equipment.slots.get(ItemData.Slot.WEAPON, "")
			_held = _make_tusk() if _held_item == "giant_boar_tusk" else _make_sword()
		"blade":
			_held = _make_blade()
		"fireball":
			_held = _make_hand_flame()
		"gun":
			_held = _make_revolver()
		"flames":
			_held = _make_hand_flame()
	if _held:
		_arms.right_hand.add_child(_held)
	_arms.guard = {"fists": "fist_guard", "gun": "fist_guard", "blade": "fist_guard", "sword": "sword_guard"}.get(weapon, "cast_guard")


func _can_fight() -> bool:
	return not Player.is_boar() and _player.is_mouse_captured() and not UIManager.is_menu_open() and not _player.is_using_item and _player.car == null \
		and not _player.is_dead and not Sleeping.is_sleeping()


func _unhandled_input(event: InputEvent) -> void:
	if not _can_fight():
		return
	if event.is_action_pressed("flip_bird"):
		flip_bird()
		return
	if event.is_action_pressed("attack"):
		if weapon == "flames":
			_leave_block()
			spells.start_flames()
			get_viewport().set_input_as_handled()
			return
		if weapon == "divination":
			_leave_block()
			spells.start_divining()
			get_viewport().set_input_as_handled()
			return
		if can_heavy():
			_leave_block()
			_charging = true  # let go to swing; held long enough, it's a heavy blow
			_charge = 0.0
		else:
			attack()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("attack") and weapon == "flames":
		spells.stop_flames()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("attack") and weapon == "divination":
		spells.stop_divining()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("attack") and _charging:
		_charging = false
		if _charge >= HEAVY_HOLD:
			heavy_attack()
		else:
			attack()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dodge"):
		dodge()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("switch_weapon"):
		_switch_held = 0.0  # a tap: the next one; held: the wheel (_update_wheel)
		get_viewport().set_input_as_handled()


## The weapon wheel: how long the switch button is down (-1: it isn't), and when the wheel opens.
const WHEEL_HOLD := 0.2
var _switch_held: float = -1.0
var _wheel: WeaponWheel


func is_wheel_open() -> bool:
	return _wheel != null and _wheel.visible


func _update_wheel(delta: float) -> void:
	if _switch_held < 0.0:
		return
	if not _can_fight():
		_switch_held = -1.0
		if is_wheel_open():
			_wheel.close()
		return
	if not Input.is_action_pressed("switch_weapon"):
		_switch_held = -1.0
		if is_wheel_open():
			var w := _wheel.close()
			if w != weapon:
				set_weapon(w)
		else:
			switch_weapon()
		return
	_switch_held += delta
	if _switch_held >= WHEEL_HOLD and not is_wheel_open():
		if _wheel == null:
			_wheel = WeaponWheel.new()
			_player.get_node("HUD").add_child(_wheel)
		_charging = false
		_wheel.open(cycle(), weapon)
	elif is_wheel_open():
		var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if stick.length() > 0.4:
			_wheel.aim(stick * WeaponWheel.AIM_MAX)


## While the wheel is open, the mouse moves over it (your view stays still), and you don't attack.
func _input(event: InputEvent) -> void:
	if not is_wheel_open():
		return
	if event is InputEventMouseMotion:
		_wheel.move((event as InputEventMouseMotion).relative)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack"):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_update_wheel(delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	_guard_broken = maxf(0.0, _guard_broken - delta)
	if not weapon in cycle():
		set_weapon(cycle()[0])  # Took the sword off, or it left the cycle.
	elif weapon == "sword" and _held_item != Equipment.slots.get(ItemData.Slot.WEAPON, ""):
		set_weapon("sword")
	_dodge_time = maxf(0.0, _dodge_time - delta)
	_dodge_safe = maxf(0.0, _dodge_safe - delta)
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if _charging:
		_charge += delta
	var was_blocking := is_blocking
	_guard_down = maxf(0.0, _guard_down - delta)
	var held := Input.is_action_pressed("block")
	if held and not _block_held:  # pressed again: a real new block, and no heavy blow any more
		_left_block = false
		_charging = false
	_block_held = held
	is_blocking = held and _can_fight() and not is_attacking and not _out_of_block() \
		and _guard_broken <= 0.0 and PlayerStats.energy > 0.0
	if is_blocking and not was_blocking and not _left_block:  # (no parry from a guard that only comes back up)
		_block_started = Time.get_ticks_msec()
	_pose_arms(delta)
	# The revolver points where you look, wherever your hand is (plus its kick).
	if weapon == "gun" and _held:
		_held.global_basis = _camera.global_basis * Basis(Vector3.RIGHT, _kick)


func move_multiplier() -> float:
	return BLOCK_MOVE_MULTIPLIER if is_blocking else 1.0


## You attacked out of your block, and that attack isn't over yet.
func _out_of_block() -> bool:
	return _left_block and (_guard_down > 0.0 or _charging or spells.flaming or spells.divining)


## Attacking ends your block at once. Still holding the button afterwards? Then your guard comes back.
func _leave_block() -> void:
	if is_blocking:
		_left_block = true
		_from_block = true
		is_blocking = false
		_arms.set_blocking(false)


func _begin_attack(cooldown: float) -> void:
	_cooldown = cooldown
	_leave_block()
	_guard_down = cooldown + GUARD_BACK


# --- Attacking ---------------------------------------------------------------------------------

## G: your opinion of whatever is in front of you. Just for show.
func flip_bird() -> void:
	if is_attacking or is_blocking or _arms.is_busy():
		return
	is_attacking = true
	if _held:
		_held.visible = false
	_arms.act("bird", 1.75)
	await get_tree().create_timer(1.75, false).timeout
	if is_instance_valid(_held):
		_held.visible = true
	is_attacking = false


func attack() -> void:
	if _cooldown > 0.0 or is_attacking:
		return
	match weapon:
		"fists":
			if PlayerStats.energy < FIST_ENERGY:
				_player.get_node("HUD").notify("No Energy")
				return
			PlayerStats.use_energy(FIST_ENERGY)
			_begin_attack(FIST_COOLDOWN)
			_warn_fighters()
			await _punch()
		"sword":
			if PlayerStats.energy < SWORD_ENERGY:
				_player.get_node("HUD").notify("No Energy")
				return
			PlayerStats.use_energy(SWORD_ENERGY)
			_begin_attack(_worn("weapon_cooldown", SWORD_COOLDOWN))
			_warn_fighters()
			await _swing()
		"blade":
			if PlayerStats.energy < BLADE_ENERGY:
				_player.get_node("HUD").notify("No Energy")
				return
			PlayerStats.use_energy(BLADE_ENERGY)
			_begin_attack(BLADE_COOLDOWN)
			_warn_fighters()
			await _stab()
		"fireball":
			if not PlayerStats.use_mana(FIREBALL_MANA):
				_player.get_node("HUD").notify("No Mana")
				return
			_begin_attack(FIREBALL_COOLDOWN)
			await _cast_fireball()
		"teleport", "divination", "transfigure", "frenzy", "summon", "blink", "lightning", "mind_control":
			_begin_attack(0.4)
			_arms.act("cast", 0.6)
			spells.cast(weapon)
		"gun":
			if not PlayerStats.use_mana(GUN_MANA):
				_player.get_node("HUD").notify("No Mana")
				return
			_begin_attack(GUN_COOLDOWN)
			_warn_fighters()
			await _shoot()


func _punch() -> void:
	is_attacking = true
	var clip := "fist_left" if _left_next else "fist_right"
	_left_next = not _left_next
	Sfx.play("fist_swing")
	await _arms.strike(clip, PUNCH_WINDUP, PUNCH_RECOVER)
	_melee_hit(FIST_REACH, FIST_DAMAGE, FIST_PUSH, "fist")
	await get_tree().create_timer(PUNCH_RECOVER * 0.9, false).timeout
	is_attacking = false


## Two-handed swings, from the right and from the left in turn.
var _swing_left := false


func _swing() -> void:
	is_attacking = true
	_swing_left = _swing_left or _from_block
	_from_block = false
	var clip := "sword_left" if _swing_left else "sword_right"
	_swing_left = not _swing_left
	Sfx.play("sword_swing")
	await _arms.strike(clip, SLASH_WINDUP * _worn("weapon_cooldown", SWORD_COOLDOWN) / SWORD_COOLDOWN, SLASH_RECOVER)
	_melee_hit(_worn("weapon_reach", SWORD_REACH), _worn("weapon_damage", SWORD_DAMAGE), _worn("weapon_push", SWORD_PUSH), "sword")
	await get_tree().create_timer(SLASH_RECOVER * 0.9, false).timeout
	is_attacking = false


## The sacrificial blade. A kill charges it (once; a corpse doesn't count twice).
## People always count; spiders and other creatures only after Esmerelda's Frenzy quest.
func _stab() -> void:
	is_attacking = true
	Sfx.play("sword_swing", Vector3.INF, 1.2)
	await _arms.strike("slash", SLASH_WINDUP * 0.7, SLASH_RECOVER)
	var victim := find_melee_target(BLADE_REACH) as NPC
	var alive := victim != null and victim.state != NPC.State.DEAD and victim.can_be_sacrificed()
	if alive and not victim.is_down() and GameState.get_flag("blade_corrupted"):
		GameState.flags.erase("blade_corrupted")
		victim.corrupt(minf(CORRUPT_TIME_MAX, CORRUPT_TIME + CORRUPT_TIME_PER_POINT * PlayerStats.get_stat("corruption")))
		corrupted.emit(victim)
		await get_tree().create_timer(SLASH_RECOVER * 0.9, false).timeout
		is_attacking = false
		return
	var prey: bool = victim != null and victim.state != NPC.State.DEAD and victim.is_prey() and GameState.get_flag("wf_done") \
		and not GameState.get_flag("blade_corrupted")  # (a corrupted blade stays that way)
	var corrupt_blood: bool = alive and victim.frenzied_blood and GameState.get_flag("spell_corruption")
	_melee_hit(BLADE_REACH, BLADE_DAMAGE, 1.5, "blade")
	if (alive or prey) and is_instance_valid(victim) and victim.state == NPC.State.DEAD:
		GameState.set_flag("blade_corrupted" if corrupt_blood else "blade_charged")
		_player.get_node("HUD").notify("Blade corrupted" if corrupt_blood else "Blade charged")
		blade_charged.emit(victim)
	await get_tree().create_timer(SLASH_RECOVER * 0.9, false).timeout
	is_attacking = false


## A quick right-hand push that throws the Fireball.
func _cast_fireball() -> void:
	is_attacking = true
	await _arms.strike("cast", PUNCH_WINDUP, PUNCH_RECOVER)
	Sfx.play("fireball_cast")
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
	Sfx.play("revolver")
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
			var hit := Hit.make(GUN_DAMAGE * PlayerStats.spell_damage_multiplier * PlayerStats.gun_damage_multiplier, dir * GUN_PUSH, _player, "gun")
			hit.nonlethal = target is NPC and (target as NPC).sparring
			target.call("take_hit", hit)
			_feel(hit, target as Node)
		if target == null or not target.has_method("take_hit") or target is Car:
			Walls.strike(_player, from, dir, GUN_RANGE, "gun")
	var muzzle := _held.to_global(Vector3(0, 0.035, -0.23)) if _held else from + dir * 0.5
	_streak(muzzle, end)
	var kick := create_tween()
	kick.tween_property(self, "_kick", 0.35, 0.04)
	kick.tween_property(self, "_kick", 0.0, 0.16)
	await get_tree().create_timer(GUN_COOLDOWN * 0.6, false).timeout
	is_attacking = false


## The bullet's streak and a flash where it landed (a few frames).
func _streak(from: Vector3, to: Vector3) -> void:
	_streak_color(from, to, BULLET_COLOR)


func _streak_color(from: Vector3, to: Vector3, color: Color) -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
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
func _melee_hit(reach: float, base_damage: float, push: float, kind: String, knockdown: bool = false, heavy: bool = false) -> Node:
	var target := find_melee_target(reach)
	if target == null or target is Car:
		_hit_wall(reach, kind, heavy)
	if target == null:
		return null
	var forward := -_camera.global_basis.z
	forward.y = 0.0
	var hit := Hit.make(base_damage * PlayerStats.melee_damage_multiplier, forward.normalized() * push + Vector3.UP * 0.5, _player, kind)
	var sparring_partner := target is NPC and (target as NPC).sparring
	hit.nonlethal = sparring_partner
	hit.knockdown = knockdown
	hit.heavy = heavy
	target.call("take_hit", hit)
	_feel(hit, target)
	return target


## Nobody there: whatever is in front answers instead (GDD §43.1).
func _hit_wall(reach: float, kind: String, heavy: bool) -> void:
	var what := "fist" if kind == "fist" else "sword"
	var side := (-1.0 if _left_next else 1.0) if what == "fist" else (1.0 if _swing_left else -1.0)
	var type := Walls.strike(_player, _camera.global_position, -_camera.global_basis.z, reach, what, heavy, side)
	if type == "" and find_melee_target(reach) is Car:  # just past its corner
		type = Walls.strike(_player, _camera.global_position, -_camera.global_basis.z, reach + 1.0, what, heavy, side)
	if type == "":
		return
	if type in Walls.HARD:
		_arms.bounce()
	_player.call("nudge", side * (1.3 if heavy else 0.5))


## What you feel and hear when you hit something (GDD §40.2): a tiny stop, a nudge, a thud. Against a guard
## your hand bounces back.
func _feel(hit: Hit, target: Node) -> void:
	var n := target as NPC
	var at := _camera.global_position - _camera.global_basis.z * 1.2
	var side := (-1.0 if _left_next else 1.0) if hit.kind == "fist" else (1.0 if _swing_left else -1.0)
	if hit.blocked:
		Sfx.play("sword_block" if hit.kind != "fist" else "fist_block", at)
		Fights.sparks(_player.get_parent(), at)
		_arms.bounce()
		_player.call("nudge", -side * 0.5)
		return
	var big := hit.heavy or hit.finisher or hit.broke_guard or (n != null and n.is_down())
	var stop: float = BIG_STOP if big else STOP.get(hit.kind, 0.05)
	_arms.freeze(stop)
	if n and is_instance_valid(n):
		n.freeze(stop)
	_player.call("nudge", side * (1.6 if big else 1.0))
	if target is Car:
		return  # it sounds like metal already (_hit_wall)
	if n and n.is_down():
		Sfx.play("knockout", at, 1.0, -4.0)
	HitSound.play(target, hit.kind in ["sword", "blade"], at, big)
	if hit.finisher:
		_give_back()


## Hitting someone who sees stars gives you back Energy, or Mana for a Wizard or a Witch.
func _give_back() -> void:
	if GameState.player_class in [GameState.PlayerClass.WIZARD, GameState.PlayerClass.WITCH]:
		PlayerStats.mana = minf(PlayerStats.max_mana, PlayerStats.mana + Fights.BACK_MANA)
	else:
		PlayerStats.energy = minf(PlayerStats.max_energy, PlayerStats.energy + Fights.BACK_ENERGY)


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

## A hit landed on you. Returns the damage left after dodging, parrying or blocking.
func absorb(hit: Hit) -> float:
	if _dodge_safe > 0.0 and hit.source != _player:
		if not hit.source in _dodged_from:
			_dodged_from.append(hit.source)
			dodged.emit(hit.source)
		return 0.0
	if not is_blocking or not _in_front(hit.source):
		return hit.damage
	if knows("parry") and not hit.ranged and Time.get_ticks_msec() - _block_started <= int(PARRY_WINDOW * 1000.0):
		if hit.source and hit.source.has_method("stagger"):
			hit.source.call("stagger")
		parried.emit(hit.source)
		Sfx.play("parry")
		_arms.freeze(0.08)
		if hit.source is NPC:
			(hit.source as NPC).freeze(0.12)
		Fights.sparks(_player.get_parent(), _camera.global_position - _camera.global_basis.z * 0.9)
		return 0.0
	var sword := weapon == "sword"
	var price := (SWORD_BLOCK_ENERGY_PER_HIT if sword else BLOCK_ENERGY_PER_HIT) * (HEAVY_BLOCK_COST if hit.heavy else 1.0)
	if not PlayerStats.use_energy(price):
		PlayerStats.energy = 0.0
	hit.blocked = true
	Sfx.play("sword_block" if sword else "fist_block")
	blocked.emit(hit.source)
	if PlayerStats.energy <= 0.0:
		_guard_broken = GUARD_BREAK_TIME
		Sfx.play("guard_break")
		_player.get_node("HUD").notify("Guard broken")
	return hit.damage * (1.0 - (SWORD_BLOCK_REDUCTION if sword else (HEAVY_BLOCK_REDUCTION if hit.heavy else BLOCK_REDUCTION)))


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
	_arms.set_charging(_charging and weapon == "sword" and _charge >= DRAW_AFTER and not is_attacking and _can_fight())


# --- What's in your hand -----------------------------------------------------------------------

static func _make_sword() -> Node3D:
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
		[Vector3(0.035, 0.32, 0.035), Vector3(0, -0.105, 0), leather],  # grip, long enough for both hands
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


## The Giant Boar Tusk: held by its root, wrapped in leather.
func _make_tusk() -> Node3D:
	var tusk := Node3D.new()
	tusk.name = "Held"
	tusk.scale = Vector3.ONE * 0.62
	var k := OrcKit.new(tusk, "Tusk")
	k.bent([Vector3(0, -0.1, 0), Vector3(0, 0.22, -0.01), Vector3(0.0, 0.52, -0.08), Vector3(0.0, 0.78, -0.24), Vector3(0.0, 0.94, -0.46)], [0.05, 0.068, 0.06, 0.04, 0.0], "bone", 9)
	k.log_(Vector3(0, -0.12, 0), Vector3(0, 0.1, -0.005), 0.06, "hide", 0.07, 9)
	k.done()
	for m: MeshInstance3D in tusk.get_children():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return tusk


func _make_blade() -> Node3D:
	var blade := _make_sword()
	blade.scale = Vector3(0.6, 0.28, 0.6)
	return blade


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


# --- Knight moves (EnergyKnight's lessons) -------------------------------------------------------

## The move EnergyKnight is teaching you right now (you can use it in the drill before it counts as learned).
var practising: String = ""


## Has a Knight learned this from EnergyKnight? ("parry", "dodge", "heavy")
func knows(lesson: String) -> bool:
	return all_moves or GameState.player_class == GameState.PlayerClass.KNIGHT and (practising == lesson or Training.has_done("energyknight", lesson))


func can_heavy() -> bool:
	return knows("heavy") and weapon in ["fists", "sword"]


## Hold left click, let go: twice the damage, for 20 Energy.
func heavy_attack() -> void:
	if _cooldown > 0.0 or is_attacking:
		return
	if PlayerStats.energy < HEAVY_ENERGY:
		_player.get_node("HUD").notify("No Energy")
		return
	PlayerStats.use_energy(HEAVY_ENERGY)
	_begin_attack(SWORD_COOLDOWN)
	_warn_fighters()
	is_attacking = true
	var sword := weapon == "sword"
	var clip := "sword_heavy" if sword else "fist_right"
	_from_block = false
	if sword:
		_swing_left = true  # it ends on your left, so the next one starts there
	Sfx.play("sword_swing", Vector3.INF, 0.8 if sword else 1.1)
	await _arms.strike(clip, SLASH_WINDUP * 1.5, SLASH_RECOVER * (2.0 if sword else 1.0))
	var target := _melee_hit(_worn("weapon_reach", SWORD_REACH) if sword else FIST_REACH, (_worn("weapon_damage", SWORD_DAMAGE) if sword else FIST_DAMAGE) * HEAVY_MULTIPLIER,
		(_worn("weapon_push", SWORD_PUSH) if sword else FIST_PUSH) * 1.5, weapon if sword else "fist", randf() < heavy_knockdown_chance, true)
	if target:
		heavy_landed.emit(target)
	await get_tree().create_timer(SLASH_RECOVER, false).timeout
	is_attacking = false


## Left Alt plus a direction (none: back). Returns true if you dodged.
func dodge() -> bool:
	if not knows("dodge") or _dodge_cooldown > 0.0 or _dodge_time > 0.0 or not _player.is_on_floor():
		return false
	if PlayerStats.energy < DODGE_ENERGY:
		_player.get_node("HUD").notify("No Energy")
		return false
	PlayerStats.use_energy(DODGE_ENERGY)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input == Vector2.ZERO:
		input = Vector2(0, 1)
	var dir := _player.global_basis * Vector3(input.x, 0, input.y)
	dir.y = 0.0
	_dodge_dir = dir.normalized()
	_dodge_time = DODGE_TIME
	_dodge_safe = DODGE_SAFE_TIME
	_dodge_cooldown = DODGE_COOLDOWN
	_dodged_from.clear()
	# Anyone swinging at you right now: dodged.
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is NPC and (f as NPC).target == _player and (f as NPC).is_winding_up() \
				and (f as NPC).global_position.distance_to(_player.global_position) < 4.0:
			_dodged_from.append(f)
			dodged.emit(f)
	return true


func is_dodging() -> bool:
	return _dodge_time > 0.0


## The hop's speed while dodging (the player uses it instead of walking).
func dodge_velocity() -> Vector3:
	return _dodge_dir * DODGE_SPEED if _dodge_time > 0.0 else Vector3.ZERO
