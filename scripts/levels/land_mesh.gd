class_name LandMesh
extends RefCounted
## Turns a grid of heights into ground you see and stand on, in pieces so what's behind you isn't drawn.

const SIZE := 42


## corner: the first grid point (world, its y is height 0). breathe: called between the pieces.
static func build(parent: Node3D, corner: Vector3, step: float, nx: int, ny: int, ground: PackedFloat32Array, mat: Material, breathe: Callable) -> void:
	var body := StaticBody3D.new()
	body.name = "LandCollision"
	parent.add_child(body)
	for cj in ceili((ny - 1) / float(SIZE)):
		for ci in ceili((nx - 1) / float(SIZE)):
			var i0 := ci * SIZE
			var j0 := cj * SIZE
			var i1 := mini(i0 + SIZE, nx - 1)
			var j1 := mini(j0 + SIZE, ny - 1)
			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var index := PackedInt32Array()
			var wide := i1 - i0 + 1
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var k := j * nx + i
					verts.append(Vector3(corner.x + i * step, corner.y + ground[k], corner.z + j * step))
					normals.append(Vector3(ground[k - 1 if i > 0 else k] - ground[k + 1 if i < nx - 1 else k], step * 2.0, ground[k - nx if j > 0 else k] - ground[k + nx if j < ny - 1 else k]).normalized())
			for j in j1 - j0:
				for i in i1 - i0:
					var a := j * wide + i
					for v: int in [a, a + 1, a + wide, a + 1, a + wide + 1, a + wide]:
						index.append(v)
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_INDEX] = index
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var land := MeshInstance3D.new()
			land.name = "Land"
			land.mesh = mesh
			land.material_override = mat
			parent.add_child(land)
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(mesh.get_faces())
			shape.backface_collision = true
			var col := CollisionShape3D.new()
			col.shape = shape
			body.add_child(col)
			await breathe.call()
