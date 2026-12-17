class_name OldTurtle
extends AnimatableBody3D
## The Old Turtle (Mud Swamps): so big that its back is a bridge. Every third day it lies out in the
## crocodiles' lake instead. It only moves when you aren't looking.

var _head: Node3D
var _time := 0.0


## Its back: a low dome, gentle enough to walk up. Height above its middle.
const WIDE := 8.3
const LONG := 11.4
const TALL := 6.0
const DOWN := -4.1


static func _back(p: Vector2) -> float:
	return DOWN + TALL * sqrt(maxf(0.0, 1.0 - (p.x / WIDE) ** 2 - (p.y / LONG) ** 2))


static func place_today() -> Vector2:
	return SwampLand.TURTLE_AWAY if Clock.day % 3 == 0 else SwampLand.TURTLE


func _ready() -> void:
	name = "OldTurtle"
	sync_to_physics = false
	var k := OrcKit.new(self, "Turtle")
	# Its long side lies across the stream (local z).
	k.ball(Vector3(0, DOWN, 0), Vector3(WIDE, TALL, LONG), "shell", 18, 14)
	k.ball(Vector3(0, -0.75, 0), Vector3(6.9, 0.5, 9.4), "rim", 18, 5)
	for i in 9:  # the plates on its back
		var at: Vector2 = [Vector2(0, 0), Vector2(0, 3.6), Vector2(0, -3.6), Vector2(3.0, 1.8), Vector2(-3.0, 1.8), Vector2(3.0, -1.8), Vector2(-3.0, -1.8), Vector2(0, 6.2), Vector2(0, -6.2)][i]
		k.ball(Vector3(at.x, _back(at) - 0.1, at.y), Vector3(1.45, 0.22, 1.6), "plate", 6, 4, Vector3(at.y * 0.06, 0, -at.x * 0.1))
	for s: float in [-1.0, 1.0]:
		for z: float in [-5.4, 5.2]:
			k.ball(Vector3(s * 6.2, -0.95, z), Vector3(2.4, 0.6, 1.4), "skin", 9, 5, Vector3(0, s * z * 0.08, 0))
	k.ball(Vector3(0, -0.95, 9.4), Vector3(0.6, 0.35, 1.5), "skin", 7, 4)
	k.done(_mats())
	_head = Node3D.new()
	_head.position = Vector3(0, -0.3, -8.4)
	add_child(_head)
	var h := OrcKit.new(_head, "TurtleHead")
	h.bent([Vector3(0, -0.4, 0.8), Vector3(0, 0.0, -1.0), Vector3(0, 0.9, -2.2)], [1.1, 0.9, 0.8], "skin", 10)
	h.ball(Vector3(0, 1.2, -2.9), Vector3(0.95, 0.85, 1.25), "skin", 11, 7)
	h.box(Vector3(0, 0.95, -4.0), Vector3(0.95, 0.12, 0.3), "dark")
	for s: float in [-1.0, 1.0]:
		h.ball(Vector3(s * 0.78, 1.45, -3.35), Vector3.ONE * 0.2, "yellow", 7, 5)
		h.ball(Vector3(s * 0.92, 1.47, -3.42), Vector3.ONE * 0.1, "black", 5, 4)
		h.ball(Vector3(s * 0.8, 1.66, -3.35), Vector3(0.24, 0.1, 0.26), "skin", 6, 4)
	h.done(_mats())
	var tuft: Array = []
	for i in 14:
		var p := Vector2.from_angle(i * 2.4) * 0.95 * sqrt(i)
		tuft.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * (0.5 + 0.1 * (i % 4))), Vector3(p.x, _back(p) - 0.05, p.y)))
	WorldLook.many(self, WorldLook.tuft_mesh(), tuft, WorldLook.leaf_material(Color(0.7, 0.85, 0.45), 0.0, "tuft"), false, 60.0)
	var points := PackedVector3Array()
	for j in 8:
		for i in 16:
			var p := Vector2.from_angle(TAU * i / 16.0) * Vector2(WIDE, LONG) * (j / 8.0)
			points.append(Vector3(p.x, _back(p), p.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var col := CollisionShape3D.new()
	col.shape = shape
	add_child(col)
	lie_down()


func _mats() -> Dictionary:
	return {"shell": WorldLook.material("mud", 2.4, Color(0.85, 0.78, 0.5)), "plate": WorldLook.material("dead_wood", 1.8, Color(0.5, 0.45, 0.3)), "rim": WorldLook.material("moss", 1.8, Color(1.5, 1.5, 0.9)),
		"skin": WorldLook.material("dead_wood", 1.5, Color(0.5, 0.58, 0.36))}


## Lies where it should today.
func lie_down() -> void:
	var p := place_today()
	position = SwampLand.level(p, SwampLand.WATER + 0.25)
	rotation.y = 0.12 if p == SwampLand.TURTLE else 1.2


func _physics_process(delta: float) -> void:
	_time += delta
	_head.rotation = Vector3(sin(_time * 0.35) * 0.07, sin(_time * 0.21) * 0.35, 0)
	if SwampLand.to_map(global_position).distance_to(place_today()) > 1.0:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player == null or player.global_position.distance_to(global_position) > 80.0:
			lie_down()
