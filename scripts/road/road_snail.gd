class_name RoadSnail
extends GiantSnail
## The giant snail, crossing the road. `u` is where it is across the road. It hides when you honk, and goes
## faster when you push it.

const ACROSS := 5.0
const CRAWL := 0.3
const PUSHED := 1.7

var event: RoadEvent
var u := 0.0
var dir := 1.0
var hiding := 0.0
var is_over := false


func _ready() -> void:
	super()
	add_to_group("road_block")


func _physics_process(delta: float) -> void:
	_time += delta
	hiding = maxf(0.0, hiding - delta)
	var shape := Vector3(1.0, 0.82, 0.72) if hiding > 0.0 else Vector3(1.0, 1.0, 1.0 + 0.06 * sin(_time * 1.5))
	_body.scale = _body.scale.lerp(shape, clampf(delta * 6.0, 0.0, 1.0))
	if hiding <= 0.0 and u * dir < ACROSS + 3.0:
		u += dir * (PUSHED if _pushed() else CRAWL) * delta
	if not is_over and u * dir > ACROSS:
		is_over = true
		remove_from_group("road_block")
	_place()


## Your bumper (or your hands) against it, gently.
func _pushed() -> bool:
	var you := event.player
	if not is_instance_valid(you) or not Input.is_action_pressed("move_forward"):
		return false
	var at := you.car.global_position if you.car else you.global_position
	var flat := Vector2(at.x - global_position.x, at.z - global_position.z).length()
	return flat < (4.8 if you.car else 2.4)


func _place() -> void:
	var p := RoadPath.point(event.s, u)
	p.y = RoadRegion.height(event.s, u) - 0.05
	global_position = p
	var r := RoadPath.right(event.s) * dir
	rotation.y = atan2(-r.x, -r.z)
