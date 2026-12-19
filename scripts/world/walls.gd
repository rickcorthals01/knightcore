class_name Walls
extends RefCounted
## What a wall (or a tree, a car, the ground) does when you hit it (GDD §43.1): a sound, a mark, and bits
## flying off, by what it's made of and what you hit it with.
##   Walls.strike(player, from, direction, 1.9, "fist")

const TEX := "res://assets/textures/marks/%s.png"
## The newest marks stay; older ones fade.
const MOST := 80
## The picture on a material (WorldLook.TEX) -> what it's made of. What isn't here is stone.
const PICTURES := {"planks": "wood", "dead_wood": "wood", "bark": "wood", "redwood": "wood", "rings": "wood", "plaster": "plaster",
	"dirt": "earth", "mud": "earth", "forest_path": "earth", "ash": "earth", "grass": "earth", "moss": "earth",
	"leaves": "leaves", "fern": "leaves", "flowers": "leaves", "hedge": "leaves", "reeds": "leaves", "tuft": "leaves",
	"canopy": "leaves", "fallen_leaves": "leaves", "pond": "water"}
## Shaders, by file. "land" asks Footing what's there; "" isn't something you can hit.
const SHADERS := {"ash_land": "land", "goblin_land": "land", "hub_land": "land", "road_land": "land", "swamp_land": "land",
	"world_ground": "land", "city_ground": "land", "city_road": "stone", "fallen_leaves": "leaves", "swamp_leaves": "leaves",
	"fountain_water": "water", "mana_water": "water", "mud_water": "water", "pond": "water", "swamp_water": "water", "waterfall": "water",
	"drunk": "", "light_beam": "", "mana_beam": "", "pixel_over": "", "ps1": ""}
## Parts of names that say it's metal.
const METAL_NAMES := ["Lamp", "Rail", "Pipe", "Pump", "Bell", "Anvil"]
## type -> [its dust, its chips]
const COLORS := {
	"stone": [Color(0.72, 0.7, 0.66), Color(0.5, 0.49, 0.46)], "plaster": [Color(0.86, 0.82, 0.74), Color(0.8, 0.75, 0.66)],
	"wood": [Color(0.66, 0.52, 0.36), Color(0.62, 0.45, 0.28)], "metal": [Color(0.5, 0.5, 0.5), Color(0.4, 0.4, 0.42)],
	"earth": [Color(0.42, 0.33, 0.24), Color(0.3, 0.22, 0.15)], "cloth": [Color(0.62, 0.55, 0.44), Color(0.5, 0.42, 0.32)],
	"leaves": [Color(0.4, 0.5, 0.3), Color(0.22, 0.4, 0.14)], "water": [Color(0.75, 0.88, 0.95), Color(0.6, 0.8, 0.92)],
	"glass": [Color(0.85, 0.92, 0.95), Color(0.8, 0.92, 0.96)],
}
## Hitting the same spot again: the next picture, a bit bigger every time. [[picture, metres], ...]
const FIST := {
	"stone": [["scuff", 0.22], ["crack_1", 0.26], ["crack_2", 0.4], ["crack_3", 0.62]],
	"plaster": [["crack_1", 0.28], ["crack_2", 0.42], ["crack_3", 0.66]],
	"wood": [["dent", 0.15], ["dent", 0.2], ["crack_1", 0.3], ["crack_2", 0.42]],
	"metal": [["dent", 0.2], ["dent", 0.28], ["dent", 0.38]],
	"earth": [["dent", 0.2], ["dent", 0.27]], "cloth": [["dent", 0.18]],
	"glass": [["crack_1", 0.3], ["crack_2", 0.5], ["crack_3", 0.75]],
}
const SWORD := {"stone": "scratch", "plaster": "scratch", "metal": "scratch", "glass": "scratch", "wood": "cut", "earth": "cut", "cloth": "cut"}
const GUN := {"stone": "hole", "plaster": "hole", "metal": "hole", "cloth": "hole", "wood": "hole_wood", "glass": "crack_2", "earth": "dent"}
## Hard enough to make your hand bounce back.
const HARD := ["stone", "metal"]

static var marks: Array = []
## What was hit last (the tests look at this): {type, kind, at, mark}
static var last: Dictionary = {}


## Hits whatever is in front. kind: "fist", "sword", "gun" or "fire". Returns what it's made of, "" for thin air.
static func strike(who: Node3D, from: Vector3, dir: Vector3, reach: float, kind: String, heavy: bool = false, side: float = 1.0) -> String:
	var hit := find(who, from, dir.normalized(), reach)
	if hit.is_empty():
		return ""
	var type: String = hit.type
	var at: Vector3 = hit.at
	var normal: Vector3 = hit.normal
	last = {"type": type, "kind": kind, "at": at, "mark": null}
	if kind != "fire":  # (the blast is loud enough)
		var sound := "earth" if type == "cloth" else type
		Sfx.play("%s_%s" % [sound, kind], at, 0.86 if heavy else 1.0, 2.5 if heavy else 0.0)
	_bits(who.get_parent(), type, kind, at, normal, heavy)
	if kind != "fire" and Bushes.hit(hit, kind, heavy):
		return type
	if hit.get("tree", false) and kind != "gun":
		_falling_leaves(who.get_parent(), at)
	if type not in ["water", "leaves"] and is_instance_valid(hit.on):
		last.mark = _mark(hit.on, type, kind, at, normal, heavy, side)
	return type


# --- What's there ---------------------------------------------------------------------------------

## {type, at, normal, on: the node the mark sticks to, tree}, or {}.
static func find(who: Node3D, from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var world := who.get_world_3d()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach)
	q.collision_mask = 1
	if who is CollisionObject3D:
		q.exclude = [(who as CollisionObject3D).get_rid()]
	var ray := world.direct_space_state.intersect_ray(q)
	var body: Node3D = ray.collider if ray else null
	if body is CharacterBody3D or body is RigidBody3D and not body is VehicleBody3D:
		return {}
	# The solid shapes are rough, so look for what you really see: that's where the mark goes, and what the
	# thing is made of. Far away (a bullet) only round the spot where it landed.
	var a := from
	var b := from + dir * reach
	if reach > 5.0:
		if ray.is_empty():
			return {}
		a = ray.position - dir * 1.2
		b = ray.position + dir * 1.2
	elif ray:
		b = (ray.position as Vector3) + dir * 0.9
	var seen := _look(world, a, b, who)
	if seen.is_empty() and ray.is_empty():
		return {}
	if seen.is_empty() or (ray and a.distance_to(seen.at) > a.distance_to(ray.position) + 0.9):
		seen = {"at": ray.position, "normal": ray.normal, "on": body, "type": _by_meta(body)}
	if body is VehicleBody3D and seen.type != "glass":
		seen.type = "metal"
	if seen.type == "land":
		seen.type = {Footing.WOOD: "wood", Footing.PAVEMENT: "stone"}.get(Footing.under(seen.at, body), "earth")
	if METAL_NAMES.any(func(n: String) -> bool: return n in String(seen.on.name) or (body != null and n in String(body.name))):
		seen.type = "metal"
	seen["tree"] = seen.type == "wood" and (seen.get("bark", false) or (body != null and "Trunks" in String(body.name)))
	return seen


const Footing := preload("res://scripts/audio/footing.gd")


static func _by_meta(body: Node3D) -> String:
	if body == null:
		return "stone"
	if body.has_meta("mat"):
		return of_material(body.get_meta("mat"))
	if "Trunks" in String(body.name):
		return "wood"
	return "land" if String(body.name).begins_with("Land") else "stone"


## The nearest thing drawn between a and b.
static func _look(world: World3D, a: Vector3, b: Vector3, who: Node3D) -> Dictionary:
	var best := {}
	var near := INF
	for id: int in RenderingServer.instances_cull_ray(a, b, world.scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g == null or not g.is_visible_in_tree() or g.transparency >= 1.0 or _moving(g, who):
			continue
		var mesh: Mesh = null
		var places: Array[Transform3D] = []
		var which: Array[int] = []
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
			places = [g.global_transform]
		elif g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null or mm.instance_count > 3000 or mm.transform_format != MultiMesh.TRANSFORM_3D:
				continue
			mesh = mm.mesh
			var box := mesh.get_aabb().grow(0.05)
			for i in mm.instance_count:
				var t := g.global_transform * mm.get_instance_transform(i)
				if (t * box).intersects_segment(a, b):
					places.append(t)
					which.append(i)
		if mesh == null or (g is MeshInstance3D and (g as MeshInstance3D).skeleton != NodePath() and g.get_parent() is Skeleton3D):
			continue
		for p in places.size():
			var t := places[p]
			if is_zero_approx(t.basis.determinant()):
				continue
			var tri := mesh.generate_triangle_mesh()
			if tri == null:
				continue
			var back := t.affine_inverse()
			var r := tri.intersect_segment(back * a, back * b)
			if r.is_empty():
				continue
			var at: Vector3 = t * (r.position as Vector3)
			var far := a.distance_to(at)
			if far >= near:
				continue
			var mat := _material(g, mesh, int(r.face_index))
			var type := of_material(mat)
			if type == "":
				continue
			near = far
			var n := (back.basis.transposed() * (r.normal as Vector3)).normalized()
			best = {"at": at, "normal": n if n.dot(b - a) < 0.0 else -n, "on": g, "type": type, "bark": _picture(mat) in ["bark", "redwood"]}
			if p < which.size():
				best["index"] = which[p]
	return best


## Part of you, of somebody else, or of something flying (a Fireball): not a wall.
static func _moving(g: Node, who: Node3D) -> bool:
	var n := g
	while n:
		if n == who or n is CharacterBody3D or n is Fireball or (n is RigidBody3D and not n is VehicleBody3D):
			return true
		n = n.get_parent()
	return false


static func _material(g: GeometryInstance3D, mesh: Mesh, face: int) -> Material:
	if g.material_override:
		return g.material_override
	var s := 0
	if mesh is ArrayMesh:
		while s < mesh.get_surface_count() - 1:
			var am := mesh as ArrayMesh
			var count := am.surface_get_array_index_len(s)
			count = (count if count > 0 else am.surface_get_array_len(s)) / 3
			if face < count:
				break
			face -= count
			s += 1
	if g is MeshInstance3D:
		return (g as MeshInstance3D).get_active_material(s)
	return mesh.surface_get_material(s)


static func _picture(mat: Material) -> String:
	var m := mat as BaseMaterial3D
	return m.albedo_texture.resource_path.get_file().get_basename() if m and m.albedo_texture else ""


## What a material is ("" = nothing you can touch).
static func of_material(mat: Material) -> String:
	if mat == null:
		return "stone"
	if mat.has_meta("surface"):
		return mat.get_meta("surface")
	if mat is ShaderMaterial:
		var sh := (mat as ShaderMaterial).shader
		return SHADERS.get(sh.resource_path.get_file().get_basename(), "stone") if sh else "stone"
	var m := mat as BaseMaterial3D
	if m == null:
		return "stone"
	if m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
		return ""
	var pic := _picture(m)
	if pic != "":
		return PICTURES.get(pic, "stone")
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and m.albedo_color.a < 0.7:
		return "glass"
	return "metal" if m.metallic > 0.2 else "wood"  # plain colours are mostly furniture


# --- Marks ----------------------------------------------------------------------------------------

static func _mark(on: Node3D, type: String, kind: String, at: Vector3, normal: Vector3, heavy: bool, side: float) -> Decal:
	var pic := ""
	var size := 0.3
	var turn := randf() * TAU
	var level := 0
	match kind:
		"fist":
			var steps: Array = FIST.get(type, FIST.stone)
			level = 1 if heavy and steps.size() > 1 else 0
			var old := _near(at, 0.24, "fist")
			if old:
				level = mini(int(old.get_meta("level")) + (2 if heavy else 1), steps.size() - 1)
				at = old.get_meta("at")  # it grows where it was
				turn = old.get_meta("turn")
				marks.erase(old)
				old.queue_free()
			pic = steps[level][0]
			size = steps[level][1]
			if pic == "dent":
				turn = 0.0  # its shadow is on top
		"sword":
			pic = "%s_%d" % [SWORD.get(type, "scratch"), randi_range(1, 2)]
			size = 0.62 if heavy else 0.46
			turn = side * 0.45 + randf_range(-0.2, 0.2)
		"gun":
			pic = GUN.get(type, "hole")
			size = 0.5 if type == "glass" else 0.15
			if pic == "hole_wood":
				turn = PI * 0.5
		"fire":
			pic = "burn"
			size = 1.9
			var old := _near(at, 0.5, "fire")
			if old:
				marks.erase(old)
				old.queue_free()
				size = 2.4
	var d := Decal.new()
	d.name = "Mark"
	d.texture_albedo = load(TEX % pic)
	d.size = Vector3(size, 0.5 if kind == "fire" else 0.22, size)
	d.upper_fade = 0.6
	d.lower_fade = 0.6
	d.normal_fade = 0.0
	d.distance_fade_enabled = true
	d.distance_fade_begin = 35.0
	d.distance_fade_length = 10.0
	if type == "metal" and kind == "sword":
		d.modulate = Color(1.25, 1.25, 1.3)
	d.set_meta("kind", kind)
	d.set_meta("level", level)
	d.set_meta("at", at)
	d.set_meta("turn", turn)
	on.add_child(d)
	# y out of the wall, z down.
	var down := Vector3.DOWN if absf(normal.y) < 0.95 else Vector3.BACK
	var z := (down - normal * down.dot(normal)).normalized()
	d.global_transform = Transform3D(Basis(normal.cross(z), normal, z).rotated(normal, turn), at)
	if kind == "fire" and type in ["wood", "earth", "cloth"]:  # it glows on for a bit
		d.texture_emission = load(TEX % "ember")
		d.emission_energy = 3.0
		d.create_tween().tween_property(d, "emission_energy", 0.0, 7.0).set_ease(Tween.EASE_IN)
	marks = marks.filter(func(m: Variant) -> bool: return is_instance_valid(m))
	marks.append(d)
	while marks.size() > MOST:
		var oldest: Decal = marks.pop_front()
		var t := oldest.create_tween()
		t.tween_property(oldest, "albedo_mix", 0.0, 1.5)
		t.tween_callback(oldest.queue_free)
	return d


static func _near(at: Vector3, reach: float, kind: String) -> Decal:
	for m: Variant in marks:
		if is_instance_valid(m) and (m as Decal).get_meta("kind") == kind and not (m as Decal).is_queued_for_deletion() \
				and (m as Decal).global_position.distance_to(at) < reach:
			return m
	return null


## Takes the marks off something (a repaired car).
static func clean(thing: Node) -> void:
	for m: Variant in marks:
		if is_instance_valid(m) and thing.is_ancestor_of(m):
			(m as Decal).queue_free()


# --- Bits -----------------------------------------------------------------------------------------

static func _bits(world: Node, type: String, kind: String, at: Vector3, normal: Vector3, heavy: bool) -> void:
	var c: Array = COLORS[type]
	var out := at + normal * 0.04
	var many: float = {"fist": 0.6, "sword": 1.0, "gun": 1.0, "fire": 1.6}[kind] * (1.6 if heavy else 1.0)
	if type == "water":
		_burst(world, out, (normal + Vector3.UP).normalized(), c[1], roundi(16 * many), 0.035, 2.6 * sqrt(many), true)
		if kind == "fire":
			_puff(world, out, Vector3.UP, Color(0.9, 0.93, 0.95, 0.6), 14, 0.7)
		return
	if type == "leaves":
		_burst(world, out, normal, c[1], roundi(12 * many), 0.06, 1.4, false)
		return
	if kind == "sword" and type in HARD or kind == "gun" and type == "metal":
		Fights.sparks(world, out)
	_burst(world, out, normal, c[1], roundi((4 if kind == "fist" else 7) * many), 0.028 if type != "wood" else 0.032, 1.9, true)
	if type != "metal":
		var dust: Color = c[0]
		dust.a = 0.45
		_puff(world, out, normal, dust, roundi(5 * many), 0.22 if kind != "fire" else 0.5)


## Chips that fly off and fall.
static func _burst(world: Node, at: Vector3, dir: Vector3, color: Color, amount: int, size: float, speed: float, heavy: bool) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = maxi(amount, 2)
	p.lifetime = 0.7 if heavy else 1.3
	p.explosiveness = 0.95
	p.direction = dir
	p.spread = 48.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0 if heavy else -1.8, 0)
	p.damping_min = 0.0 if heavy else 1.0
	p.damping_max = 0.0 if heavy else 2.0
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	p.angular_velocity_max = 400.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var m := BoxMesh.new()
	m.size = Vector3(size, size * (0.5 if heavy else 0.1), size * 1.4)
	p.mesh = m
	p.material_override = _plain(color)
	_go(world, p, at)


## A little cloud.
static func _puff(world: Node, at: Vector3, dir: Vector3, color: Color, amount: int, size: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = maxi(amount, 2)
	p.lifetime = 0.8
	p.explosiveness = 0.9
	p.direction = dir
	p.spread = 40.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, -0.3, 0)
	p.damping_min = 0.6
	p.damping_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	p.color_ramp = fade
	var m := QuadMesh.new()
	m.size = Vector2.ONE * size
	p.mesh = m
	p.material_override = _dust()
	_go(world, p, at)


static func _falling_leaves(world: Node, at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 9
	p.lifetime = 3.2
	p.explosiveness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.3
	p.gravity = Vector3(0, -0.7, 0)
	p.initial_velocity_max = 0.4
	p.spread = 180.0
	p.damping_max = 0.4
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	p.angular_velocity_min = -120.0
	p.angular_velocity_max = 120.0
	var m := BoxMesh.new()
	m.size = Vector3(0.07, 0.008, 0.1)
	p.mesh = m
	p.material_override = _plain(COLORS.leaves[1])
	_go(world, p, at + Vector3.UP * 2.2)


static var _dust_material: StandardMaterial3D


## Soft puffs that take the light around them (so they don't glow in the dark).
static func _dust() -> StandardMaterial3D:
	if _dust_material == null:
		_dust_material = OrcLook.puff_material().duplicate()
		_dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_dust_material.roughness = 1.0
	return _dust_material


static var _plains: Dictionary = {}


static func _plain(color: Color) -> StandardMaterial3D:
	if not _plains.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		_plains[color] = m
	return _plains[color]


static func _go(world: Node, p: CPUParticles3D, at: Vector3) -> void:
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
