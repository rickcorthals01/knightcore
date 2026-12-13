class_name Apple
extends RigidBody3D
## An apple lying about (Phase 26): Transfiguration turns it into a chicken, Teleport moves it.

func _ready() -> void:
	add_to_group("apples")
	add_to_group("teleportable")
	mass = 0.2
	var col := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.12
	col.shape = s
	add_child(col)
	var mesh := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.12
	m.height = 0.22
	mesh.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.1, 0.1)
	mesh.material_override = mat
	add_child(mesh)
	var stalk := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.01
	c.bottom_radius = 0.01
	c.height = 0.06
	stalk.mesh = c
	stalk.position.y = 0.12
	var brown := StandardMaterial3D.new()
	brown.albedo_color = Color(0.35, 0.22, 0.1)
	stalk.material_override = brown
	add_child(stalk)
