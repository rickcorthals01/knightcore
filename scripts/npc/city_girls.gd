class_name CityGirls
extends Node
## Looks after the City's girls (see Girls) while the City is loaded: they stand at home, go to the
## date spot when it's time, and start the scene when you come up. A child of the City.

const TALK_RANGE := 3.5

var city: City
var people: Dictionary = {}
var _where: Dictionary = {}
var _timer := 0.0
var _auto := {}
var _fading := false


func _ready() -> void:
	EventBus.dialogue_ended.connect(_on_dialogue_ended)


func add(id: String) -> void:
	var n := Girls.make(id)
	city.add_child(n)
	people[id] = n
	_put(id, Girls.LIST[id][2], -1.0)


func _put(id: String, place: String, side: float) -> void:
	_where[id] = place + str(side)
	_auto[id] = true
	var at := City.to_world(Girls.spot(place, side)) + Vector3.UP * 0.1
	var you := City.to_world(City.place(place))
	var d := you - at
	(people[id] as NPC).place_at(at, atan2(-d.x, -d.z))


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _fading:
		return
	_timer = 0.3
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	for id: String in people:
		if not is_instance_valid(people[id]):
			continue
		var n: NPC = people[id]
		var on_date := Relationships.date_is_now(id) or Relationships.date_started(id)
		var place: String = Relationships.date_spot(id) if on_date else Girls.LIST[id][2]
		var side := 1.0 if on_date else -1.0
		if _where[id] != place + str(side):
			_put(id, place, side)
		n.dialogue_cue = Relationships.date_cue(id) if on_date else "start"
		if not on_date:
			continue
		var d := player.global_position.distance_to(n.global_position)
		if d > TALK_RANGE + 2.0:
			_auto[id] = true
		elif d < TALK_RANGE and _auto[id] and player.get("car") == null and not UIManager.is_menu_open():
			_auto[id] = false
			player.get_node("TalkUI").talk_to(n)


func _on_dialogue_ended(npc_id: String) -> void:
	if people.has(npc_id) and Relationships.fade_with == npc_id:
		Relationships.fade_with = ""
		_fade_to_black(npc_id)


## Fade out, and the next morning outside the City Inn, Smitten and rested.
func _fade_to_black(id: String) -> void:
	_fading = true
	var player := get_tree().get_first_node_in_group("player") as Player
	var hud: Node = player.get_node("HUD")
	await hud.fade_out(1.2)
	Clock.skip_stages(Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING)
	player.global_position = City.to_world(City.place("City Inn") + Vector3(0, 0.3, 0))
	player.velocity = Vector3.ZERO
	PlayerStats.energy = PlayerStats.max_energy
	Buffs.add("smitten")
	if GameState.player_class == GameState.PlayerClass.WIZARD:
		Buffs.add("wizard_drained")
	await get_tree().create_timer(1.0).timeout
	await hud.fade_in(1.5)
	hud.notify("A good night with %s" % Relationships.name_of(id))
	_fading = false
