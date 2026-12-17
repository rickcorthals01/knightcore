class_name OrcCatapult
extends Node3D
## One of the catapults on Catapult hill (GDD §33.1). It throws a rock high over the ditch; where it
## will come down you see a dark spot grow, so you can get out of the way.

const DAMAGE := 22.0
const BLAST := 3.2
const FLIGHT := 3.4

var arm: Node3D


## The frame and the wheels stand still; the arm is its own thing.
static func make(parent: Node3D, at: Vector3, yaw: float) -> OrcCatapult:
	var c := OrcCatapult.new()
	c.name = "Catapult"
	parent.add_child(c)
	c.position = at
	c.rotation.y = yaw
	var k := OrcKit.new(parent, "Catapult")
	k.put(at, yaw)
	frame(k)
	k.done()
	c.arm = Node3D.new()
	c.arm.position = Vector3(0, 2.5, 0.15)
	c.arm.rotation.x = -0.35
	c.add_child(c.arm)
	var a := OrcKit.new(c.arm, "Arm")
	beam(a)
	a.done()
	return c


## Throws towards local +z.
static func frame(k: OrcKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.25, 0.95, 0), Vector3(0.36, 0.4, 5.4), "dark")
		k.box(Vector3(s * 1.15, 1.75, 0.6), Vector3(0.28, 2.0, 0.34), "wood", Vector3(-0.42, 0, 0))
		k.box(Vector3(s * 1.15, 1.75, -0.3), Vector3(0.28, 2.0, 0.34), "wood", Vector3(0.42, 0, 0))
		k.box(Vector3(s * 1.0, 2.5, 1.1), Vector3(0.2, 1.7, 0.2), "dark", Vector3(0.35, 0, 0))
		for z: float in [-1.9, 1.9]:
			k.wheel(Vector3(s * 1.6, 0.75, z), 0.75, "wood")
	for z: float in [-2.5, -0.8, 1.2, 2.5]:
		k.box(Vector3(0, 0.95, z), Vector3(2.6, 0.3, 0.3), "wood")
	k.log_(Vector3(-1.3, 2.5, 0.15), Vector3(1.3, 2.5, 0.15), 0.17, "iron")
	k.log_(Vector3(-1.0, 3.2, 1.4), Vector3(1.0, 3.2, 1.4), 0.2, "hide")
	k.solid(Vector3(0, 1.2, 0), Vector3(3.6, 2.4, 5.6))


static func beam(a: OrcKit) -> void:
	a.log_(Vector3(0, 0, 1.2), Vector3(0, 0, -3.9), 0.17, "wood", 0.12)
	for z: float in [-0.6, -1.6, -2.6]:
		a.log_(Vector3(0, 0, z), Vector3(0, 0, z - 0.22), 0.19, "sack")
	a.ball(Vector3(0, -0.02, -4.2), Vector3(0.55, 0.24, 0.55), "dark", 9, 4)
	a.stone(Vector3(0, 0.36, -4.2), Vector3(0.85, 0.85, 0.85), 1.0)
	a.box(Vector3(0, -0.25, 1.2), Vector3(0.9, 0.8, 0.7), "iron")


func throw_at(target: Vector3) -> void:
	var t := create_tween()
	t.tween_property(arm, "rotation:x", 1.05, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_interval(0.8)
	t.tween_property(arm, "rotation:x", -0.35, 2.6)
	var rock := Rock.new()
	rock.from = to_global(Vector3(0, 6.0, 0.6))
	rock.to = target
	get_parent().add_child(rock)


class Rock extends Node3D:
	var from: Vector3
	var to: Vector3
	var landed := false
	var _t := 0.0
	var _ball: MeshInstance3D
	var _spot: MeshInstance3D

	func _ready() -> void:
		name = "CatapultRock"
		add_to_group("catapult_rocks")
		_ball = WorldLook.mesh(self, OrcLook.rocks()[0], Vector3.ZERO, WorldLook.material("cliff", 2.0, Color(0.7, 0.7, 0.68)))
		_ball.scale = Vector3.ONE * 0.75
		var disc := CylinderMesh.new()
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		disc.height = 0.02
		var dark := StandardMaterial3D.new()
		dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dark.albedo_color = Color(0, 0, 0, 0.5)
		_spot = WorldLook.mesh(self, disc, Vector3.ZERO, dark)
		_spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_physics_process(0.0)

	func _physics_process(delta: float) -> void:
		if landed:
			return
		_t = minf(_t + delta / OrcCatapult.FLIGHT, 1.0)
		_ball.global_position = from.lerp(to, _t) + Vector3(0, 150.0 * _t * (1.0 - _t), 0)
		_ball.rotation += Vector3(3.0, 1.0, 0.0) * delta
		_spot.global_position = to + Vector3(0, 0.12, 0)
		var wide := lerpf(0.4, OrcCatapult.BLAST, _t)
		_spot.scale = Vector3(wide, 1.0, wide)
		if _t >= 1.0:
			_land()

	func _land() -> void:
		landed = true
		_spot.visible = false
		_ball.global_position = to + Vector3(0, 0.1, 0)
		for n: Node3D in get_tree().get_nodes_in_group("npcs") + get_tree().get_nodes_in_group("player"):
			var off := n.global_position - to
			if off.length() < OrcCatapult.BLAST and n.has_method("take_hit"):
				off.y = 0.0
				var hit := Hit.make(OrcCatapult.DAMAGE, off.normalized() * 6.0 + Vector3.UP * 2.0, null, "enemy")
				hit.knockdown = true
				n.call("take_hit", hit)
		var dust := GPUParticles3D.new()
		dust.one_shot = true
		dust.explosiveness = 0.95
		dust.amount = 22
		dust.lifetime = 1.6
		var m := ParticleProcessMaterial.new()
		m.direction = Vector3.UP
		m.spread = 65.0
		m.initial_velocity_min = 2.0
		m.initial_velocity_max = 6.5
		m.gravity = Vector3(0, -4.5, 0)
		m.scale_min = 0.5
		m.scale_max = 1.3
		m.color = Color(0.2, 0.17, 0.14, 0.8)
		dust.process_material = m
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 1.5
		quad.material = OrcLook.puff_material()
		dust.draw_pass_1 = quad
		add_child(dust)
		dust.global_position = to + Vector3(0, 0.3, 0)
		dust.emitting = true
		var t := create_tween()
		t.tween_interval(7.0)
		t.tween_property(_ball, "position:y", _ball.position.y - 1.6, 1.5)
		t.tween_callback(queue_free)
