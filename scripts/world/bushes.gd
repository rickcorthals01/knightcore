class_name Bushes
extends RefCounted
## Bushes you can hit (GDD §43.3, the user's idea): the first sword hit shakes one with a rustle, the second makes it
## go *poof* into grass. Fists take as many hits as it takes to do the same damage (5 punches); a Fireball blows
## every bush near it up at once. They're back the next day.
## The bushes are instances in a MultiMesh in the group "bushes" (ForestLook.undergrowth, CityLook.tufts).

## A bush takes this much; a sword does 25, a punch 10, a heavy blow twice that.
const HEALTH := 45.0
const DAMAGE := {"fist": 10.0, "sword": 25.0, "blade": 25.0, "gun": 15.0, "fire": 999.0}

## "multimesh id/instance" -> damage so far
static var _hurt: Dictionary = {}
## [MultiMeshInstance3D, instance, its transform] for the ones that are gone, to bring them back.
static var _gone: Array = []
static var _listening := false


## The thing you hit (Walls.find) was a bush? Then it takes the hit. True if it was one.
static func hit(seen: Dictionary, kind: String, heavy: bool) -> bool:
	var mmi := seen.get("on") as MultiMeshInstance3D
	if mmi == null or not mmi.is_in_group("bushes") or not seen.has("index"):
		return false
	var i: int = seen.index
	var key := "%d/%d" % [mmi.get_instance_id(), i]
	var total: float = _hurt.get(key, 0.0) + float(DAMAGE.get(kind, 10.0)) * (2.0 if heavy else 1.0)
	if total >= HEALTH:
		_hurt.erase(key)
		explode(mmi, i)
	else:
		_hurt[key] = total
		_shake(mmi, i)
	return true


## A Fireball went off here: every bush close by goes up.
static func blast(world: Node, at: Vector3, radius: float) -> void:
	for mmi: MultiMeshInstance3D in world.get_tree().get_nodes_in_group("bushes"):
		if not is_instance_valid(mmi) or mmi.global_position.distance_to(at) > 80.0:
			continue
		var mm := mmi.multimesh
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			if is_zero_approx(t.basis.determinant()):
				continue
			if (mmi.global_transform * t).origin.distance_to(at) <= radius + 0.6:
				explode(mmi, i)


## Gone: a puff of leaves, a few tufts of grass where it stood, and a soft poof.
static func explode(mmi: MultiMeshInstance3D, i: int) -> void:
	var mm := mmi.multimesh
	var t := mm.get_instance_transform(i)
	if is_zero_approx(t.basis.determinant()):
		return
	_remember()
	_gone.append([mmi, i, t])
	mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
	var world := mmi.get_parent()
	var place := mmi.global_transform * t
	var mid := place.origin + Vector3.UP * 0.6 * place.basis.get_scale().y
	Sfx.play("bush_poof", mid)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 40
	p.lifetime = 1.6
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -4.0, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.07, 0.07)
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.3, 0.5, 0.2)
	green.cull_mode = BaseMaterial3D.CULL_DISABLED
	green.roughness = 1.0
	leaf.material = green
	p.mesh = leaf
	p.color_ramp = Gradient.new()
	p.color_ramp.set_color(0, Color(1, 1, 1, 1))
	p.color_ramp.set_color(1, Color(1, 1, 1, 0))
	green.vertex_color_use_as_albedo = false
	green.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(p)
	p.global_position = mid
	p.emitting = true
	p.finished.connect(p.queue_free)
	# The grass it leaves.
	var grass: Array = []
	for k in 5:
		var a := TAU * k / 5.0 + randf() * 0.8
		var r := randf_range(0.1, 0.55) * place.basis.get_scale().x
		var g := Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.7, 1.1)), place.origin + Vector3(cos(a) * r, 0, sin(a) * r))
		grass.append(g)
	var tufts := WorldLook.many(world, WorldLook.tuft_mesh(), grass, WorldLook.leaf_material(Color(0.6, 0.8, 0.45), 0.0, "tuft"), false, 60.0)
	tufts.add_to_group("bush_grass")
	tufts.set_meta("bush", [mmi, i])


## A quick wobble.
static func _shake(mmi: MultiMeshInstance3D, i: int) -> void:
	var mm := mmi.multimesh
	var t := mm.get_instance_transform(i)
	var tw := mmi.create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(mmi):
			var lean := sin(k * TAU * 3.0) * 0.12 * (1.0 - k)
			mm.set_instance_transform(i, Transform3D(t.basis.rotated(Vector3(1, 0, 0.5).normalized(), lean), t.origin)), 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mmi) and not is_zero_approx(mm.get_instance_transform(i).basis.determinant()):
			mm.set_instance_transform(i, t))


static func _remember() -> void:
	if not _listening:
		_listening = true
		Clock.day_started.connect(func(_d: int) -> void: grow_back())


## Next day: all back, the grass they left gone.
static func grow_back() -> void:
	for g: Array in _gone:
		if is_instance_valid(g[0]):
			(g[0] as MultiMeshInstance3D).multimesh.set_instance_transform(g[1], g[2])
	_gone.clear()
	_hurt.clear()
	var tree := Engine.get_main_loop() as SceneTree
	for n: Node in tree.get_nodes_in_group("bush_grass"):
		n.queue_free()


static func gone_count() -> int:
	return _gone.size()
