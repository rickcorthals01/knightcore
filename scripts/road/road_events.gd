class_name RoadEvents
extends Node
## Things that happen on the road to the City (GDD §41.3): at most one per drive, on two drives out
## of three, never the same one twice in a row, and always far enough ahead to brake. Where each one
## is in its little story is in the flags ("road_toll" = how often you met it).

static var enabled := true

const CHANCE := 0.67
## Metres into a drive before anything happens (20 s by car), and before we know which way you go.
const CALM := 480.0
## F1 puts you this far in front of one: any further and the forest's mist hides it.
const TRY_FROM := 24.0
const SETTLE := 120.0
const APPEAR := 230.0
## Closer than this it would pop up in front of you: then it doesn't come at all.
const TOO_NEAR := 120.0
const GONE := 320.0
## Room to keep from the places along the road and from quest markers.
const ROOM := 60.0
const CHECK_EVERY := 0.2

var streamer: RegionStreamer
var event: RoadEvent
## What's coming on this drive: [id, s], or empty.
var plan: Array = []
var rolled := false
var _timer := 0.0
var _trip_from := -1.0
var _last_s := -1.0
var _away := 0.0
static var _busy: Array = []


## id -> [what makes it, from s, to s]
static func all() -> Dictionary:
	return {
		"toll": [GoblinToll, 500.0, 2500.0],
		"snail": [SnailCrossing, 450.0, 2550.0],
		"hitch": [HitchWizard, 500.0, 3100.0],
	}


func _ready() -> void:
	add_to_group("road_events")


static func visits(id: String) -> int:
	return int(GameState.get_flag("road_" + id, 0))


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = CHECK_EVERY
	var you := _player()
	if you == null:
		return
	if event:
		_mind_event(you)
	if not enabled:
		return
	var at := you.global_position
	var here := RoadPath.local_of(at)
	var in_town := RoadRegion.in_town(at) or City.distance_to(at) < 20.0
	if in_town or absf(here.y) > RoadPath.HALF_WIDTH or at.y > RoadPath.centre(here.x).y + 60.0:
		_away += CHECK_EVERY
		# In a town the drive is over at once; off to the side (the Coven, the Lodge) after a minute.
		if in_town or _away > 60.0:
			end_drive()
		return
	_away = 0.0
	if _last_s >= 0.0 and absf(here.x - _last_s) > 60.0:
		end_drive()  # you were put somewhere else
	_last_s = here.x
	if _trip_from < 0.0:
		_trip_from = here.x
	if not rolled and absf(here.x - _trip_from) > SETTLE and not _in_a_hurry():
		rolled = true
		# Always on your first drive, and after a drive without anything.
		if event == null and (randf() < CHANCE or GameState.get_flag("road_quiet", true)):
			plan = choose(here.x, 1 if here.x > _trip_from else -1, _trip_from)
		GameState.set_flag("road_quiet")  # until one is really there
	if not plan.is_empty() and event == null:
		_maybe_appear(here.x)


## The drive is over: the next one gets its own event.
func end_drive() -> void:
	_trip_from = -1.0
	_last_s = -1.0
	rolled = false
	plan = []


## The story or a quest is against the clock: not now.
func _in_a_hurry() -> bool:
	if QuestManager._story_is_urgent():
		return true
	for e: Dictionary in QuestManager.entries():
		if e.urgent:
			return true
	return false


## Picks something that can still happen ahead of you: [id, s], or [] if nothing fits.
func choose(here: float, way: int, start: float) -> Array:
	var bag: Array = []
	var list := all()
	for id: String in list:
		if id == str(GameState.get_flag("road_last", "")):
			continue
		var lo := float(list[id][1])
		var hi := float(list[id][2])
		if way > 0:
			lo = maxf(lo, maxf(here + APPEAR, start + CALM))
		else:
			hi = minf(hi, minf(here - APPEAR, start - CALM))
		if hi - lo < 60.0:
			continue
		for i: int in [3, 2, 1][mini(visits(id), 2)]:  # what you haven't seen comes first
			bag.append([id, lo, hi])
	bag.shuffle()
	for b: Array in bag:
		var want := float(GameState.get_flag("road_%s_s" % b[0], -1.0))  # the snail is where it got to
		for i in 24:
			var s := want + i * 8.0 if want > 0.0 and i < 8 else randf_range(b[1], b[2])
			if s >= b[1] and s <= b[2] and is_free(s):
				return [b[0], s]
	return []


## Room for something here? Not at the turn-offs, the places or a quest's marker.
static func is_free(s: float) -> bool:
	if _busy.is_empty():
		_busy = [RoadRegion._creepy_s(), RoadRegion._deep_s(), HuntersLodge.ROAD_S, RoadRegion.tower_s(), RoadRegion.monks_s(), RoadRegion.nedward_s(),
			RoadRegion.mildred_s(), RoadRegion.boris_s(), ManaRoad.FROM_S, gas_s()]
		for p: Dictionary in RoadRegion.spots():
			_busy.append(p.s)
	for b: float in _busy:
		if absf(b - s) < ROOM:
			return false
	for m: Dictionary in QuestManager.markers():
		if (m.at as Vector3).distance_to(RoadPath.centre(s)) < ROOM:
			return false
	return true


static func gas_s() -> float:
	return RoadPath.s_at(RoadPath.stretched(RoadPath.GAS_STATION_AT))


func _maybe_appear(here: float) -> void:
	var s: float = plan[1]
	var far := absf(s - here)
	if far > APPEAR or not streamer.ground_ready_at(RoadPath.centre(s)):
		return
	if far > TOO_NEAR:
		_make(plan[0], s, 1 if s > here else -1)
	plan = []


func _make(id: String, s: float, way: int) -> void:
	GameState.set_flag("road_quiet", false)
	event = (all()[id][0] as GDScript).new()
	event.name = "Road" + id.capitalize()
	event.id = id
	event.s = s
	event.way = way
	event.visit = visits(id)
	event.player = _player()
	get_parent().add_child(event)


func _mind_event(you: Player) -> void:
	if event.keeps_going():
		return
	var far := you.global_position.distance_to(RoadPath.centre(event.s))
	if not event.met and far < 45.0:
		event.met = true
	if far > GONE or (event.over and far > 170.0):
		finish()


## Clears it away, and remembers that you met it.
func finish() -> void:
	if event == null:
		return
	if event.met:
		GameState.set_flag("road_" + event.id, event.visit + 1)
		GameState.set_flag("road_last", event.id)
		event.remember()
	event.queue_free()
	event = null


## For F1 and the tests: puts this event just up the road and you (in your car) in front of it.
func try_now(id: String, car: Car = null) -> void:
	finish()
	end_drive()
	rolled = true
	var you := _player()
	var s := float(all()[id][1]) + 150.0
	while not is_free(s) or not is_free(s - 60.0):
		s += 20.0
	var from := s - TRY_FROM
	var f := RoadPath.forward(from)
	var spot := RoadPath.point(from, 2.0) + Vector3.UP * 0.6
	if you.car:
		you.exit_car()
	you.global_position = spot
	you.rotation.y = atan2(-f.x, -f.z)
	you.velocity = Vector3.ZERO
	streamer.update_now()
	if car:
		car.freeze = false
		car.place(spot, atan2(f.x, f.z))
		you.enter_car(car)
	_trip_from = from
	_last_s = from
	_make(id, s, 1)
