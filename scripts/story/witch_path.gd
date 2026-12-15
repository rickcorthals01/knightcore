class_name WitchPath
extends Node
## The Witch's path, part 1 (Phase 27, GDD §14.3): the cottage down the Creepy Path and Mother
## Morwen's three questions (during beat 13, once the unknown number has sent you there), the fight
## if you refuse the ritual (beating her locks the Witch path), beat 14 taking a newborn from the
## Hospital's maternity ward at night, beat 15 the midnight ritual (off-screen: a fade) and waking
## up as a woman, from beat 16 see WitchCoven.
## A child of the StoryDirector, which runs these beats for Witches and lends its helpers.

## Morwen's spots: just inside the door, in the basement by the altar, by the bed upstairs.
const BEHIND_DOOR := Vector2(0, -2.6)
const BY_ALTAR := Vector2(-1.2, 1.4)
const BY_BED := Vector2(1.6, 0.6)
## The ward (Hospital space: x across, z into it, door at +z).
const CRIB := Vector3(8.0, 0, -16.0)
const NURSE_ROUTE := [Vector3(0, 0, -15.0), Vector3(-8, 0, -14.5), Vector3(0, 0, -7.0), Vector3(8, 0, -14.5)]
const NURSE_SEES := 11.0
const GUARDS := 3
const GET_AWAY := 70.0

var director: StoryDirector
var morwen: NPC
var ward_nurse: NPC
var bundle: Pickup
var _guards: Array[NPC] = []
var _timer := 0.0
var _door_hooked: CottageDoor
## Something's playing out (a talk, a fade): the checks wait.
var _busy := false
var _nurse_leg := 0
## Part 2: the Coven and Dancing Hill (Phase 28).
var part2: WitchCoven


func _ready() -> void:
	PlayerStats.died.connect(_on_died)
	part2 = WitchCoven.new()
	part2.name = "WitchCoven"
	part2.director = director
	part2.path = self
	add_child(part2)


func coven() -> Coven:
	var s := get_tree().get_first_node_in_group("region_streamer") as RegionStreamer
	return s.coven if s and s.coven and s.coven.ready_to_use else null


func _player() -> Node3D:
	return director.player


func _talk_ui() -> TalkUI:
	return director.player.get_node("TalkUI")


## Your path still leads here: sent by the witches, or already one of them.
static func open() -> bool:
	if GameState.get_flag("witch_locked"):
		return false
	if GameState.player_class == GameState.PlayerClass.WITCH:
		return true
	return GameState.player_class == GameState.PlayerClass.NONE and GameState.get_flag("witch_lead")


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.25
	var c := coven()
	if c and open():
		_ensure_cottage(c)
	if GameState.player_class == GameState.PlayerClass.WITCH and int(GameState.get_flag("beat")) == 14:
		_ward()
	_guards_check()


# --- The cottage -----------------------------------------------------------------------------------

func _ensure_cottage(c: Coven) -> void:
	if _door_hooked != c.door:
		_door_hooked = c.door
		c.door.knocked.connect(_on_knock)
	if morwen == null or not is_instance_valid(morwen) or morwen.get_parent() != c:
		morwen = People.morwen()
		morwen.name = "Morwen"
		c.add_child(morwen)
		morwen.set_meta("spot", "")
		_put_morwen(_home_spot())
		c.door.set_open(_door_open())
	if _busy:
		return
	# Down in the basement with her: the questions, or the ritual.
	if morwen.get_meta("spot", "") == "altar" and _near(morwen, 3.5) and not _talk_ui().is_talking():
		if GameState.player_class == GameState.PlayerClass.NONE and GameState.get_flag("wc_in") and not GameState.get_flag("wc_fight"):
			_basement_talk()
		elif GameState.player_class == GameState.PlayerClass.WITCH and int(GameState.get_flag("beat")) == 15 and GameState.get_flag("wc_midnight"):
			_ritual()
	# Upstairs after the ritual.
	if GameState.player_class == GameState.PlayerClass.WITCH and GameState.get_flag("wc_ritual_done") and not GameState.get_flag("wc_awake") \
			and morwen.get_meta("spot", "") == "bed" and _near(morwen, 3.5) and not _talk_ui().is_talking():
		_busy = true
		await director._talk(morwen, "awake")
		_busy = false


## Where Morwen should be now.
func _home_spot() -> String:
	if GameState.player_class == GameState.PlayerClass.WITCH:
		if GameState.get_flag("wc_ritual_done"):
			return "bed"
		if GameState.get_flag("wc_midnight"):
			return "altar"
		return "door"
	return "altar" if GameState.get_flag("wc_in") else "door"


func _door_open() -> bool:
	if GameState.player_class == GameState.PlayerClass.WITCH:
		return GameState.get_flag("wc_midnight") or GameState.get_flag("wc_ritual_done")
	return GameState.get_flag("wc_in")


func _put_morwen(id: String) -> void:
	var c := coven()
	if c == null or morwen == null:
		return
	var at: Vector3
	var yaw := Coven.to_door_yaw()
	match id:
		"door": at = Coven.inside_point(BEHIND_DOOR)
		"altar": at = Coven.basement_point(BY_ALTAR)
		"bed": at = Coven.inside_point(BY_BED)
	morwen.place_at(at, yaw)
	morwen.set_meta("spot", id)
	morwen.dialogue_cue = "idle"


func _near(n: Node3D, d: float) -> bool:
	return _player().global_position.distance_to(n.global_position) < d


func _on_knock() -> void:
	if _busy or _talk_ui().is_talking() or not open() or morwen == null:
		return
	_busy = true
	await _knock()
	_busy = false


func _knock() -> void:
	var c := coven()
	if GameState.player_class == GameState.PlayerClass.NONE:
		if GameState.get_flag("wc_fight"):
			await director._talk(morwen, "fight_again")
			c.door.set_open(true)
			_fight()
			return
		await director._talk(morwen, "door")
		if GameState.get_flag("wc_kicked"):
			await _knocked_out()
		elif GameState.get_flag("wc_in"):
			c.door.set_open(true)
			_put_morwen("altar")
			director._bark(morwen, "Come downstairs.")
		return
	var beat := int(GameState.get_flag("beat"))
	if beat == 14:
		if Inventory.has("swaddled_bundle"):
			await director._talk(morwen, "bundle_given")
			Inventory.remove("swaddled_bundle")
			GameState.set_flag("wc_bundle")
		else:
			await director._talk(morwen, "bundle_wait")
	elif beat == 15:
		if Clock.stage == Clock.Stage.MIDNIGHT:
			await director._talk(morwen, "midnight")
			GameState.set_flag("wc_midnight")
			c.door.set_open(true)
			_put_morwen("altar")
		else:
			await director._talk(morwen, "midnight_early")
	else:
		await director._talk(morwen, "idle")


## Her three questions, in the basement.
func _basement_talk() -> void:
	_busy = true
	await director._talk(morwen, "basement")
	if GameState.get_flag("wc_agreed"):
		GameState.set_player_class(GameState.PlayerClass.WITCH)  # locks the other paths
	elif GameState.get_flag("wc_kicked"):
		await _knocked_out()
	elif GameState.get_flag("wc_fight"):
		_fight()
	_busy = false


## Said no: she knocks you out and you wake on the path, at the road end. You can come back.
func _knocked_out() -> void:
	var hud: Node = director.player.get_node("HUD")
	await hud.fade_out(0.3)
	for f: String in ["wc_in", "wc_kicked"]:
		GameState.flags.erase(f)
	director._put_player(Coven.path_start(), Coven.to_door_yaw() + PI)
	_put_morwen("door")
	if coven():
		coven().door.set_open(false)
	await director._wait(0.8)
	await hud.fade_in(1.2)


## Refused the ritual: she fights you. Beat her and the Witch path is gone for good.
func _fight() -> void:
	morwen.team = "hostile"
	morwen.story_person = false  # your hits land now
	morwen.aggressive = true
	morwen.can_die = false
	morwen.stay_down_when_beaten = true
	morwen.target = _player()
	morwen.add_to_group("fighters")
	morwen.dialogue_cue = "beaten"
	var m := morwen
	while is_inside_tree() and is_instance_valid(m) and not m.is_down() and m.aggressive:
		await get_tree().physics_frame
	if is_instance_valid(m) and m.is_down():
		GameState.set_flag("witch_locked")
		GameState.flags.erase("wc_fight")
		director._bark(m, "Enough... You'll never be one of us.")
		director.player.get_node("HUD").notify("The Witch path is closed")


# --- Beats -----------------------------------------------------------------------------------------

func run_beat(b: int) -> void:
	match b:
		14: await _beat_newborn()
		15: await _beat_midnight()
		_: await part2.run_beat(b)


## Beat 14: take a newborn from the Hospital's maternity ward (at night) to the cottage.
func _beat_newborn() -> void:
	var d := director
	if not await d._until(func() -> bool:
			if GameState.get_flag("wc_bundle"):
				return not _busy
			if Inventory.has("swaddled_bundle"):
				d._objective("Take the bundle to Mother Morwen", "The cottage, down the Creepy Path")
				d._track_point(Coven.door_step())
				if is_instance_valid(morwen):
					d._mark(morwen, "done")
			else:
				d._objective("Take a newborn from the Hospital", "Tonight, the maternity ward" if Clock.stage < Clock.Stage.NIGHT else "The maternity ward")
				d._track_point(City.hospital_point(Vector3(CRIB.x, City.WALK_TOP + 0.6, CRIB.z)))
			return false):
		return
	_clear_ward()
	await d._step_pause()
	d._next_beat()


## Beat 15: back at midnight; the ritual; you wake up a woman and she sends you to Dancing Hill.
func _beat_midnight() -> void:
	var d := director
	if not await d._until(func() -> bool:
			if GameState.get_flag("wc_awake"):
				return not _busy
			if GameState.get_flag("wc_ritual_done"):
				d._objective("Talk to Mother Morwen", "")
				if is_instance_valid(morwen):
					d._track(morwen)
			elif GameState.get_flag("wc_midnight"):
				d._objective("Go down to the basement", "")
				if is_instance_valid(morwen):
					d._track(morwen, "")
			else:
				d._objective("Back to the cottage at midnight", "Now" if Clock.stage == Clock.Stage.MIDNIGHT else "Midnight")
				d._track_point(Coven.door_step())
			return false):
		return
	await d._step_pause()
	d._next_beat()


## The ritual: off-screen. A fade, the creator on the female body, and morning in the cottage.
func _ritual() -> void:
	_busy = true
	await director._talk(morwen, "ritual")
	var hud: Node = director.player.get_node("HUD")
	await hud.fade_out(2.0)
	await director._wait(1.5)
	burn_gear()
	var creator: CharacterCreator = director.player.creator
	creator.open_female()
	await creator.finished
	Clock.skip_stages(Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING)
	GameState.set_flag("wc_ritual_done")
	GameState.set_flag("witch_maiden")
	director._put_player(Coven.inside_point(Vector2(2.6, 2.0)), Coven.to_door_yaw())
	_put_morwen("bed")
	await director._wait(0.5)
	await hud.fade_in(1.5)
	for line: String in Relationships.become_woman():
		hud.notify(line)
		await director._wait(3.0)
	_busy = false


## "Start fresh": everything you wore, and every bit of gear in your bag, is gone.
static func burn_gear() -> void:
	Equipment.slots.clear()
	Equipment.equipment_changed.emit()
	for id: String in Inventory.items.keys().duplicate():
		var item := Database.get_item(id)
		if item and item.slot != ItemData.Slot.NONE:
			Inventory.remove(id, Inventory.count(id))


# --- The maternity ward ----------------------------------------------------------------------------

func _hospital() -> Node3D:
	return director._city_building("Hospital")


func _ward() -> void:
	var h := _hospital()
	var night := Clock.stage >= Clock.Stage.NIGHT
	if h == null or GameState.get_flag("wc_bundle") or Inventory.has("swaddled_bundle"):
		if h == null:
			_clear_ward()
	elif night and (bundle == null or not is_instance_valid(bundle)):
		bundle = Pickup.make("swaddled_bundle", Color(0.75, 0.85, 1.0), Vector3(0.35, 0.18, 0.5))
		bundle.name = "Bundle"
		h.add_child(bundle)
		bundle.position = CRIB + Vector3(0, City.WALK_TOP + 0.9, 0)
	if h and night and (ward_nurse == null or not is_instance_valid(ward_nurse)):
		ward_nurse = People.nurse()
		ward_nurse.name = "WardNurse"
		ward_nurse.npc_id = "ward_nurse"
		ward_nurse.dialogue = null
		ward_nurse.one_liners.assign(["Shh. They're sleeping.", "Visiting hours are over, love."])
		h.get_parent().add_child(ward_nurse)
		ward_nurse.place_at(h.to_global(NURSE_ROUTE[0] + Vector3(0, City.WALK_TOP, 0)), h.global_rotation.y)
		_nurse_leg = 0
	if is_instance_valid(ward_nurse):
		_walk_nurse(h)
		if Inventory.has("swaddled_bundle") and _guards.is_empty() and nurse_sees_you():
			_alarm()


## The nurse walks her rounds, one leg at a time.
func _walk_nurse(h: Node3D) -> void:
	if ward_nurse.state != NPC.State.IDLE:
		return
	_nurse_leg = (_nurse_leg + 1) % NURSE_ROUTE.size()
	var p: Vector3 = NURSE_ROUTE[_nurse_leg]
	var to := h.to_global(p + Vector3(0, City.WALK_TOP, 0))
	ward_nurse.walk_to(to)


## She sees you: close, in front of her, nothing in between.
func nurse_sees_you() -> bool:
	if not is_instance_valid(ward_nurse):
		return false
	var eye := ward_nurse.global_position + Vector3.UP * 1.6
	var you := _player().global_position + Vector3.UP * 1.0
	var to := you - eye
	if to.length() > NURSE_SEES:
		return false
	var facing := -ward_nurse.global_basis.z
	if Vector3(facing.x, 0, facing.z).normalized().dot(Vector3(to.x, 0, to.z).normalized()) < 0.4:
		return false
	var q := PhysicsRayQueryParameters3D.create(eye, you)
	q.collision_mask = 1
	q.exclude = [ward_nurse.get_rid(), (_player() as CollisionObject3D).get_rid()]
	return _player().get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## "Guards!": three come running in through the door.
func _alarm() -> void:
	var h := _hospital()
	director._bark(ward_nurse, "Guards! GUARDS! Someone's taking a baby!")
	director.player.get_node("HUD").notify("Spotted")
	for i in GUARDS:
		var g := People.hospital_guard()
		g.team = "hostile"
		g.story_person = false
		g.aggressive = true
		g.stay_down_when_beaten = true
		h.get_parent().add_child(g)
		g.global_position = h.to_global(Vector3(-3.0 + i * 3.0, City.WALK_TOP + 0.3, 16.0))
		g.target = _player()
		g.add_to_group("fighters")
		_guards.append(g)


## Got far enough away: they give up.
func _guards_check() -> void:
	if _guards.is_empty():
		return
	var h := _hospital()
	var gone := h == null or _player().global_position.distance_to(h.global_position) > GET_AWAY
	var all_down := _guards.all(func(g: Variant) -> bool: return not is_instance_valid(g) or g.is_down())
	if gone or all_down:
		if gone:
			director.player.get_node("HUD").notify("Got away")
		for g: Variant in _guards:
			if is_instance_valid(g) and not g.is_down():
				g.queue_free()
		_guards.clear()


func _on_died() -> void:
	# Caught: the bundle goes back to the ward.
	if Inventory.has("swaddled_bundle") and int(GameState.get_flag("beat")) == 14:
		Inventory.remove("swaddled_bundle")
	for g: Variant in _guards:
		if is_instance_valid(g):
			g.queue_free()
	_guards.clear()
	if GameState.get_flag("wc_fight") and is_instance_valid(morwen):
		morwen.calm_down()
		morwen.story_person = true
		morwen.team = "town"
		_put_morwen("door")
		if coven():
			coven().door.set_open(false)


func _clear_ward() -> void:
	for n: Variant in [bundle, ward_nurse]:
		if is_instance_valid(n):
			n.queue_free()
	bundle = null
	ward_nurse = null
