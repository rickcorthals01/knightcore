class_name DateDirector
extends Node
## Runs dates in Smalltowne (Phase 20): moves Rosie to the date spot at the date's time, starts
## the date scene when you come up to her, and plays the fade to black after a date at 80+ Affection.
## The level gives it the spots (world positions and facings).

const GIRL := "rosie"
## How close you have to be for her date scene to start by itself.
const TALK_RANGE := 3.5

var girl: NPC
var player: Node3D
## spot id ("home", "park", "terrace", "tavern", "cottage", "cottage_you") -> [Vector3, facing]
var spots: Dictionary = {}
var _target := ""
var _morning_after := false
var _fading := false
## Her date scene opens by itself once per approach (walk away and back to open it again).
var _auto_ready := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	tree_exiting.connect(func() -> void: QuestManager.has_date_target = false)
	Relationships.date_missed.connect(_on_missed)
	Relationships.lunch_left.connect(_on_lunch)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)


func _physics_process(_delta: float) -> void:
	if girl == null or not is_instance_valid(girl) or player == null or _fading:
		return
	var want := "home"
	if _morning_after:
		want = "cottage"
	elif Relationships.date_is_now(GIRL):
		want = Relationships.date_spot(GIRL)
	if want != _target:
		_go(want)
	# The marker points at the date spot while you have a date (and nothing else to do).
	var spot := Relationships.date_spot(GIRL)
	QuestManager.has_date_target = spot != "" and spots.has(spot)
	if QuestManager.has_date_target:
		QuestManager.date_target = spots[spot][0]
	var there := _flat_distance(girl.global_position, spots[_target][0]) < 1.5
	if _morning_after:
		girl.dialogue_cue = "morning_after"
	elif _target != "home" and there:
		girl.dialogue_cue = Relationships.date_cue(GIRL)
		var d := _flat_distance(player.global_position, girl.global_position)
		if d > TALK_RANGE + 2.0:
			_auto_ready = true
		elif d < TALK_RANGE and _auto_ready and not UIManager.is_menu_open():
			_auto_ready = false
			player.get_node("TalkUI").talk_to(girl)
	else:
		girl.dialogue_cue = "start"


## Sends her to a spot.
func _go(spot: String) -> void:
	_target = spot
	var at: Vector3 = spots[spot][0]
	var facing: float = spots[spot][1]
	# Short trips she walks; longer ones (across town, into the Tavern) she's just there.
	if _flat_distance(girl.global_position, at) < 25.0 and spot != "cottage":
		girl.walk_to(at, facing)
	else:
		girl.place_at(at, facing)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _hud() -> Node:
	return player.get_node("HUD")


func _on_missed(npc_id: String) -> void:
	if npc_id != GIRL:
		return
	GameState.set_flag("rosie_stood_up")
	if player:
		_hud().notify("Missed your date with Rosie")


func _on_lunch(npc_id: String) -> void:
	if npc_id == GIRL and player:
		_hud().notify("Rosie left you a packed lunch")


func _on_dialogue_ended(npc_id: String) -> void:
	if npc_id != GIRL:
		return
	if _morning_after:
		_morning_after = false
		return
	if Relationships.fade_with == GIRL:
		Relationships.fade_with = ""
		_fade_to_black()


## Fade out, on to the next morning, and wake up at her cottage, Smitten and with full Energy.
func _fade_to_black() -> void:
	_fading = true
	var hud := _hud()
	await hud.fade_out(1.2)
	var to_morning := Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING
	Clock.skip_stages(to_morning)
	if player.get("car"):
		player.exit_car()
	player.global_position = spots.cottage_you[0]
	player.rotation.y = spots.cottage_you[1]
	player.velocity = Vector3.ZERO
	PlayerStats.energy = PlayerStats.max_energy
	Buffs.add("smitten")
	_morning_after = true
	_target = "cottage"
	girl.place_at(spots.cottage[0], spots.cottage[1])
	girl.dialogue_cue = "morning_after"
	await get_tree().create_timer(1.0).timeout
	await hud.fade_in(1.5)
	_fading = false
	player.get_node("TalkUI").talk_to(girl)
