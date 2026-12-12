class_name Mannequin
extends RefCounted
## The placeholder person: a box mannequin, about 1.75 m tall. Builds the standing body (with pivots
## at the shoulders, elbows, hips, knees and neck, so code can swing arms and legs), and turns it
## into a ragdoll: one rigid body per part, joined at those pivots.
## Phase 8 swaps this for real characters with skeletons. Code outside only calls
## build() and make_ragdoll(), so nothing else changes then.

## Part -> [parent part, pivot position (from the feet, standing), box size, centre offset from the
## pivot, colour slot]. Colour slots: "skin", "top", "legs".
const PARTS := {
	"hips": ["", Vector3(0, 0.95, 0), Vector3(0.34, 0.2, 0.2), Vector3.ZERO, "legs"],
	"chest": ["hips", Vector3(0, 1.05, 0), Vector3(0.4, 0.42, 0.22), Vector3(0, 0.22, 0), "top"],
	"head": ["chest", Vector3(0, 1.49, 0), Vector3(0.24, 0.26, 0.24), Vector3(0, 0.15, 0), "skin"],
	"upper_arm_l": ["chest", Vector3(-0.26, 1.44, 0), Vector3(0.1, 0.3, 0.1), Vector3(0, -0.14, 0), "top"],
	"forearm_l": ["upper_arm_l", Vector3(-0.26, 1.15, 0), Vector3(0.09, 0.3, 0.09), Vector3(0, -0.14, 0), "skin"],
	"upper_arm_r": ["chest", Vector3(0.26, 1.44, 0), Vector3(0.1, 0.3, 0.1), Vector3(0, -0.14, 0), "top"],
	"forearm_r": ["upper_arm_r", Vector3(0.26, 1.15, 0), Vector3(0.09, 0.3, 0.09), Vector3(0, -0.14, 0), "skin"],
	"thigh_l": ["hips", Vector3(-0.1, 0.86, 0), Vector3(0.14, 0.42, 0.14), Vector3(0, -0.2, 0), "legs"],
	"shin_l": ["thigh_l", Vector3(-0.1, 0.44, 0), Vector3(0.12, 0.42, 0.12), Vector3(0, -0.21, 0), "legs"],
	"thigh_r": ["hips", Vector3(0.1, 0.86, 0), Vector3(0.14, 0.42, 0.14), Vector3(0, -0.2, 0), "legs"],
	"shin_r": ["thigh_r", Vector3(0.1, 0.44, 0), Vector3(0.12, 0.42, 0.12), Vector3(0, -0.21, 0), "legs"],
}
const MASS := {"hips": 10.0, "chest": 16.0, "head": 5.0, "upper_arm_l": 2.5, "forearm_l": 2.0,
	"upper_arm_r": 2.5, "forearm_r": 2.0, "thigh_l": 6.0, "shin_l": 4.0, "thigh_r": 6.0, "shin_r": 4.0}
## How far each joint may swing, in degrees.
const SWING := {"chest": 25.0, "head": 35.0, "upper_arm_l": 80.0, "upper_arm_r": 80.0, "forearm_l": 70.0,
	"forearm_r": 70.0, "thigh_l": 55.0, "thigh_r": 55.0, "shin_l": 60.0, "shin_r": 60.0}
const SKIN := Color(0.86, 0.66, 0.52)
## Ragdoll parts: their own collision layer. They land on the world (layer 1) and each other,
## and get pushed around by people, but people walk through them.
const RAGDOLL_LAYER := 8


## Builds the standing body under parent. Returns part name -> pivot Node3D (each has a "Mesh" child).
static func build(parent: Node3D, top: Color, legs: Color) -> Dictionary:
	var pivots := {}
	var mats := {"skin": _mat(SKIN), "top": _mat(top), "legs": _mat(legs)}
	for part: String in PARTS:
		var def: Array = PARTS[part]
		var pivot := Node3D.new()
		pivot.name = part
		var parent_part: String = def[0]
		if parent_part == "":
			pivot.position = def[1]
			parent.add_child(pivot)
		else:
			pivot.position = def[1] - (PARTS[parent_part][1] as Vector3)
			(pivots[parent_part] as Node3D).add_child(pivot)
		var mesh := MeshInstance3D.new()
		mesh.name = "Mesh"
		var box := BoxMesh.new()
		box.size = def[2]
		mesh.mesh = box
		mesh.position = def[3]
		mesh.material_override = mats[def[4]]
		pivot.add_child(mesh)
		pivots[part] = pivot
	return pivots


## Turns the standing body into a ragdoll at its current pose, moving at velocity, with push added.
## Returns the ragdoll root (free it to remove the ragdoll). Its "hips" child tells you where it lies.
static func make_ragdoll(world: Node, pivots: Dictionary, velocity: Vector3, push: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Ragdoll"
	world.add_child(root)
	var bodies := {}
	for part: String in PARTS:
		var def: Array = PARTS[part]
		var mesh: MeshInstance3D = (pivots[part] as Node3D).get_node("Mesh")
		var body := RigidBody3D.new()
		body.name = part
		body.mass = MASS[part]
		body.collision_layer = RAGDOLL_LAYER
		body.collision_mask = 1 | RAGDOLL_LAYER
		body.linear_damp = 0.2
		body.angular_damp = 2.0
		body.continuous_cd = true
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = def[2]
		col.shape = shape
		body.add_child(col)
		var vis := MeshInstance3D.new()
		vis.mesh = mesh.mesh
		vis.material_override = mesh.material_override
		body.add_child(vis)
		root.add_child(body)
		body.global_transform = mesh.global_transform
		body.linear_velocity = velocity
		bodies[part] = body
	# Joints at the pivots.
	for part: String in PARTS:
		var parent_part: String = PARTS[part][0]
		if parent_part == "":
			continue
		var joint := ConeTwistJoint3D.new()
		root.add_child(joint)
		var pivot: Node3D = pivots[part]
		# The cone points along the limb (down for arms and legs, up for the head and chest).
		var along := Vector3.UP if part in ["chest", "head"] else Vector3.DOWN
		var basis_world := pivot.global_basis.orthonormalized()
		joint.global_transform = Transform3D(_basis_x_along(basis_world * along), pivot.global_position)
		joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(SWING[part]))
		joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(15.0))
		joint.node_a = joint.get_path_to(bodies[parent_part])
		joint.node_b = joint.get_path_to(bodies[part])
	# The push hits the chest and hips hardest, like being shoved.
	for part: String in bodies:
		var share := 0.35 if part in ["chest", "hips"] else 0.03
		(bodies[part] as RigidBody3D).apply_central_impulse(push * MASS[part] * (share / 0.35) * 0.9)
	return root


## Where a ragdoll lies (its hips), for getting back up.
static func ragdoll_position(ragdoll: Node3D) -> Vector3:
	return (ragdoll.get_node("hips") as Node3D).global_position


## Pushes a ragdoll that's already lying there (a kick, a blast).
static func push_ragdoll(ragdoll: Node3D, push: Vector3) -> void:
	for body in ragdoll.get_children():
		if body is RigidBody3D:
			(body as RigidBody3D).apply_central_impulse(push * (body as RigidBody3D).mass * 0.6)


## A basis whose X axis points along dir (cone-twist joints swing around their X axis).
static func _basis_x_along(dir: Vector3) -> Basis:
	var x := dir.normalized()
	var helper := Vector3.FORWARD if absf(x.dot(Vector3.UP)) > 0.9 else Vector3.UP
	var z := x.cross(helper).normalized()
	var y := z.cross(x).normalized()
	return Basis(x, y, z)


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m
