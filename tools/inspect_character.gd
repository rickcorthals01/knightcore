extends SceneTree
## Prints the bones, meshes and animations of the Meshy character files.

func _init() -> void:
	var s: Node = load("res://assets/characters/humblehero/humblehero.glb").instantiate()
	_walk(s, 0)
	var sk := _find(s, "Skeleton3D") as Skeleton3D
	if sk:
		var names := []
		for i in sk.get_bone_count():
			names.append("%d:%s(p%d)" % [i, sk.get_bone_name(i), sk.get_bone_parent(i)])
		print("BONES ", sk.get_bone_count(), " ", " ".join(names))
		var head := sk.find_bone("Head")
		if head >= 0:
			print("head global rest ", sk.get_bone_global_rest(head).origin)
	var aabb := AABB()
	for m in s.find_children("*", "MeshInstance3D", true, false):
		aabb = (m as MeshInstance3D).get_aabb()
		print("mesh ", m.name, " aabb ", aabb, " surfaces ", (m as MeshInstance3D).mesh.get_surface_count())
	for f in ["walk", "run", "idle", "jab_left", "slash", "block", "stand_up", "death"]:
		var a: Node = load("res://assets/characters/humblehero/anims/%s.glb" % f).instantiate()
		var ap := _find(a, "AnimationPlayer") as AnimationPlayer
		if ap:
			for n in ap.get_animation_list():
				var anim := ap.get_animation(n)
				print("ANIM ", f, " -> '", n, "' len ", anim.length, " tracks ", anim.get_track_count(), " first ", anim.track_get_path(0) if anim.get_track_count() else "")
		a.free()
	for f in ["hair_short", "beard_full"]:
		var h: Node = load("res://assets/characters/hair/%s.glb" % f).instantiate()
		for m in h.find_children("*", "MeshInstance3D", true, false):
			print("HAIR ", f, " aabb ", (m as MeshInstance3D).get_aabb(), " xform ", (m as Node3D).transform)
		h.free()
	s.free()
	quit()


func _walk(n: Node, d: int) -> void:
	if d < 4:
		print("  ".repeat(d), n.name, " [", n.get_class(), "]", (" pos %s" % (n as Node3D).transform) if n is Node3D and d < 3 else "")
	for c in n.get_children():
		_walk(c, d + 1)


func _find(n: Node, cls: String) -> Node:
	var r := n.find_children("*", cls, true, false)
	return r[0] if r.size() > 0 else null
