class_name Crowd
extends Node
## Keeps groups of people in a zone: a group is there while you're near and gone when you're far away,
## appears one person at a time, and strolls round its own spot. Who you killed is back when you've
## been away.

## [id, middle (map), radius, how many, always there (also with wildlife off)?]
var groups: Array = []
## Makes a person: (group id, number) -> NPC, not in the world yet.
var make: Callable
## Called when it stands in the world: (NPC, group id, number). Clothes and weapons, for example.
var dress: Callable
## Land functions: map point (and height above the ground) -> world, and world -> map point.
var spot: Callable
var to_map: Callable
var near := 85.0
var gone := 125.0
## Seconds until a group that's all beaten is back (0 = only once you've been away), and how far you must
## be from its spot then.
var back_after := 0.0
var back_when_away := 45.0
var _beaten_at: Dictionary = {}
## group id -> the people in it.
var people: Dictionary = {}

var _waiting: Array = []
var _timer := 0.0
var _time := 0.0


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	if not _waiting.is_empty():
		_appear(_waiting.pop_front())
	_time += delta
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.8
	var at: Vector2 = to_map.call(player.global_position)
	for g: Array in groups:
		var id: String = g[0]
		var away := at.distance_to(g[1])
		var allowed: bool = Wildlife.enabled or g[4]
		if people.has(id):
			people[id] = (people[id] as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n))
			if away > gone or not allowed:
				for n: NPC in people[id]:
					n.queue_free()
				people.erase(id)
				_waiting = _waiting.filter(func(w: Array) -> bool: return w[0] != g)
			elif back_after > 0.0 and _all_beaten(g):
				if not _beaten_at.has(id):
					_beaten_at[id] = _time
				elif _time - float(_beaten_at[id]) > back_after and away > back_when_away:
					people.erase(id)  # (they appear again below, next time)
					_beaten_at.erase(id)
			elif not g[4]:
				_wander(g, player)
		elif away < near and allowed:
			people[id] = []
			for i: int in g[3]:
				_waiting.append([g, i])


func _all_beaten(g: Array) -> bool:
	return not _waiting.any(func(w: Array) -> bool: return w[0] == g) and (people[g[0]] as Array).all(func(n: NPC) -> bool: return n.state == NPC.State.DEAD)


func _appear(w: Array) -> void:
	var g: Array = w[0]
	var i: int = w[1]
	var n: NPC = make.call(g[0], i)
	n.slow_eyes = true
	add_child(n)
	var p := _free_spot(g, i)
	var face: Vector2 = (g[1] - p) if g[4] else Vector2.from_angle(randf() * TAU)
	n.place_at(spot.call(p, 0.15), atan2(-face.x, -face.y))
	if dress.is_valid():
		dress.call(n, g[0], i)
	(people[g[0]] as Array).append(n)


## Somewhere round the middle of a group with nothing in the way.
func _free_spot(g: Array, i: int) -> Vector2:
	var shape := SphereShape3D.new()
	shape.radius = 0.55
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	var p: Vector2 = g[1]
	for attempt in 16:
		var out := float(g[2]) * (0.4 + 0.6 * fposmod(i * 0.37 + attempt * 0.23, 1.0))
		p = g[1] + Vector2.from_angle(i * 2.4 + attempt * 0.9 + randf() * 0.4) * out
		q.transform = Transform3D(Basis.IDENTITY, spot.call(p, 1.15))
		if (get_parent() as Node3D).get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			break
	return p


func _wander(g: Array, player: Node3D) -> void:
	for n: NPC in people[g[0]]:
		# Someone strolling looks up when you come near.
		if n.aggressive and n.state == NPC.State.WALK_HOME and n.global_position.distance_to(player.global_position) < n.sight:
			n.state = NPC.State.IDLE
			continue
		if n.state != NPC.State.IDLE:
			continue
		var at: Vector2 = to_map.call(n.global_position)
		if at.distance_to(g[1]) > float(g[2]) + 10.0 or randf() < 0.06:
			n.stroll_to(spot.call(g[1] + Vector2.from_angle(randf() * TAU) * float(g[2]) * randf(), 0.1))
