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
## A Knight date's activity under way ("joust", "ride", "duel"), and "end" once it's done.
var activity := ""
## The jousting dummies knocked down, or metres driven, so far.
var progress := 0.0
var _templar: NPC
var _last_car_pos := Vector3.INF
## Knock this many dummies / drive this far for the Knight dates.
const JOUST_COUNT := 3
const RIDE_METRES := 600.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	tree_exiting.connect(func() -> void: QuestManager.has_date_target = false)
	Relationships.date_missed.connect(_on_missed)
	Relationships.lunch_left.connect(_on_lunch)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)


func _physics_process(_delta: float) -> void:
	if girl == null or not is_instance_valid(girl) or player == null or _fading:
		return
	if activity != "":
		_run_activity()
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
	for id: String in Relationships.date:
		if Girls.LIST.has(id):  # a date in the City
			QuestManager.has_date_target = true
			QuestManager.date_target = City.to_world(Girls.spot(Relationships.date_spot(id), 1.0))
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
	_auto_ready = true  # a new spot: her scene can open by itself again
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
	if Girls.LIST.has(npc_id) and player:
		_hud().notify("Missed your date with %s" % Relationships.name_of(npc_id))
	if npc_id != GIRL:
		return
	GameState.set_flag("rosie_stood_up")
	if player:
		_hud().notify("Missed your date with Rosie")


func _on_lunch(npc_id: String) -> void:
	if Girls.LIST.has(npc_id) and player:
		_hud().notify("%s left you a packed lunch" % Relationships.name_of(npc_id))
	if npc_id == GIRL and player:
		_hud().notify("Rosie left you a packed lunch")


func _on_dialogue_ended(npc_id: String) -> void:
	if npc_id != GIRL:
		return
	if activity == "end":
		activity = ""
		return
	var kind := Relationships.knight_date_kind(GIRL)
	if kind != "" and Relationships.date_started(GIRL) and activity == "":
		_begin_activity(kind)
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
	if GameState.player_class == GameState.PlayerClass.WIZARD:
		Buffs.add("wizard_drained")  # the Wizard rule: it costs you Mana for a day
	_morning_after = true
	_target = "cottage"
	girl.place_at(spots.cottage[0], spots.cottage[1])
	girl.dialogue_cue = "morning_after"
	await get_tree().create_timer(1.0).timeout
	await hud.fade_in(1.5)
	_fading = false
	player.get_node("TalkUI").talk_to(girl)


# --- Knight dates (Phase 24) ------------------------------------------------------------------------

func _begin_activity(kind: String) -> void:
	activity = kind
	progress = 0.0
	_last_car_pos = Vector3.INF
	match kind:
		"joust":
			for jd: Node in get_tree().get_nodes_in_group("joust_dummies"):
				if (jd as Node3D).global_position.distance_to(girl.global_position) < 60.0:
					jd.knocked.connect(_on_joust_knock)
		"duel":
			_templar = People.templar()
			_templar.display_name = "Templar"
			girl.get_parent().add_child(_templar)
			var away := girl.global_basis.z
			away.y = 0.0
			_templar.global_position = girl.global_position + away.normalized() * 8.0
			player.get_node("TalkUI").show_bubble(_templar, "That girl's coming with me, Knight!")
		"ride":
			girl.visible = false  # she's in the car with you
			girl.process_mode = Node.PROCESS_MODE_DISABLED
	_update_note()


func _on_joust_knock() -> void:
	if activity == "joust":
		progress += 1.0
		_update_note()
		player.get_node("TalkUI").show_bubble(girl, ["Wooo!", "My hero!", "Again! Again!"][int(progress - 1.0) % 3], 60.0)


func _update_note() -> void:
	var was := Relationships.date_note
	match activity:
		"joust":
			Relationships.date_note = "knock the dummies down, %d/%d" % [int(progress), JOUST_COUNT]
		"duel":
			Relationships.date_note = "beat the Templar"
		"ride":
			var c: Variant = player.get("car")
			if progress >= RIDE_METRES:
				Relationships.date_note = "stop and let her out"
			elif c == null or not c.knight:
				Relationships.date_note = "get in your Knight car"
			else:
				Relationships.date_note = "drive her around, %d/%d m" % [int(progress), int(RIDE_METRES)]
		_:
			Relationships.date_note = ""
	if Relationships.date_note != was:
		Relationships.changed.emit()


func _run_activity() -> void:
	match activity:
		"joust":
			if progress >= JOUST_COUNT:
				for jd: Node in get_tree().get_nodes_in_group("joust_dummies"):
					if jd.knocked.is_connected(_on_joust_knock):
						jd.knocked.disconnect(_on_joust_knock)
				_end_activity()
		"duel":
			if _templar == null or not is_instance_valid(_templar) or _templar.state == NPC.State.DEAD:
				_end_activity()
		"ride":
			var c: Variant = player.get("car")
			var before := progress
			if c != null and c.knight and progress < RIDE_METRES:
				var at: Vector3 = (c as Node3D).global_position
				if _last_car_pos != Vector3.INF:
					progress += minf(at.distance_to(_last_car_pos), 5.0)
				_last_car_pos = at
			else:
				_last_car_pos = Vector3.INF
			if progress >= RIDE_METRES and c == null:
				# Out she gets, next to you.
				var side := player.global_basis.x
				girl.process_mode = Node.PROCESS_MODE_INHERIT
				girl.visible = true
				girl.place_at(player.global_position + side * 1.5, player.global_rotation.y + PI)
				_end_activity()
				return
			if int(progress / 10.0) != int(before / 10.0) or Engine.get_physics_frames() % 15 == 0:
				_update_note()


func _end_activity() -> void:
	activity = "end"
	Relationships.date_note = ""
	girl.dialogue_cue = Relationships.date_cue(GIRL) + "_end"
	player.get_node("TalkUI").talk_to(girl)
