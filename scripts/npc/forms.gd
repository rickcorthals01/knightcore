class_name Forms
extends RefCounted
## Bodies that aren't people (Phase 29): giant spiders, the Broodmother, and the true forms that
## Corruption brings out. Plain shapes until we design the models. NPC.set_form() wears one.

## kind -> name, health, damage, speed, reach (metres; far = it shoots) and bolt colour.
const STATS := {
	"spider": {"name": "Giant Spider", "health": 60.0, "damage": 9.0, "speed": 5.5, "reach": 1.9},
	"broodmother": {"name": "Broodmother", "health": 420.0, "damage": 20.0, "speed": 4.5, "reach": 3.2},
	"wolf": {"name": "Wolf", "health": 45.0, "damage": 8.0, "speed": 6.2, "reach": 1.8},
	"boar": {"name": "Boar", "health": 70.0, "damage": 12.0, "speed": 5.2, "reach": 1.8},
	"slug": {"name": "Slug", "health": 90.0, "damage": 12.0, "speed": 2.5, "reach": 9.0, "bolt": Color(0.5, 0.9, 0.15)},
	"demon": {"name": "Demon", "health": 220.0, "damage": 26.0, "speed": 6.0, "reach": 2.2},
	"leadhead": {"name": "Leadhead", "health": 180.0, "damage": 18.0, "speed": 4.0, "reach": 2.0},
	"succubus": {"name": "Succubus", "health": 110.0, "damage": 5.0, "speed": 5.5, "reach": 10.0, "bolt": Color(0.95, 0.3, 0.7)},
}
const STONE_TIME := 5.0


## The true form Corruption brings out: women become succubi, the rest go by Resolve.
static func true_form(n: NPC) -> String:
	if String(n.look.get("body", "male")) == "female":
		return "succubus"
	match n.resolve:
		NPC.Resolve.COWARDLY: return "slug"
		NPC.Resolve.AGGRESSIVE: return "leadhead"
	return "demon"


static func make(kind: String) -> Node3D:
	var f := Node3D.new()
	f.name = "Form"
	match kind:
		"spider", "broodmother":
			var c := Color(0.13, 0.1, 0.12) if kind == "spider" else Color(0.22, 0.06, 0.1)
			_ball(f, Vector3(0, 0.6, 0.35), 0.45, c)
			_ball(f, Vector3(0, 0.55, -0.3), 0.28, c.lightened(0.08))
			for x: float in [-0.1, 0.1]:
				_ball(f, Vector3(x, 0.65, -0.55), 0.05, Color(0.9, 0.1, 0.1))
				_box(f, Vector3(x, 0.35, -0.55), Vector3(0.05, 0.22, 0.05), Color(0.85, 0.82, 0.7))
			for side: float in [-1.0, 1.0]:
				for i in 4:
					_box(f, Vector3(side * 0.6, 0.6, -0.35 + i * 0.25), Vector3(0.8, 0.06, 0.06), c, side * 0.5)
					_box(f, Vector3(side * 1.05, 0.38, -0.35 + i * 0.25), Vector3(0.06, 0.8, 0.06), c, side * 0.25)
			if kind == "broodmother":
				f.scale = Vector3.ONE * 2.4
		"wolf", "boar":
			var wolf := kind == "wolf"
			var c := Color(0.36, 0.36, 0.4) if wolf else Color(0.33, 0.23, 0.16)
			var wide := 0.36 if wolf else 0.56
			_box(f, Vector3(0, 0.68, 0.1), Vector3(wide, 0.42 if wolf else 0.58, 1.1), c)
			_box(f, Vector3(0, 0.88 if wolf else 0.68, -0.62), Vector3(0.3, 0.3, 0.36), c.lightened(0.08))
			_box(f, Vector3(0, 0.82 if wolf else 0.6, -0.9), Vector3(0.16, 0.14, 0.26), c.darkened(0.25))
			for side: float in [-1.0, 1.0]:
				_box(f, Vector3(side * 0.1, 1.08 if wolf else 0.87, -0.55), Vector3(0.07, 0.16, 0.05), c.darkened(0.2))
				for z: float in [-0.32, 0.52]:
					_box(f, Vector3(side * (wide * 0.5 - 0.06), 0.24, z), Vector3(0.1, 0.5, 0.11), c.darkened(0.15))
				if wolf:
					_ball(f, Vector3(side * 0.09, 0.95, -0.81), 0.03, Color(0.95, 0.8, 0.2))
				else:
					_box(f, Vector3(side * 0.11, 0.62, -1.0), Vector3(0.04, 0.18, 0.04), Color(0.92, 0.9, 0.8), side * -0.3)
			_box(f, Vector3(0, 0.8, 0.78), Vector3(0.1, 0.1, 0.35 if wolf else 0.12), c)
		"slug":
			var c := Color(0.45, 0.6, 0.2)
			for i in 4:
				_ball(f, Vector3(0, 0.35, -0.6 + i * 0.4), 0.4 - i * 0.05, c)
			for x: float in [-0.15, 0.15]:
				_box(f, Vector3(x, 0.85, -0.75), Vector3(0.05, 0.4, 0.05), c)
		"demon":
			var c := Color(0.55, 0.08, 0.06)
			_box(f, Vector3(0, 1.3, 0), Vector3(0.9, 1.0, 0.5), c)
			_ball(f, Vector3(0, 2.05, 0), 0.28, c)
			for side: float in [-1.0, 1.0]:
				_box(f, Vector3(side * 0.25, 0.4, 0), Vector3(0.28, 0.85, 0.3), c)
				_box(f, Vector3(side * 0.62, 1.2, 0), Vector3(0.24, 1.1, 0.26), c)
				_box(f, Vector3(side * 0.2, 2.4, 0), Vector3(0.08, 0.4, 0.08), Color(0.15, 0.1, 0.1), side * -0.4)
		"leadhead":
			_box(f, Vector3(0, 1.0, 0), Vector3(0.6, 0.8, 0.35), Color(0.4, 0.35, 0.3))
			_ball(f, Vector3(0, 1.9, 0), 0.6, Color(0.5, 0.5, 0.52))
			for side: float in [-1.0, 1.0]:
				_box(f, Vector3(side * 0.17, 0.3, 0), Vector3(0.2, 0.6, 0.22), Color(0.25, 0.22, 0.2))
				_box(f, Vector3(side * 0.42, 1.0, 0), Vector3(0.16, 0.75, 0.18), Color(0.4, 0.35, 0.3))
		"succubus":
			var c := Color(0.45, 0.1, 0.3)
			_box(f, Vector3(0, 1.0, 0), Vector3(0.45, 1.3, 0.3), c)
			_ball(f, Vector3(0, 1.85, 0), 0.22, c.lightened(0.25))
			for side: float in [-1.0, 1.0]:
				_box(f, Vector3(side * 0.7, 1.5, 0.2), Vector3(1.0, 0.7, 0.05), c.darkened(0.4), side * 0.4)
				_box(f, Vector3(side * 0.13, 2.1, 0), Vector3(0.05, 0.25, 0.05), Color(0.1, 0.05, 0.08), side * -0.4)
	return f


static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, roll: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation.z = roll
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	parent.add_child(mi)


static func _ball(parent: Node3D, at: Vector3, r: float, color: Color) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	_mesh(parent, m, at, color, 0.0)


static func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color, roll: float = 0.0) -> void:
	var m := BoxMesh.new()
	m.size = size
	_mesh(parent, m, at, color, roll)
