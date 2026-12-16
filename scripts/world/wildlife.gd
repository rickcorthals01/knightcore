class_name Wildlife
extends Node
## Animals in the Black Forest: wolves (few, they attack; more at night) and boars (they only fight
## back). They appear out of sight among the trees near you and go once you're far away.

static var enabled := true

const WOLVES := 2
const WOLVES_AT_NIGHT := 4
const BOARS := 4
## How far from you they appear and disappear, along the road.
const NEAR := 38.0
const FAR := 70.0
const GONE := 110.0
## How far off the road's centre.
const SIDE := Vector2(16.0, 46.0)
## Nothing lives this close to Smalltowne.
const FROM_TOWN := 120.0

var _timer := 0.0


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 1.0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var counts := {"wolf": 0, "boar": 0}
	for a: NPC in get_tree().get_nodes_in_group("wildlife"):
		if not enabled or a.global_position.distance_to(player.global_position) > GONE or a.global_position.y < -20.0:
			a.queue_free()
			continue
		if a.state == NPC.State.DEAD:
			continue
		counts[a.creature] += 1
		if randf() < 0.12:
			a.stroll_to(_ground(a.global_position + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))))
	if not enabled:
		return
	if counts.boar < BOARS:
		_add("boar", player)
	var wolves := WOLVES_AT_NIGHT if Clock.stage >= Clock.Stage.NIGHT else WOLVES
	if counts.wolf < wolves and player.get("car") == null and randf() < 0.2:
		_add("wolf", player)


func _ground(p: Vector3) -> Vector3:
	p.y = RoadRegion.height_at(p) + 0.1
	return p


static func in_forest(at: Vector3) -> bool:
	var l := RoadPath.local_of(at)
	return l.x > FROM_TOWN and l.x < RoadPath.forest_end() and absf(l.y) < RoadPath.HALF_WIDTH + 5.0 and not RoadRegion.in_town(at)


func _add(kind: String, player: Node3D) -> void:
	if not in_forest(player.global_position):
		return
	var l := RoadPath.local_of(player.global_position)
	var s := l.x + randf_range(NEAR, FAR) * (1.0 if randf() < 0.6 else -1.0)
	var side := 1.0 if randf() < 0.5 else -1.0
	var u := randf_range(SIDE.x, SIDE.y) * side
	if s < FROM_TOWN or s > RoadPath.forest_end() - 20.0 or absf(u) > RoadRegion.reach(s, side) - 6.0 or RoadRegion.in_pond(RoadPath.point(s, u)):
		return
	spawn(kind, _ground(RoadPath.point(s, u)))


func spawn(kind: String, at: Vector3) -> NPC:
	var streamer := get_tree().get_first_node_in_group("region_streamer")
	if streamer and not streamer.ground_ready_at(at):
		return null
	var a := People.animal(kind)
	a.add_to_group("wildlife")
	get_parent().add_child(a)
	a.place_at(at + Vector3.UP * 0.2, randf() * TAU)
	return a
