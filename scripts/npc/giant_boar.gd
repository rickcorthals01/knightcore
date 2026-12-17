class_name GiantBoar
extends NPC
## The giant boar, the Boar Hunt's boss (GDD §36.3). It scrapes the ground and charges in a straight line.
## Its hide is thick, until it has run into one of the Stone Meadow's stones: then it's dizzy and your hits
## do full damage. Each stone breaks once; with none left it gets tired after a charge instead.

signal stone_broken

enum Mode { GROW, WALK, SCRAPE, CHARGE, DIZZY, TIRED }

## What your hits do while it isn't dizzy or tired.
const THICK := 0.25
const GROW_TIME := 2.4
const SCRAPE_TIME := 1.1
const CHARGE_TIME := 3.6
const CHARGE_SPEED := 16.0
const DIZZY_TIME := 7.0
const TIRED_TIME := 4.5
## A charge that hit nothing: it only turns round.
const TURN_TIME := 0.9
const CHARGE_FROM := 32.0
const PUSH := 15.0
const SMALL := 0.42  # how big it is when it runs in

var mode := Mode.GROW
var _t := GROW_TIME
var _dir := Vector3.FORWARD
var _speed := 0.0
var _has_hit := false
var _time := 0.0
var _dizzy_stars: Node3D
var _full := Vector3.ONE


static func make() -> GiantBoar:
	var n := GiantBoar.new()
	n.creature = "giant_boar"
	n.npc_id = "giant_boar"
	n.name = "GiantBoar"
	n.display_name = Forms.STATS["giant_boar"].name
	n.team = "hostile"
	n.can_die = true
	n.aggressive = true
	return n


func _ready() -> void:
	super()
	var shape := CapsuleShape3D.new()  # lying down, as long as its body
	shape.radius = 1.25
	shape.height = 5.4
	_collision.shape = shape
	_collision.rotation.x = PI * 0.5
	_collision.position = Vector3(0, 1.35, -0.3)
	_full = _form_node.scale
	_form_node.scale = _full * SMALL
	_dizzy_stars = Node3D.new()
	_dizzy_stars.name = "Stars"
	_dizzy_stars.visible = false
	add_child(_dizzy_stars)
	var k := OrcKit.new(_dizzy_stars, "Star")
	for i in 5:
		var d := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 1.3
		k.ball(d, Vector3.ONE * 0.2, "star", 6, 4)
	k.done({"star": OrcKit.glow(Color(1.0, 0.85, 0.3), 2.0)})
	_dizzy_stars.position = Vector3(0, 4.6, -2.0)


## Dizzy or out of breath: now you can hurt it.
func is_open() -> bool:
	return mode in [Mode.DIZZY, Mode.TIRED]


## The stones that still stand.
static func stones(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("meadow_stones").filter(func(s: Node) -> bool: return (s as Node3D).visible)


static func set_stone(stone: Node3D, whole: bool) -> void:
	stone.visible = whole
	for c: CollisionShape3D in stone.find_children("*", "CollisionShape3D", true, false):
		c.set_deferred("disabled", not whole)


## All of them back (you went down, or left).
static func mend_stones(tree: SceneTree) -> void:
	for s: Node3D in tree.get_nodes_in_group("meadow_stones"):
		if not s.visible:
			set_stone(s, true)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return  # (the quest takes it from here)
	_time += delta
	_t -= delta
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or bool(player.get("is_dead")):
		_move(Vector3.ZERO, delta)
		return
	var to := player.global_position - global_position
	to.y = 0.0
	_dizzy_stars.visible = mode == Mode.DIZZY
	_dizzy_stars.rotation.y += delta * 4.0
	_form_node.rotation = Vector3.ZERO
	_form_node.position = Vector3.ZERO
	match mode:
		Mode.GROW:
			var size := lerpf(1.0, SMALL, smoothstep(0.2, GROW_TIME - 0.6, _t))
			_form_node.scale = _full * size * (1.0 + 0.04 * sin(_time * 30.0) * float(size < 1.0))
			_face(player.global_position, delta)
			_move(Vector3.ZERO, delta)
			if _t <= 0.0:
				_form_node.scale = _full
				_start(Mode.WALK, 0.6)
		Mode.WALK:
			var ahead := to.normalized()
			_check_stuck(delta)
			if _detour_time > 0.0:
				ahead = (ahead + ahead.cross(Vector3.UP) * _detour_side * 1.5).normalized()
			_bob(6.0, 0.05)
			_move(ahead * (run_speed if to.length() > CHARGE_FROM else 1.5), delta)
			_face(player.global_position, delta)
			if _t <= 0.0 and to.length() <= CHARGE_FROM:
				_start(Mode.SCRAPE, SCRAPE_TIME)
		Mode.SCRAPE:
			# Head down, scraping the ground. The last moment it doesn't turn any more: step aside.
			_form_node.rotation.x = -0.14 * smoothstep(0.0, 0.3, SCRAPE_TIME - _t)
			_form_node.position.z = 0.22 * sin(_time * 14.0)
			_move(Vector3.ZERO, delta)
			if _t > 0.3:
				_face(player.global_position, delta)
			if _t <= 0.0:
				_dir = -global_basis.z
				_dir.y = 0.0
				_dir = _dir.normalized()
				_speed = 6.0
				_has_hit = false
				add_collision_exception_with(player)  # it runs you over instead of stopping against you
				_start(Mode.CHARGE, CHARGE_TIME)
		Mode.CHARGE:
			_charge(player, to, delta)
		Mode.DIZZY, Mode.TIRED:
			if mode == Mode.DIZZY:
				_form_node.rotation.z = 0.08 * sin(_time * 5.0)
			else:
				_bob(9.0, 0.06)
			_move(Vector3.ZERO, delta, 5.0)
			if _t <= 0.0:
				_start(Mode.WALK, 0.6)


func _start(m: Mode, seconds: float) -> void:
	if mode == Mode.CHARGE:
		var player := get_tree().get_first_node_in_group("player")
		if player:
			remove_collision_exception_with(player)
	mode = m
	_t = seconds


func _bob(pace: float, much: float) -> void:
	_form_node.position.y = absf(sin(_time * pace)) * much
	_form_node.rotation.x = sin(_time * pace) * much * 0.4


func _charge(player: Node3D, to: Vector3, delta: float) -> void:
	_speed = minf(CHARGE_SPEED, _speed + 20.0 * delta)
	velocity.x = _dir.x * _speed
	velocity.z = _dir.z * _speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	_form_node.position.y = absf(sin(_time * 11.0)) * 0.3
	_form_node.rotation.x = sin(_time * 11.0) * 0.07
	move_and_slide()
	# You: in front of it, or beside its head.
	var along := to.dot(_dir)
	var beside := absf(to.dot(_dir.cross(Vector3.UP)))
	if not _has_hit and along > -2.0 and along < 4.4 and beside < 1.9 and absf(player.global_position.y - global_position.y) < 3.0:
		_has_hit = true
		player.call("take_hit", Hit.make(attack_damage, _dir * PUSH + Vector3.UP * 5.0, self, "enemy"))
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if absf(c.get_normal().y) > 0.6:
			continue
		var stone := _stone_of(c.get_collider())
		if stone:
			_crash(stone)
			return
		if c.get_normal().dot(_dir) < -0.6:  # a tree, or the edge of the land
			velocity = -_dir * 4.0
			_after_charge()
			return
	if _t <= 0.0 or along < -15.0:
		_after_charge()


func _after_charge() -> void:
	var none := stones(get_tree()).is_empty()
	_start(Mode.TIRED if none else Mode.WALK, TIRED_TIME if none else TURN_TIME)


func _stone_of(what: Object) -> Node3D:
	for s: Node3D in stones(get_tree()):
		if what is Node and s.is_ancestor_of(what):
			return s
	return null


func _crash(stone: Node3D) -> void:
	set_stone(stone, false)
	velocity = -_dir * 3.0
	_start(Mode.DIZZY, DIZZY_TIME)
	for i in 3:
		PotionShop.puff(get_parent(), stone.global_position + Vector3(0, 0.8 + i * 1.3, 0), Color(0.75, 0.73, 0.66))
	_rubble(stone)
	stone_broken.emit()


## What's left of a stone: lumps that fly and lie about for a while.
func _rubble(stone: Node3D) -> void:
	for i in 9:
		var bit := Node3D.new()
		bit.name = "StoneBit"
		get_parent().add_child(bit)
		var k := OrcKit.new(bit, "Bit")
		k.stone(Vector3.ZERO, Vector3(0.8, 0.6, 0.7) * (0.6 + 0.18 * (i % 5)), i * 0.8)
		k.done()
		bit.global_position = stone.global_position + Vector3(0, 0.6 + (i % 4) * 0.9, 0)
		var out := _dir.rotated(Vector3.UP, (i - 4) * 0.42) * (2.0 + (i % 3) * 1.6)
		var end := stone.global_position + out + Vector3(0, 0.15, 0)
		var t := bit.create_tween()
		t.tween_property(bit, "global_position:x", end.x, 0.55)
		t.parallel().tween_property(bit, "global_position:z", end.z, 0.55)
		t.parallel().tween_property(bit, "global_position:y", end.y, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(bit, "rotation", Vector3(i, i * 2.0, i * 0.5), 0.55)
		t.tween_interval(25.0)
		t.tween_callback(bit.queue_free)


# --- Nothing but hits works on it ------------------------------------------------------------------------

func take_hit(hit: Hit) -> void:
	if state == State.DEAD or mode == Mode.GROW:
		return
	if hit.source and hit.source.is_in_group("player"):
		NPC.marked = self
	health = maxf(0.0, health - hit.damage * (1.0 if is_open() else THICK))
	_flash_hud_bar(hit)
	if health <= 0.0:
		_by_you = true  # (also when a minion did the last bit)
		knock_down(Vector3.ZERO)


func can_be_frenzied() -> bool:
	return false


func petrify(_seconds: float) -> void:
	pass


func stagger() -> void:
	pass


func notice_attack(_attacker: Node3D) -> void:
	pass


func calm_down() -> void:
	pass
