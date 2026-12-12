extends Area3D
## One blob of projectile vomit. Flies in an arc; the first blob to hit something that can take
## it (has take_vomit) applies the effect. Blobs that land leave a small puddle for a while.

var effect: Dictionary = {}
## Shared by every blob of one vomit, so the effect only lands once.
var shared: Dictionary = {}
var source: Node = null
var velocity: Vector3 = Vector3.ZERO
var radius: float = 0.08

var _landed := false
var _age := 0.0
var _mesh: MeshInstance3D


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	add_child(shape)
	_mesh = MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	_mesh.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.65, 0.15)
	mat.roughness = 0.2
	_mesh.material_override = mat
	add_child(_mesh)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	if _landed:
		if _age > 20.0:
			queue_free()
		return
	velocity.y -= 9.8 * delta
	global_position += velocity * delta
	if _age > 4.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _landed or body == source:
		return
	if body.has_method("take_vomit") and not shared.get("hit", false):
		shared["hit"] = true
		body.take_vomit(effect)
	_land()


func _land() -> void:
	_landed = true
	_age = 0.0
	set_deferred("monitoring", false)
	# Splat into a flat puddle.
	_mesh.scale = Vector3(2.2, 0.15, 2.2)
