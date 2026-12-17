class_name SwampBird
extends Crow
## The Mud Swamps' birds. Herons stand where you can wade; magpies sit round their nest. Like crows,
## they fly up when you come close and are back once you've gone.

var kind := "heron"


static func bird(kind_: String, at: Vector3, yaw: float) -> SwampBird:
	var b := SwampBird.new()
	b.kind = kind_
	b.name = kind_.capitalize()
	b.position = at
	b.rotation.y = yaw
	b._home = at
	return b


func _ready() -> void:
	var k := OrcKit.new(self, name)
	k.see = 130.0
	var tall := 0.0
	var mats := {"white": WorldLook.material("plaster", 1.0, Color(0.95, 0.97, 1.0), true), "grey": WorldLook.material("plaster", 1.0, Color(0.42, 0.5, 0.6), true)}
	if kind == "heron":
		tall = 0.95
		k.ball(Vector3(0, 1.05, 0.05), Vector3(0.17, 0.18, 0.36), "grey", 9, 6, Vector3(0.25, 0, 0))
		k.bent([Vector3(0, 1.12, -0.22), Vector3(0, 1.32, -0.42), Vector3(0, 1.55, -0.3), Vector3(0, 1.8, -0.38)], [0.08, 0.06, 0.05, 0.05], "white", 7)
		k.ball(Vector3(0, 1.84, -0.42), Vector3(0.07, 0.065, 0.11), "white", 8, 5)
		k.log_(Vector3(0, 1.83, -0.5), Vector3(0, 1.78, -0.86), 0.028, "yellow", 0.0, 5)
		k.log_(Vector3(0, 1.88, -0.36), Vector3(0, 1.86, -0.12), 0.02, "black", 0.0, 4)
		for s: float in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.055, 1.86, -0.46), Vector3.ONE * 0.014, "black", 4, 3)
			k.log_(Vector3(s * 0.06, 0.95, 0.05), Vector3(s * 0.07, -0.2, 0.02), 0.018, "yellow", -1.0, 4)
	else:
		k.ball(Vector3(0, 0.18, 0.0), Vector3(0.09, 0.09, 0.16), "black", 8, 5)
		k.ball(Vector3(0, 0.155, -0.02), Vector3(0.085, 0.075, 0.12), "white", 8, 5)
		k.ball(Vector3(0, 0.29, -0.14), Vector3(0.06, 0.06, 0.075), "black", 7, 5)
		k.log_(Vector3(0, 0.28, -0.2), Vector3(0, 0.265, -0.29), 0.018, "black", 0.0, 4)
		k.box(Vector3(0, 0.2, 0.28), Vector3(0.05, 0.02, 0.34), "blue", Vector3(-0.2, 0, 0))
		for s: float in [-1.0, 1.0]:
			k.log_(Vector3(s * 0.035, 0.1, 0), Vector3(s * 0.035, 0.0, 0), 0.01, "black", -1.0, 3)
	k.done(mats)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var big := 2.3 if kind == "heron" else 0.9
	for v: Vector3 in [Vector3(0, 0, -0.1), Vector3(0.28, 0, -0.14), Vector3(0.24, 0, 0.14), Vector3(0, 0, -0.1), Vector3(0.24, 0, 0.14), Vector3(0, 0, 0.2), Vector3(0.28, 0, -0.14), Vector3(0.52, 0, 0.04), Vector3(0.24, 0, 0.14)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v * big)
	var feather := StandardMaterial3D.new()
	feather.albedo_color = Color(0.42, 0.5, 0.6) if kind == "heron" else Color(0.12, 0.14, 0.2)
	feather.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := st.commit()
	for s: float in [-1.0, 1.0]:
		var wing := WorldLook.mesh(self, mesh, Vector3(s * 0.08, tall + 0.2, 0), feather)
		wing.scale.x = s
		wing.visible = false
		_wings.append(wing)
