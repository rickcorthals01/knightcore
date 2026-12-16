class_name MeshMerge
extends RefCounted
## Fewer draw calls (Phase 21): the static grey-box meshes of a level are merged into one mesh per
## kind of material per patch of ground. Each box keeps its colour as vertex colours, so houses of
## different colours still merge. Collision stays as it was; only the visible meshes are merged.
## Anything that moves, lights up or is used is left alone: nodes with a script of their own
## (doors, lamps, counters, beds, people, cars...), bodies that move, and the "no_merge" group.
##   var groups := MeshMerge.collect(root, 40.0)
##   for g in groups: MeshMerge.merge(root, g)

## Shared vertex-colour materials, one per kind (texture, triplanar, roughness...).
static var _materials: Dictionary = {}


## Finds what can be merged under root, grouped by patch (cell metres across), kind and shadow.
static func collect(root: Node3D, cell: float) -> Array:
	var inv := root.global_transform.affine_inverse()
	var groups: Dictionary = {}
	var stack: Array[Node] = []
	for c in root.get_children():
		stack.append(c)
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.get_script() != null or n.is_in_group("no_merge") or n is CharacterBody3D or n is RigidBody3D \
				or n is AnimatableBody3D or n is VehicleBody3D or n is Area3D:
			continue
		if n is Node3D and not (n as Node3D).visible:
			continue
		for c in n.get_children():
			stack.append(c)
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		var mat := mi.material_override as StandardMaterial3D
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.vertex_color_use_as_albedo:
			continue
		# A material marked "merge_shared" (lit windows) is kept as it is, so changing it still
		# changes every mesh; other glowing materials are left alone.
		var shared := mat.has_meta("merge_shared")
		if mat.emission_enabled and not shared:
			continue
		var kind := ("shared%d" % mat.get_instance_id()) if shared else _kind(mat)
		var xf := inv * mi.global_transform
		var key := "%d,%d,%s,%d,%d" % [floori(xf.origin.x / cell), floori(xf.origin.z / cell), kind, mi.cast_shadow, roundi(mi.visibility_range_end)]
		if not groups.has(key):
			groups[key] = {"material": mat if shared else _material_for(kind, mat), "shadow": mi.cast_shadow, "range": mi.visibility_range_end,
				"margin": cell * 0.5, "parts": []}
		groups[key].parts.append([mi, xf, mat.albedo_color])
	return groups.values().filter(func(g: Dictionary) -> bool: return g.parts.size() > 1)


## Builds one group's merged mesh under root and frees the meshes it replaces.
static func merge(root: Node3D, group: Dictionary) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var uvs := PackedVector2Array()
	var like := group.material as StandardMaterial3D
	var keep_uvs := like.albedo_texture != null and not like.uv1_triplanar
	for part: Array in group.parts:
		var mi: MeshInstance3D = part[0]
		if not is_instance_valid(mi):
			continue
		var xf: Transform3D = part[1]
		var color: Color = part[2]
		var arrays := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var nm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var base := verts.size()
		if keep_uvs:
			var uv: Variant = arrays[Mesh.ARRAY_TEX_UV]
			if uv == null:
				uv = PackedVector2Array()
				uv.resize(v.size())
			uvs.append_array(uv)
		var nb := xf.basis.inverse().transposed()
		for i in v.size():
			verts.append(xf * v[i])
			normals.append((nb * nm[i]).normalized() if i < nm.size() else Vector3.UP)
			colors.append(color)
		if ix.is_empty():
			for i in v.size():
				indices.append(base + i)
		else:
			for i in ix:
				indices.append(base + i)
	if verts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	if keep_uvs:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var merged := MeshInstance3D.new()
	merged.name = "Merged"
	merged.mesh = mesh
	merged.material_override = group.material
	merged.cast_shadow = group.shadow
	# Details that only show up close still do; the patch is measured from its middle, so a little further.
	if group.range > 0.0:
		merged.visibility_range_end = group.range + group.margin
	root.add_child(merged)
	for part: Array in group.parts:
		if is_instance_valid(part[0]):
			(part[0] as Node).queue_free()


## What has to match for two materials to merge (everything but the colour).
static func _kind(m: StandardMaterial3D) -> String:
	return "%d|%s|%s|%s|%.2f|%.2f|%d|%d" % [m.albedo_texture.get_instance_id() if m.albedo_texture else 0,
		m.uv1_triplanar, m.uv1_world_triplanar, m.uv1_scale, m.roughness, m.metallic, m.shading_mode, m.cull_mode]


static func _material_for(kind: String, like: StandardMaterial3D) -> StandardMaterial3D:
	if not _materials.has(kind):
		var m := like.duplicate() as StandardMaterial3D
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		_materials[kind] = m
	return _materials[kind]
