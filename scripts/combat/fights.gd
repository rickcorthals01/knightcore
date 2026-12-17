class_name Fights
extends RefCounted
## Who may attack you, and when (GDD §40.4). At most two at a time; the others wait their turn. Never two
## swings at the same moment, and nobody swings at your back without a shout.

## An enemy's hit on you does this much of its damage: there are fewer of them, so each one counts.
const HURT := 1.5
const AT_ONCE := 2
## Seconds between two swings landing on you.
const GAP := 0.8
## A turn ends after this long without an attack (he can't reach you).
const TURN_TIME := 5.0
## A swing at your back takes this much longer.
const BEHIND := 0.4
## What you get back for hitting someone who's stunned.
const BACK_ENERGY := 25.0
const BACK_MANA := 20.0

## Who has a turn (NPC -> since when), and who wants one (NPC -> [since, last asked]).
static var turns: Dictionary = {}
static var waiting: Dictionary = {}
static var _next_landing: float = 0.0
## The most that ever had a turn at once (for the tests).
static var most: int = 0


## Game seconds (they stop when the game does).
static func now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


static func _tidy() -> void:
	var t := now()
	for n: Variant in turns.keys():
		if not is_instance_valid(n) or n.is_down() or n.is_stunned() or n.target == null or not n.target.is_in_group("player") or t - float(turns[n]) > TURN_TIME or t < float(turns[n]):
			turns.erase(n)
	for n: Variant in waiting.keys():
		if not is_instance_valid(n) or t - float(waiting[n][1]) > 0.25 or t < float(waiting[n][1]):
			waiting.erase(n)


static func cost(n: NPC) -> int:
	return 2 if n.moves.style().get("boss", false) else 1


## May this one come at you now?
static func ask(n: NPC) -> bool:
	_tidy()
	if turns.has(n):
		return true
	var t := now()
	waiting[n] = [waiting[n][0] if waiting.has(n) else t, t]
	var used := 0
	var limit := n.crowd
	for o: NPC in turns:
		used += cost(o)
		limit = maxi(limit, o.crowd)
	if used > 0 and used + cost(n) > limit:
		return false
	var mine := _score(n)
	for o: NPC in waiting:
		if o != n and (used == 0 or used + cost(o) <= limit) and _score(o) < mine:
			return false
	waiting.erase(n)
	turns[n] = t
	most = maxi(most, turns.size())
	return true


## The lowest goes first: close by, where you can see him, waiting long, or just hit by you.
static func _score(n: NPC) -> float:
	var s := n.global_position.distance_to(n.target.global_position) * 0.5 - (now() - float(waiting[n][0]))
	if behind(n):
		s += 2.0
	if n.seconds_since_hit() < 2.0:
		s -= 4.0
	return s


## His turn is over.
static func done(n: NPC) -> void:
	turns.erase(n)


## His swing is being used now (keeps the turn going).
static func keep(n: NPC) -> void:
	if turns.has(n):
		turns[n] = now()


## Can a swing land on you this many seconds from now? If so it's his.
## row: the swings that follow it take this much longer.
static func book(seconds: float, row: float = 0.0) -> bool:
	var t := now() + seconds
	if _next_landing - now() > 4.0:
		_next_landing = 0.0  # (left over from another level)
	if t < _next_landing:
		return false
	_next_landing = t + row + GAP + (0.5 if row > 0.0 else 0.0)
	return true


## Is he at your back?
static func behind(n: NPC) -> bool:
	var p := n.target
	if p == null or not p.is_in_group("player"):
		return false
	var to := n.global_position - p.global_position
	to.y = 0.0
	return (-p.global_basis.z).dot(to.normalized()) < 0.15


## The last one of a story fight goes down slowly.
static func last_one(tree: SceneTree) -> void:
	if not is_equal_approx(Engine.time_scale, 1.0) or DisplayServer.get_name() == "headless":
		return
	Engine.time_scale = 0.3
	tree.create_timer(0.3, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


## A flat star with four points that always faces you.
static func _star(color: Color, on_top: bool) -> MeshInstance3D:
	var star := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a := TAU * i / 4.0
		mesh.surface_add_vertex(Vector3(cos(a), sin(a), 0.0))
		mesh.surface_add_vertex(Vector3(cos(a + PI * 0.5), sin(a + PI * 0.5), 0.0) * 0.16)
		mesh.surface_add_vertex(Vector3(cos(a - PI * 0.5), sin(a - PI * 0.5), 0.0) * 0.16)
	mesh.surface_end()
	star.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = on_top
	m.albedo_color = color
	star.material_override = m
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return star


## Stars round a stunned head.
static func stars(wide: float = 0.26) -> Node3D:
	var root := Node3D.new()
	root.name = "Stars"
	for i in 5:
		var a := TAU * i / 5.0
		var star := _star(Color(1.0, 0.82, 0.25), false)
		star.position = Vector3(cos(a), 0.0, sin(a)) * wide
		star.scale = Vector3.ONE * (0.05 + wide * 0.08)
		root.add_child(star)
	return root


## A glint on the weapon or the head: a heavy attack or something special is coming.
static func glint(on: Node3D, at: Vector3, special: bool) -> void:
	var star := _star(Color(1.0, 0.45, 0.2) if special else Color(1.0, 0.95, 0.75), true)
	star.name = "Glint"
	on.add_child(star)
	star.global_position = at
	star.scale = Vector3.ONE * 0.01
	var eye := on.get_viewport().get_camera_3d()
	var big := clampf(at.distance_to(eye.global_position) * 0.09, 0.1, 0.5) if eye else 0.2
	var t := star.create_tween()
	t.tween_property(star, "scale", Vector3.ONE * big, 0.1)
	t.tween_property(star, "scale", Vector3.ONE * 0.01, 0.28)
	t.tween_callback(star.queue_free)


## A few sparks: a blade on a shield, a hit on thick hide.
static func sparks(world: Node, at: Vector3, color: Color = Color(1.0, 0.85, 0.5)) -> void:
	for i in 5:
		var bit := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.025, 0.025, 0.09)
		bit.mesh = box
		bit.material_override = OrcKit.glow(color, 2.0)
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(bit)
		bit.global_position = at
		var out := Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized() * randf_range(0.25, 0.6)
		bit.look_at(at + out + Vector3(0.001, 0, 0))
		var t := bit.create_tween()
		t.tween_property(bit, "global_position", at + out, 0.16)
		t.parallel().tween_property(bit, "scale", Vector3.ONE * 0.1, 0.16)
		t.tween_callback(bit.queue_free)
