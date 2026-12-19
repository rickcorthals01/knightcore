class_name Blood
extends Node3D
## A little blood when a sword or the sacrificial blade cuts someone (GDD §40.12), after the user's Daemon Hunter:
## tiny cubes fly out, fall, and land as small square splats in three shades of red, snapped to a pixel grid, so
## it reads as chunky, not gory. Someone who was cut drips a little as they move, leaving a trail.
##   Blood.spray(npc, hit_point, direction, 5)

const PIXEL := 0.04
const GRAVITY := 9.0
## The newest ones stay; the oldest go first.
const MAX_DROPS := 120
const MAX_SPLATS := 300
## Splats fade away after this long.
const SPLAT_TIME := 90.0
const SHADES := [Color(0.32, 0.02, 0.03), Color(0.22, 0.015, 0.02), Color(0.4, 0.04, 0.04)]

static var _field: Blood
static var _materials: Array[StandardMaterial3D] = []
static var _cube: BoxMesh

## [mesh, velocity, floor height, shade]
var _drops: Array = []
## [mesh, age]
var _splats: Array = []
## [who, body, last place, time, splats so far]
var _pools: Array = []
const POOL_SPLATS := 16


## A spray of drops from `at`, mostly along `dir`. `who` is left out when looking for the floor.
static func spray(who: Node3D, at: Vector3, dir: Vector3, count: int, speed: float = 2.2) -> void:
	var f := _field_of(who)
	if f == null:
		return
	for i in count:
		var v := (dir.normalized() + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 0.9), randf_range(-0.6, 0.6))).normalized()
		f._drop(who, at, v * speed * randf_range(0.4, 1.1), randf_range(0.8, 1.6))


## One drop falling straight down (a wound dripping).
static func drip(who: Node3D, at: Vector3) -> void:
	var f := _field_of(who)
	if f:
		f._drop(who, at, Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2)), randf_range(0.9, 1.3))


## A pool that spreads under someone who died by the blade, over a few seconds. `body` is the part it spreads
## under (it follows the body while it settles).
static func pool(who: Node3D, body: Node3D) -> void:
	var f := _field_of(who)
	if f:
		f._pools.append([who, body, body.global_position, 0.0, 0])


static func _field_of(who: Node3D) -> Blood:
	if who == null or not who.is_inside_tree():
		return null
	if _field == null or not is_instance_valid(_field) or not _field.is_inside_tree():
		_field = Blood.new()
		_field.name = "Blood"
		who.get_tree().current_scene.add_child(_field)
	return _field


static func _material(shade: int) -> StandardMaterial3D:
	if _materials.is_empty():
		for c: Color in SHADES:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.roughness = 0.35
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_materials.append(m)
		_cube = BoxMesh.new()
		_cube.size = Vector3.ONE
	return _materials[shade]


func _drop(who: Node3D, at: Vector3, velocity: Vector3, size: float) -> void:
	var shade := randi() % SHADES.size()
	var m := MeshInstance3D.new()
	m.material_override = _material(shade)
	m.mesh = _cube
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3.ONE * PIXEL * size
	add_child(m)
	m.global_position = at
	if _drops.size() >= MAX_DROPS:
		(_drops.pop_front()[0] as Node).queue_free()
	_drops.append([m, velocity, _floor(who, at), size])


## The ground below a point (not people, not the one bleeding).
func _floor(who: Node3D, at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.2, at + Vector3.DOWN * 4.0)
	q.collision_mask = 1
	var skip: Array[RID] = []
	for n: Node in get_tree().get_nodes_in_group("npcs") + get_tree().get_nodes_in_group("player"):
		if n is CollisionObject3D and (n as Node3D).global_position.distance_to(at) < 3.0:
			skip.append((n as CollisionObject3D).get_rid())
	if is_instance_valid(who) and who is CollisionObject3D:
		skip.append((who as CollisionObject3D).get_rid())
	q.exclude = skip
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position as Vector3).y if hit else -INF


func _physics_process(delta: float) -> void:
	for i in range(_pools.size() - 1, -1, -1):
		var pl: Array = _pools[i]
		pl[3] = float(pl[3]) + delta
		if is_instance_valid(pl[1]) and (pl[1] as Node3D).is_inside_tree():
			pl[2] = (pl[1] as Node3D).global_position
		# It starts once the body has settled, then grows.
		var due := int(maxf(0.0, float(pl[3]) - 0.8) / 0.25)
		while int(pl[4]) < mini(due, POOL_SPLATS):
			pl[4] = int(pl[4]) + 1
			var at: Vector3 = pl[2]
			var ground := _floor(pl[0] if is_instance_valid(pl[0]) else null, at)
			if ground > -INF:
				var r := 0.08 + 0.4 * float(pl[4]) / POOL_SPLATS
				var a := randf() * TAU
				_splat(Vector3(at.x + cos(a) * r * randf(), ground, at.z + sin(a) * r * randf()), randf_range(0.14, 0.26) + r * 0.3)
		if int(pl[4]) >= POOL_SPLATS:
			_pools.remove_at(i)
	for i in range(_drops.size() - 1, -1, -1):
		var d: Array = _drops[i]
		var m := d[0] as MeshInstance3D
		if not is_instance_valid(m):
			_drops.remove_at(i)
			continue
		d[1] = (d[1] as Vector3) + Vector3.DOWN * GRAVITY * delta
		m.global_position += (d[1] as Vector3) * delta
		var ground := float(d[2])
		if m.global_position.y <= ground or ground == -INF and (d[1] as Vector3).y < -8.0:
			if ground > -INF:
				_splat(Vector3(m.global_position.x, ground, m.global_position.z), PIXEL * 3.0 * float(d[3]) * randf_range(0.8, 1.6))
			m.queue_free()
			_drops.remove_at(i)
	for i in range(_splats.size() - 1, -1, -1):
		var s: Array = _splats[i]
		s[1] = float(s[1]) + delta
		var m2 := s[0] as MeshInstance3D
		if not is_instance_valid(m2):
			_splats.remove_at(i)
		elif float(s[1]) > SPLAT_TIME:
			m2.queue_free()
			_splats.remove_at(i)
		elif float(s[1]) > SPLAT_TIME - 5.0:
			m2.transparency = (float(s[1]) - SPLAT_TIME + 5.0) / 5.0


## A flat square on the ground, snapped to the pixel grid.
func _splat(at: Vector3, size: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _cube
	m.material_override = _material(randi() % SHADES.size())
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var w := maxf(PIXEL, snappedf(size * randf_range(0.7, 1.3), PIXEL))
	var d := maxf(PIXEL, snappedf(size * randf_range(0.7, 1.3), PIXEL))
	m.scale = Vector3(w, 0.006, d)
	add_child(m)
	m.global_position = Vector3(snappedf(at.x, PIXEL), at.y + 0.004 + randf() * 0.002, snappedf(at.z, PIXEL))
	if _splats.size() >= MAX_SPLATS:
		(_splats.pop_front()[0] as Node).queue_free()
	_splats.append([m, 0.0])


func count_splats() -> int:
	return _splats.size()


static func field() -> Blood:
	return _field if _field != null and is_instance_valid(_field) else null
