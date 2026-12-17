class_name RoadEvent
extends Node3D
## One thing that happens on the road (RoadEvents makes it). `s` is where along the road, `way` which way
## you're driving (1 to the City, -1 to Smalltowne), `visit` how often you met it before.

var id := ""
var s := 0.0
var way := 1
var visit := 0
var player: Player
## You came close enough to see what it was.
var met := false
## Nothing more happens here: it goes once you've left.
var over := false


func _ready() -> void:
	add_to_group("hears_horn")
	build()


func build() -> void:
	pass


## Is it still busy with you, wherever you are (someone sits in your car)?
func keeps_going() -> bool:
	return false


## Called when it's cleared away: what to keep for next time.
func remember() -> void:
	pass


func hear_horn(_car: Car) -> void:
	pass


## A spot on the ground: `along` metres past the event as you drive, `side` metres to your right.
func spot(along: float, side: float) -> Vector3:
	var at := s + along * way
	var u := side * way
	var p := RoadPath.point(at, u)
	p.y = RoadRegion.height(at, u) + 0.02
	return p


## The yaw of someone at `at` who looks at `to` (people face -z).
static func facing(at: Vector3, to: Vector3) -> float:
	return atan2(at.x - to.x, at.z - to.z)


func put_person(n: NPC, along: float, side: float, look_along: float, look_side: float) -> void:
	add_child(n)
	var p := spot(along, side)
	n.place_at(p, facing(p, spot(look_along, look_side)))
	n.add_to_group("car_talk")


func say(n: NPC, line: String) -> void:
	if is_instance_valid(n) and not n.is_down() and is_instance_valid(player):
		(player.get_node("TalkUI") as TalkUI).show_bubble(n, line, 45.0)


func tell(text: String) -> void:
	player.get_node("HUD").notify(text)


func talking() -> bool:
	return is_instance_valid(player) and (player.get_node("TalkUI") as TalkUI).is_talking()


## Where you are from here, along the road and across it (as you drive: - is before it).
func you_at() -> Vector2:
	var l := RoadPath.local_of(player.global_position)
	return Vector2((l.x - s) * way, l.y * way)


func distance() -> float:
	return player.global_position.distance_to(RoadPath.centre(s))


## A lantern on a pole, so you see it through the mist from far off.
func lantern(at: Vector3, color: Color, high: float = 2.2) -> void:
	var k := OrcKit.new(self, "Lantern")
	k.put(at, 0.0)
	k.log_(Vector3.ZERO, Vector3(0, high, 0), 0.04, "dark")
	k.done()
	var ball := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.24
	m.height = 0.48
	ball.mesh = m
	ball.material_override = OrcKit.glow(color, 5.0)
	add_child(ball)
	ball.global_position = at + Vector3.UP * (high + 0.1)
	var halo := OmniLight3D.new()
	halo.light_color = color
	halo.light_energy = 2.5
	halo.light_volumetric_fog_energy = 4.0
	halo.omni_range = 7.0
	add_child(halo)
	halo.global_position = ball.global_position


## A parked car, half on the grass. Just for show.
func parked_car(along: float, side: float, paint: Color, turn: float = 0.0) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var f := RoadPath.forward(s + along * way) * way
	body.global_transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z) + turn), spot(along, side))
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.2, Car.LENGTH)
	col.shape = box
	col.position.y = 0.8
	body.add_child(col)
	if ResourceLoader.exists(Car.BODY_SCENE):
		var model: Node3D = (load(Car.BODY_SCENE) as PackedScene).instantiate()
		body.add_child(model)
		Car._fit_model(model)
		Car._tint_model(model, paint)
